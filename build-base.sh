#!/usr/bin/env bash

VER="${DHEWM3_VER:-1.5.5}" # a tag, branch or commit
URL="https://github.com/dhewm/dhewm3.git"

# The game data: the Doom 3 demo's (demo/demo00.pk4, in id's Linux installer)
DEMO="https://ftp.gwdg.de/pub/misc/ftp.idsoftware.com/idstuff/doom3/linux/doom3-linux-1.1.1286-demo.x86.run"
DEMO_SHA256="b42260fd08feb13c2f035a3746f8c1e3472151f0f781b8a2d1da231dae818083"

SCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "${SCRIPT_PATH}")"

TITLE="dhewm3"
TITLE_ID="DHEW00003"
CONTENT_ID="IV0000-${TITLE_ID}_00-DHEWM30000000000"
# PS4: 0x2 | 0x10000 (7 CPU mode) | 0x800000 (PS4 Pro mode)
ATTRIBUTE=8454146
# The download data, /download0 (MiB): the config, the savegames and Mesa's
# shader cache
DOWNLOAD_DATA_SIZE=512
ASSETDIR="${SCRIPT_DIR}/sce_sys"
DATADIR="${SCRIPT_DIR}/base"

# The console: the first argument, ps4 or ps5
CONSOLE="${1:-ps4}"
case "${CONSOLE}" in
    ps4)
        TOOLCHAIN="orbis.sh"
        ;;
    ps5)
        TOOLCHAIN="prospero.sh"
        ;;
    *)
        echo "usage: $0 [ps4|ps5]"
        exit 1
        ;;
esac

if [[ -z "${LIBRE_SCE_SDK}" ]]; then
    echo "error: LIBRE_SCE_SDK is not set"
    exit 1
fi

for FILE in "${ASSETDIR}/icon0.png" "${DATADIR}/dhewm.cfg"; do
    if [[ ! -f "${FILE}" ]]; then
        echo "error: ${FILE} not found"
        exit 1
    fi
done

for CMD in git wget sha256sum tar gzip grep; do
    if ! command -v "${CMD}" >/dev/null; then
        echo "error: ${CMD} is not installed"
        exit 1
    fi
done

source "${LIBRE_SCE_SDK}/toolchain/${TOOLCHAIN}" || exit 1

if ! "${PKG_CONFIG}" --exists sdl2 openal egl; then
    echo "error: SDL2, OpenAL and Mesa are not installed in the SDK (pacbrew's packages)"
    exit 1
fi

TEMPDIR=$(mktemp -d)
trap 'rm -rf -- "$TEMPDIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

SRCDIR="${TEMPDIR}/dhewm3"
BUILDDIR="${TEMPDIR}/build"
APP0="${TEMPDIR}/app0"
NPROC="$(getconf _NPROCESSORS_ONLN)"

# fetch DIR URL VER: the tag, branch or commit VER of the repository, in DIR
fetch() {
    mkdir -p "$1" || return 1
    git -C "$1" init -q . || return 1
    git -C "$1" remote add origin "$2" || return 1
    # a release tag is fetched as one
    if git -C "$1" fetch -q --depth 1 origin "+refs/tags/$3:refs/tags/$3" 2>/dev/null; then
        git -C "$1" checkout -q "refs/tags/$3" || return 1
    else
        git -C "$1" fetch -q --depth 1 origin "$3" || return 1
        git -C "$1" checkout -q FETCH_HEAD || return 1
    fi
}

fetch "${SRCDIR}" "${URL}" "${VER}" || exit 1
cd "${SRCDIR}" || exit 1

"${CMAKE}" -S "${SRCDIR}/neo" -B "${BUILDDIR}" \
           -DCMAKE_BUILD_TYPE=Release \
           -DCMAKE_VERBOSE_MAKEFILE=OFF \
           -DCMAKE_PROJECT_INCLUDE="${SCRIPT_DIR}/sce.cmake" \
           -DSDL2=ON \
           -DSDL3=OFF \
           -DIMGUI=ON \
           -DDEDICATED=OFF \
           -DHARDLINK_GAME=OFF \
           -DBASE=ON \
           -DD3XP=ON || exit 1

"${CMAKE}" --build "${BUILDDIR}" -j "${NPROC}" || exit 1

# The executable, and the game libraries and the game data in dhewm3/. The game
# libraries are converted to use the C and C++ libraries of the executable
# (--main).
DATA="${APP0}/dhewm3"
mkdir -p "${DATA}/base" "${DATA}/d3xp" "${DATA}/demo" \
         "${APP0}/sce_module" "${APP0}/sce_sys" || exit 1

"${ELF2SELF}" "${BUILDDIR}/dhewm3" "${APP0}/eboot.bin" || exit 1
for MODULE in base.so d3xp.so; do
    "${ELF2SELF}" --main "${BUILDDIR}/dhewm3" "${BUILDDIR}/${MODULE}" \
                  "${DATA}/${MODULE}" || exit 1
done

# Mesa: OpenGL, which is zink on RADV's Vulkan
MESA_VER="$("${PKG_CONFIG}" --modversion egl)" || exit 1
MODULES=(libEGL.so.1 libGL.so.1 "libgallium-${MESA_VER}.so" libvulkan.so.1)
for MODULE in "${MODULES[@]}"; do
    "${ELF2SELF}" "${SYSROOT}/user/local/lib/${MODULE}" "${APP0}/sce_module/${MODULE}" || exit 1
done

# The port's config, with dhewm3's gamepad bindings: the base game's (which
# the demo uses too) and Resurrection of Evil's. A config that is saved in
# the game takes their place.
for GAME in base d3xp; do
    BINDINGS="${SRCDIR}/base/gamepad.cfg"
    if [[ "${GAME}" == "d3xp" ]]; then
        BINDINGS="${SRCDIR}/base/gamepad-d3xp.cfg"
    fi
    { cat "${DATADIR}/dhewm.cfg" && echo && cat "${BINDINGS}" && echo; } \
        > "${DATA}/${GAME}/dhewm.cfg" || exit 1
done

# The game data: the demo's. (The full game and Resurrection of Evil are
# add-on content, see build-fullgame.sh and build-d3xp.sh.) The installer
# is a shell script with a tar.gz after it: the archive is read from the
# first gzip header on, the script is not run.
RUN="${TEMPDIR}/doom3-demo.run"
wget -O "${RUN}" "${DEMO}" || exit 1
if ! echo "${DEMO_SHA256}  ${RUN}" | sha256sum -c --quiet; then
    echo "error: ${DEMO} is not the Doom 3 demo's installer"
    exit 1
fi
OFFSET="$(LC_ALL=C grep -obUaP -m 1 '\x1f\x8b\x08' "${RUN}" | head -n 1 | cut -d: -f1)"
if [[ -z "${OFFSET}" ]]; then
    echo "error: no archive in ${DEMO}"
    exit 1
fi
mkdir -p "${TEMPDIR}/demo-install" || exit 1
# (gzip warns about the data after the archive, tar about that too)
tail -c +"$((OFFSET + 1))" "${RUN}" | tar -xz -C "${TEMPDIR}/demo-install" \
    --wildcards '*demo00.pk4' 2>/dev/null
PK4="$(find "${TEMPDIR}/demo-install" -name demo00.pk4 -type f | head -n 1)"
if [[ -z "${PK4}" ]]; then
    echo "error: no demo00.pk4 in ${DEMO}"
    exit 1
fi
mv "${PK4}" "${DATA}/demo/demo00.pk4" || exit 1
rm -f "${RUN}"

# The package's images, and its param.sfo (PS4) or param.json (PS5), with
# dhewm3's version (1.5.5: 01.55 on the PS4, 01.055.000 on the PS5)
cp "${ASSETDIR}"/*.png "${APP0}/sce_sys/" || exit 1
VERSION="$(sed -n 's/^#define ENGINE_VERSION[^"]*"dhewm3 \([0-9]*\)\.\([0-9]*\)\.\([0-9]*\).*/\1 \2 \3/p' \
               "${SRCDIR}/neo/framework/Licensee.h")"
if [[ -z "${VERSION}" ]]; then
    echo "error: dhewm3's version not found"
    exit 1
fi
read -r MAJOR MINOR PATCH <<< "${VERSION}"

cd "${APP0}" || exit 1
if [[ "${CONSOLE}" == "ps4" ]]; then
    VERSION="$(printf '%02d.%d%d' "${MAJOR}" "${MINOR}" "${PATCH}")"
    "${MKPARAM}" -i APP_TYPE=1 \
                 -i ATTRIBUTE="${ATTRIBUTE}" \
                 -i SYSTEM_VER=0 \
                 -i DOWNLOAD_DATA_SIZE="${DOWNLOAD_DATA_SIZE}" \
                 -s4 CATEGORY=gd \
                 -s128 TITLE="${TITLE}" \
                 -s12 TITLE_ID="${TITLE_ID}" \
                 -s48 CONTENT_ID="${CONTENT_ID}" \
                 -s8 APP_VER="${VERSION}" \
                 -s8 VERSION="${VERSION}" \
                 "${APP0}/sce_sys/param.sfo" || exit 1
    "${MKGP4}" -c "${CONTENT_ID}" -o dhewm3.gp4 . || exit 1
    "${MKPKG}" -o "${SCRIPT_DIR}/dhewm3-ps4.pkg" dhewm3.gp4 || exit 1
else
    # The PS5 only shows these pictures as DDS
    for PIC in pic0 pic1; do
        "${MKDDS}" "${ASSETDIR}/${PIC}.png" "${APP0}/sce_sys/${PIC}.dds" || exit 1
    done
    VERSION="$(printf '%02d.%d%d%d.000' "${MAJOR}" 0 "${MINOR}" "${PATCH}")"
    "${MKPARAM}" -i applicationCategoryType=0 \
                 -s applicationDrmType=standard \
                 -s contentId="${CONTENT_ID}" \
                 -s contentVersion="${VERSION}" \
                 -i downloadDataSize="${DOWNLOAD_DATA_SIZE}" \
                 -s localizedParameters.defaultLanguage=en-US \
                 -s localizedParameters.en-US.titleName="${TITLE}" \
                 -s masterVersion=01.00 \
                 -s requiredSystemSoftwareVersion=0x0100000000000000 \
                 -s titleId="${TITLE_ID}" \
                 "${APP0}/sce_sys/param.json" || exit 1
    "${MKGP5}" -c "${CONTENT_ID}" -o dhewm3.gp5 . || exit 1
    "${MKPKG}" -o "${SCRIPT_DIR}/dhewm3-ps5.pkg" dhewm3.gp5 || exit 1
fi

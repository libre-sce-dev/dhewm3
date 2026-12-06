# dhewm3 for the PS4

A port of [dhewm3](https://github.com/dhewm/dhewm3) (1.5.5), the Doom 3
source port, to the PS4, built with the
[ps4-homebrew-dev SDK](https://github.com/ps4-homebrew-dev/sdk). This
repository holds the patches against upstream dhewm3, the package's icon
and default config, and scripts that build the pkg and its add-on content.

## Building
You need git, cmake (3.31 or later), wget, sha256sum, tar, gzip, grep, the
[PS4 homebrew SDK](https://github.com/ps4-homebrew-dev/sdk) with the
[pacbrew](https://github.com/ps4-homebrew-dev/pacbrew) packages, and the
LLVM (20 or later) that the SDK uses (`clang`, `lld`):

```sh
wget https://github.com/ps4-homebrew-dev/pacbrew/releases/latest/download/ps4-homebrew-dev.tar.gz
sudo tar xf ps4-homebrew-dev.tar.gz -C /
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-base.sh
```

The script fetches dhewm3, applies the patches in `patches/`, downloads the
game data (the Doom 3 demo, from id's Linux installer, which is checked
against its SHA-256 and not run), builds it all and leaves the pkg next to
`build-base.sh`. Set `DHEWM3_VER` to build another dhewm3 tag or revision
(the patches may need updating for it).

The patches: the first fixes an upstream problem that the port runs into
(a libc with `backtrace()` but no `<execinfo.h>`), the second adds the PS4
build, and the third looks for game data in add-on content.

## Usage
- The package has the demo's game data (`demo/demo00.pk4`), which dhewm3
  plays when there is no full game. The full game and the expansion,
  Resurrection of Evil, are installed as add-on content, see below, or
  copied to `/download0/.data/dhewm3/base` and `.../d3xp` (the title's
  download data), which is also where the savegames are kept. The config
  is in `/download0/.data/dhewm3/<game>/dhewm.cfg`.
- The games of the base game and of Resurrection of Evil (`base.so`,
  `d3xp.so`) are in the package; the demo uses the base game's.
- The controls are dhewm3's gamepad bindings (`base/gamepad.cfg` and
  `base/gamepad-d3xp.cfg` upstream), in each game's `dhewm.cfg`, until
  they are changed in the game: the left stick moves, the right one looks,
  R2 fires, cross jumps, R3 crouches, L3 runs, square reloads, L1 and R1
  change weapon, the d-pad picks one, L2 is the flashlight (in Resurrection
  of Evil, the d-pad's down), the share button the PDA, and OPTIONS the
  menu. In the menus, either stick moves the cursor and cross clicks.
- Graphics are OpenGL (a compatibility profile: Doom 3 draws with ARB
  vertex and fragment programs) with Mesa (zink on RADV), at 1920x1080.
  On a 4K screen (PS4 Pro, PS5) the system upscales that; to draw at
  3840x2160 instead, which is much slower, set `r_ps4OutputResolution 2160`
  in the console and start the game again (the game reads it from the
  saved `dhewm.cfg` at startup, before the rest of the config). The resolution
  in the game's menus does not change what is drawn: the window is always
  the whole screen.
- Sound is OpenAL Soft, on SDL's audio. Downloads from multiplayer servers
  are not built in (no cURL).
- On a PS4 Pro, the game runs in Pro mode.
- The console's output is in the kernel log (klog), and in
  `/download0/.data/dhewm3/dhewm3log.txt`.

## Add-on content
The game mounts the add-on content packages that are installed for it
(title id `DHEW00003`), and looks for game data in each one, as it does in
its own folder: after the package's folder, so the full game is played
rather than the demo. Two of them can be made here, from files that you
provide, in this repository's `base/` and `d3xp/`:

| Add-on                | Script              | Files                                          |
|-----------------------|---------------------|------------------------------------------------|
| Full game             | `build-fullgame.sh` | `base/pak000.pk4` to `base/pak008.pk4`         |
| Resurrection of Evil  | `build-d3xp.sh`     | `d3xp/pak000.pk4`, `d3xp/pak001.pk4`           |

The game data is that of Doom 3 1.3.1 (`pak006.pk4` to `pak008.pk4` and
`d3xp/pak001.pk4` are from the 1.3.1 patch); Doom 3: BFG Edition's is not
supported, see dhewm3's
[installation guide](https://dhewm3.org/#how-to-install). With the files in
place:

```sh
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-fullgame.sh
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-d3xp.sh
```

Each script makes the add-on's `param.sfo` and its pkg, next to the script,
from the GP4 project of the same name (`fullgame.gp4`, `d3xp.gp4`), which
lists the files: edit it if yours differ. `build-base.sh` takes nothing but
`dhewm.cfg` from `base/`, so the game's own package stays the same.

## How it is put together
The package is laid out like a dhewm3 installation: the executable is
`eboot.bin`, with the game libraries (`base.so`, `d3xp.so`) next to it, and
the game data in `demo/`. They are shared objects that the executable
loads, as on other systems: the executable is linked with `-rdynamic`, and
they are converted with `orbis-elf2self --main`, to use its C and C++
libraries. They export `GetGameAPI()` only
(`-fno-visibility-from-dllstorageclass`), or they would get the
executable's idlib.

The SDK's libunwind only knows the executable's unwind info, so each game
library registers its own when it is loaded: errors that the game raises
are exceptions that the engine throws through the game's frames. Doom 3 is
used to an 8 MiB stack, so the game runs in a thread with that much.
`build-base.sh` converts the programs, and makes the `param.sfo`, the GP4
project and the pkg.

## License
The patches and scripts here are under the same license as dhewm3, the GNU
General Public License version 3 or (at your option) any later version, see
[LICENSE](LICENSE). The game data that the build script downloads is not
part of this repository, and is under its own license.

# dhewm3 for PS4

[dhewm3](https://github.com/dhewm/dhewm3) (1.5.5), the Doom 3 source port, for the PS4, built with the [ps4-homebrew-dev SDK](https://github.com/ps4-homebrew-dev/sdk).

This repo holds the patches against upstream, the icon, the default config and the build scripts.

## Build

Requires git, cmake 3.31+, wget, LLVM 20+ and the SDK:

```sh
wget https://github.com/ps4-homebrew-dev/pacbrew/releases/latest/download/ps4-homebrew-dev.tar.gz
sudo tar xf ps4-homebrew-dev.tar.gz -C /
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-base.sh
```

This fetches dhewm3, applies `patches/`, downloads the Doom 3 demo data and writes the pkg next to the script. Set `DHEWM3_VER` to build another tag or revision (the patches may need updating).

## Game data

The pkg includes the demo. To play the full game or Resurrection of Evil, build add-on content from your own Doom 3 1.3.1 files:

| Add-on               | Script              | Files                                  |
|----------------------|---------------------|----------------------------------------|
| Full game            | `build-fullgame.sh` | `base/pak000.pk4` to `base/pak008.pk4` |
| Resurrection of Evil | `build-d3xp.sh`     | `d3xp/pak000.pk4`, `d3xp/pak001.pk4`   |

```sh
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-fullgame.sh
```

You can also copy the files to `/download0/.data/dhewm3/base` and `.../d3xp`. Savegames and `dhewm.cfg` are stored there too. BFG Edition is not supported.

## Notes

- Controls are dhewm3's gamepad bindings, editable in `dhewm.cfg`.
- Rendering is OpenGL through Mesa (zink on RADV) at 1080p. For 4K on a Pro, run `r_ps4OutputResolution 2160` in the console and restart.
- The log is at `/download0/.data/dhewm3/dhewm3log.txt`.

## License

GPLv3 or later, same as dhewm3. See [LICENSE](LICENSE). The downloaded game data has its own license.

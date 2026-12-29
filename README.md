# dhewm3 PS4 & PS5 port
Port of [dhewm3](https://github.com/dhewm/dhewm3) for jailbroken PS4s and PS5s.

## Building
With the LibreSCE SDK and its libraries installed, which are in the
[releases of pacbrew](https://github.com/libre-sce-dev/pacbrew/releases):
```
export LIBRE_SCE_SDK=/opt/libre-sce-sdk
./build-base.sh ps4
./build-base.sh ps5
```
This fetches dhewm3, downloads the Doom 3 demo's game data, and makes
`dhewm3-ps4.pkg` or `dhewm3-ps5.pkg`.

dhewm3 is built without changes. What the consoles need is in `sce.cmake`, which
is added to dhewm3's `CMakeLists.txt`, and `sce_main.cpp`, which starts the game.

## Game data
The config and the savegames are in the title's download data,
`/download0/.data/dhewm3/` in the game's sandbox.

The full game and Resurrection of Evil can be installed as add-on content, made
from your own game files in `base/` and `d3xp/`:
```
./build-fullgame.sh ps4
./build-d3xp.sh ps4
```
Use `ps5` for the PS5.

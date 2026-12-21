# dhewm3 PS4 & PS5 port
Port of [dhewm3](https://github.com/dhewm/dhewm3) for jailbroken PS4s and PS5s.

## Building
With the [LibreSCE](https://github.com/libre-sce-dev/pacbrew) homebrew SDK of
the console and its SDL2, OpenAL and Mesa packages installed:
```
PS4_HOMEBREW_SDK=/opt/ps4-homebrew-sdk ./build-base.sh ps4
PS5_HOMEBREW_SDK=/opt/ps5-homebrew-sdk ./build-base.sh ps5
```
This fetches dhewm3, applies the patches, downloads the Doom 3 demo's game
data, and makes `dhewm3-ps4.pkg` or `dhewm3-ps5.pkg`.

## Game data
The config and the savegames are in the title's download data,
`/download0/.data/dhewm3/` in the game's sandbox.

On the PS4, the full game and Resurrection of Evil can be installed as add-on
content (`build-fullgame.sh` and `build-d3xp.sh`, from your own game files).
There is no add-on content on the PS5.

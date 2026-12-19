# App Dock

App Dock puts compatible mod apps behind one **Apps** tile on the in-game phone. Open the tile and use the D-pad and A to launch an app. B returns to the phone home screen.

The folder discovers ordinary VISE phone registrations each time it opens. Mods that clone a stock tile, such as Larp Bot in its default setup, remain on the home screen. Icons are used for PandaMart, Pandakea, and Personal Vessel when their mods have installed the corresponding images. Other apps use letter tiles.

## Drag-and-drop install

Download the Windows ZIP from [App Dock v0.1.0](https://github.com/alladeen321123/app-dock/releases/tag/v0.1.0) and follow the included INSTALL.txt. It contains a prebuilt core for VISE 0.9.0.

## Build and install

Tested in single-player with VODKA and VISE 0.9.0 on title build 1.0.2.1. Requires the matching VISE Luau plugin and the standard VISE script libraries.

1. Check out [VISE v0.9.0](https://github.com/letilav0/VISE/tree/v0.9.0).
2. Run `git apply path/to/App-Dock/patches/vise-0.9.0-app-dock.patch` from the VISE source root.
3. Configure an x64 Release build with CMake and Visual Studio, enabling `VISE_BUILD_ADAPTERS` with `-DVISE_BUILD_ADAPTERS=ON`. Build the `vise_core_dll` target.
4. Close the game. Back up the runner's existing `vise_core.dll` and replace it with the built DLL. Copy `scripts/vodka_apps_hub.luau` into the runner's existing `scripts` folder.
5. Launch the game and open **Apps**. If needed, check `vise.log` for registration, handset binding, and handoff messages.

To uninstall, close the game, move the App Dock script out of the scripts folder, and restore the original VISE DLL. Recheck the patch before applying it to a newer VISE release.

## Credits

[VISE](https://github.com/letilav0/VISE) provides the phone registration and launch APIs. [TCats AIO](https://github.com/trashcat710/tcats-aio) demonstrated a folder interface drawn onto the handset render target.

# Exporting and publishing on itch.io

## 1. Export templates

Godot needs its export templates, of the same version as the editor
(4.8 stable). Download them from the official Godot site or from the editor:
*Editor → Manage Export Templates → Download and Install*.

From a terminal, on Linux:

```sh
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
mkdir -p ~/.local/share/godot/export_templates/4.8.stable
unzip -j Godot_v4.8-stable_export_templates.tpz -d ~/.local/share/godot/export_templates/4.8.stable
```

On Windows the folder is `%APPDATA%\Godot\export_templates\4.8.stable` and on macOS
`~/Library/Application Support/Godot/export_templates/4.8.stable`.

## 2. Export

```sh
tools/export.sh                # every platform
tools/export.sh Web Linux      # only some
```

Each build goes to `build/<platform>/`, with a zip ready to upload at
`build/protocolo-keter-<platform>.zip`. The `build/` folder is not committed.

Exports never include `game/assets/external/` (optional third-party art) or the
tests.

Notes per platform:

- **Web:** no threads, so it works on itch.io without special headers. The run
  and the profile are saved in the browser (IndexedDB); clearing the site's data
  deletes them.
- **Windows:** a single `.exe` with the data inside. The executable's icon needs
  [rcedit](https://github.com/electron/rcedit) set up in the editor
  (*Editor → Editor Settings → Export → Windows*); without it, the executable has
  Godot's icon, although the game window still has its own.
- **Linux:** a single `.x86_64` executable. It may need execute permission after
  unzipping (`chmod +x`).
- **Android:** a signed APK (`build/protocolo-keter-android.apk`) for arm64,
  armv7 and x86_64, landscape only. It needs the Android SDK and Java 17 set in
  *Editor → Editor Settings → Export → Android*, and a release keystore passed
  through environment variables, which are never committed:

  ```sh
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/release.jks
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER=alias
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=password
  tools/export.sh Android
  ```

  Keep a backup of the keystore: updates to an installed APK must be signed with
  the same key.
- **macOS:** a universal app (Intel and Apple Silicon), signed only locally and not
  notarised. The first time it must be opened with right-click → *Open*.
  Notarising it requires an Apple developer account.

## 3. The itch.io page

1. *Dashboard → Create new project*.
2. **Kind of project:** *HTML* if the web build is uploaded (it is played in the
   browser), or *Downloadable* if only the desktop builds are. All of them can go
   in the same project.
3. **Uploads:**
   - `protocolo-keter-web.zip` → tick *This file will be played in the browser*.
   - `protocolo-keter-windows.zip` → Windows platform.
   - `protocolo-keter-linux.zip` → Linux platform.
   - `protocolo-keter-macos.zip` → macOS platform.
4. **Embed options** (web build): viewport **1280 × 720**, enable the
   *Fullscreen button* and leave *Automatically start on page load* off (browsers
   do not play audio until the first click).
5. **Pricing:** free or pay what you want. The game has no purchases.
6. **Rating:** mark it as mature content (*Content → Contains mature content*):
   body horror, graphic violence and madness. There is no sexual content.
7. **Suggested tags:** deckbuilder, roguelike, card-game, horror, scp,
   turn-based, singleplayer.
8. **Description:** start from the README. It must include the licence notice
   below.

### Required licence notice

The game's content derives from the SCP Wiki and is distributed under
**CC BY-SA 3.0**. The itch.io page must say at least:

> Keter Protocol is based on the SCP Wiki (https://scp-wiki.wikidot.com) and is
> distributed under the Creative Commons Attribution-ShareAlike 3.0 licence. The
> authors of each SCP are listed in CREDITS.md. Source code: <repository link>.

Every zip already includes `LICENSE`, `LICENSE-CONTENT` and `CREDITS.md`.

## 4. Uploading with butler (optional)

[butler](https://itch.io/docs/butler/) uploads each build to its channel and only
sends what changed:

```sh
butler login
butler push build/web       user/protocolo-keter:web
butler push build/windows   user/protocolo-keter:windows
butler push build/linux     user/protocolo-keter:linux
butler push build/macos     user/protocolo-keter:mac
```

## 5. Before publishing

- `tools/test.sh` passes.
- Try the web build in a browser: start, save, reload the page and continue.
- Check that `game/assets/external/` is not in any zip.
- Review CREDITS.md in case an SCP was added.

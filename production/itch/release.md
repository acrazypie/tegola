# Releasing Tegola on itch.io

Downloadable builds for Windows, Linux and macOS.

## 1. Build

```bash
tools/build/export.sh
```

This writes three zips to `build/exports/` (gitignored):

| File | Contents | Size (approx.) |
|------|----------|----------------|
| `tegola-1.0-windows.zip` | `Tegola.exe`, one file, game data embedded | 38 MB |
| `tegola-1.0-linux.zip` | `Tegola.x86_64`, one file, game data embedded | 28 MB |
| `tegola-1.0-macos.zip` | `Tegola.app`, universal (Intel and Apple Silicon), ad-hoc signed | 59 MB |

The script needs Godot 4.7.2 and its export templates (Editor > Manage
Export Templates). It uses `$GODOT`, then `godot` on PATH, then the Flathub
Godot. On first run it copies `tools/build/export_presets.template.cfg` to
`export_presets.cfg`, which is gitignored because Godot stores signing
passwords there.

The version comes from `application/config/version` in `project.godot`.
The start screen shows it and the script names the zips after it, so bump
it there before a release. The icon is `icon.svg` at the project root.

## 2. Upload by hand

On the game's itch.io page: Edit game > Kind of project: **Downloadable** >
Uploads > Upload files. Upload the three zips and tick the matching platform
box on each (Windows, Linux, macOS). This makes the itch app and the download
button offer the right file.

## 3. Or upload with butler

[butler](https://itch.io/docs/butler/) uploads only what changed and keeps
version numbers. After `butler login`:

```bash
butler push build/exports/tegola-1.0-windows.zip egenesio/tegola:windows --userversion 1.0
butler push build/exports/tegola-1.0-linux.zip   egenesio/tegola:linux   --userversion 1.0
butler push build/exports/tegola-1.0-macos.zip   egenesio/tegola:mac     --userversion 1.0
```

The page is https://egenesio.itch.io/tegola, so the target is
`egenesio/tegola` (the itch username, not the GitHub one). Channel names
containing `windows`, `linux` or `mac` get the platform tag automatically.

## macOS: unsigned build

The Mac build is ad-hoc signed, not signed with an Apple Developer ID or
notarized (that needs a paid Apple Developer account, 99 USD a year). macOS
will block the first launch. Players downloading through the itch.io app
are not affected. For the page, under the macOS download:

> **macOS:** the game isn't notarized by Apple, so the first launch is
> blocked. Unzip, then right-click (or Control-click) Tegola and choose
> **Open**, then **Open** again. On macOS 15 and later, if there is no Open
> button: try to open it once, then go to System Settings > Privacy &
> Security, scroll down and click **Open Anyway**.
>
> If macOS says the app "is damaged", run this in Terminal:
> `xattr -dr com.apple.quarantine /path/to/Tegola.app`

## Linux

The zip keeps the executable bit. If a file manager drops it:
`chmod +x Tegola.x86_64`.

## Windows

The exe isn't code-signed, so SmartScreen may show "Windows protected your
PC". Players click **More info** > **Run anyway**. Worth one line on the
page.

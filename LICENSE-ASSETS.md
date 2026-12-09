# Tegola: what the licenses cover

Tegola's source code is public so people can read it, learn from it and reuse
it. The game itself, as a finished product, is sold on itch.io:
https://egenesio.itch.io/tegola

## Code: MIT

The MIT license in [LICENSE](LICENSE) covers the source code and engine files:

- GDScript code in `src/` (`*.gd`, `*.tscn`, `*.uid`)
- Shaders in `assets/shaders/`
- `assets/data/tuning.tres`, `project.godot` and Godot `*.import` files
- Build scripts in `tools/`

You can use, change and redistribute that code, including in commercial
projects, as long as you keep the copyright and license notice.

## Name, icon and creative material: all rights reserved

Copyright (c) 2026 Elisa. All rights reserved.

These are **not** covered by the MIT license:

- The name "Tegola" and the game's title, logo and branding
- `icon.svg` and every image in `.github/assets/` and `production/`
- The itch.io page text and styling in `production/itch/`
- The design documents in `design/`

You can look at them here, but you can't copy, redistribute, sell or reuse
them without written permission. In particular, you may not distribute or sell
builds of the game under the Tegola name or with its icon, or present a build
as the official game. If you make something from the code, give it your own
name and look.

## Third-party assets

These keep their own licenses:

| Asset | License |
|---|---|
| Shantell Sans (`assets/fonts/ShantellSans-*.ttf`) | SIL Open Font License 1.1, see `assets/fonts/ShantellSans-OFL.txt` |
| Pixelify Sans (`assets/fonts/PixelifySans.ttf`) | SIL Open Font License 1.1, see `assets/fonts/OFL.txt` |

## Earlier versions

Code published before this file was added (up to and including the v1.0 tag)
was released under the MIT license alone and stays available under it.

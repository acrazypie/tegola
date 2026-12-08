<h1 align="center">
  <img src=".github/assets/tegola-banner.png" alt="Tegola" width="720">
</h1>

*A quiet night of fixing roofs and bonking robots.*

Tegola is a small, cozy isometric game made in Godot. A floating village sits
under the moon, lanterns glowing on every roof, while a few robots pry the tiles
loose. Your mouse pointer is the hammer: bonk the robots, sweep up the scraps
they drop, and patch every roof back up. No health, no timer, no game over.

## How it plays

- **Bonk.** Click a robot to swing the hammer. Scuttlers pop in one hit,
  Pryers take two, Bruisers four. Crates on the roofs break too.
- **Sweep.** Robots and crates burst into purple scraps. Run the cursor over
  them to pick them up.
- **Fix.** Broken roofs flash yellow. Hold the button on one for about a second
  and three scraps patch it.

## Controls

| Input | Action |
|---|---|
| Left click | Swing the hammer; hold on a broken roof to fix it |
| Right-drag, WASD, arrow keys, screen edges | Move the camera |
| Mouse wheel | Zoom |
| Esc | Pause |

## Running it

You need [Godot 4.7](https://godotengine.org/download) (standard build, not .NET).

1. Clone the repo.
2. Open `project.godot` in the Godot editor, or run `godot --path .` from the
   repo root.
3. Press F5 to play.

## Project layout

| Path | What's there |
|---|---|
| `src/` | GDScript game code, by system (`actors`, `gameplay`, `ui`, `world`, ...) |
| `src/main.tscn` | Main scene |
| `assets/` | Fonts, shaders, and `data/tuning.tres` with every gameplay value |
| `design/game-brief.md` | The design brief: pitch, core loop, scope |
| `production/` | Bug notes and the itch.io page |

## Credits

- Design and development: Elisa
- Font: [Pixelify Sans](https://fonts.google.com/specimen/Pixelify+Sans),
  SIL Open Font License 1.1 (see `assets/fonts/OFL.txt`)

## License

See [LICENSE](LICENSE).

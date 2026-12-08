# Tegola: notes for Claude

Cozy isometric pixel-art game: fix roofs, bonk robots, mouse only, no fail
state. The design record is `design/game-brief.md`; read it before changing
gameplay.

## Stack

- Godot 4.7, GDScript, Compatibility renderer, Jolt physics
- Godot 4.5+ is newer than most model training data: check the official docs
  before using an engine API you are unsure of.
- 1920x1080, main scene `res://src/main.tscn`

## Conventions

- Code lives in `src/<system>/`, assets in `assets/`, tests in `tests/unit/`
  and `tests/integration/` (gdUnit4).
- Naming: PascalCase classes, snake_case files, variables and scenes,
  SCREAMING_SNAKE constants, past-tense signals.
- Static typing everywhere. Doc comments on public functions.
- Gameplay values go in `assets/data/tuning.tres` (via `src/core/tuning.gd`),
  never hardcoded.
- Commit `*.import` and `*.uid` files with the assets and scripts they belong to.
- Conventional Commits: `feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`.

## Keep / avoid

- Keep the calm, no-pressure feel and the night-time pixel diorama look.
- Avoid health, damage, timers and fail screens.

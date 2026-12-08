# Game Brief: Tegola

## In your words

"A chill game you can play to relax. Fix rooftops and kill robots."
First-person, single-player, arcade, stylized and cartoon-like — then made
isometric, in a pixel-art style like a cozy autumn cottage diorama. Then:
1920x1080, no avatar for the player, played with the mouse; a start screen and
a settings screen with everything a desktop game needs.

Then, from the RoofBot page in Notion: add the scraps mechanic, and redesign to
its feel and setting (always night, pastel colours, lighting first, a small
wrench cursor, hot-spots that flash yellow, scraps that glow purple,
recognisable enemies). Name stays Tegola.

**Pitch:** A quiet night of fixing roofs and bonking robots.

## Look and references

Isometric pixel-art diorama of a floating village, always at night: navy sky
with stars, moonlight, a warm lantern on every roof, glowing windows. Pastel
palette: periwinkle slate roofs, lilac brick, mint grass, pink blossom trees.
Hard toon shading, 1-px dark outlines, low-res render scaled up by whole pixels.
Broken roofs (hot-spots) flash yellow; scraps glow purple; robots are coral with
a red eye. Chiptune sound, slow minor-pentatonic lullaby.

## First minute

The title screen sits over the slowly drifting village. Press Play: the pointer
becomes a pixel wrench. Yellow hot-spots flash on the roofs. You have no scraps,
so you bonk a robot: it pops into purple scraps, you sweep over them, then hold
on a hot-spot until it patches in mint. *(guessed)*

## Challenge

Light: keep enough scraps coming in (robots, crates) while robots pry new holes.
No damage, no timer. *(guessed)*

## Core loop

Bonk robots / smash crates → sweep up scraps → hold on a hot-spot to fix it
(3 scraps) → new robot drops in.

## Goal & fail state

Goal: fix every roof. No fail state: robots never hurt you. Scraps reset every
game (every level, once there are levels). *(provisional)*

## Features

- The mouse pointer is the wrench; no avatar
- Camera: right-drag, WASD/arrows, screen edges; wheel zoom
- Scraps: dropped by robots (Scuttler 2, Pryer 4, Bruiser 8) and crates (2);
  picked up by sweeping the cursor over them; a repair costs 3
- Hot-spots: hold the button ~1.2 s to fix; flashing shader (steady with
  Reduce flashing)
- Robots: three kinds (1, 2, 4 bonks), drop in, wander, pry new holes,
  knockback off edges
- Crates on roofs: 2 taps, respawn after 40 s
- Start screen, pause menu, settings (display, sound, controls, accessibility)
- HUD: scraps counter, fixed/bonked counters, calm meter, cursor tag, toasts
- Ambient life: smoke, blossom, bunnies, fireflies, stars, lanterns; chiptune audio

## Your systems

Mouse camera, wrench picking, scraps, holes and patches, crates, robot kinds and
behaviour, spawning, menus and settings, HUD, procedural audio. All tuning in
`assets/data/tuning.tres`.

## Keep

The calm, no-pressure feel. The pixel-art diorama look at night.

## Avoid

Health, damage, timers, fail screens.

## Out of scope

Multiplayer, story, unlocks, a walking avatar, gamepad and touch controls.

## Build order

1. Village and holes *(done)*
2. Mouse tool and camera *(done)*
3. Robots and spawning *(done)*
4. Start screen, pause, settings, HUD, audio, ambient life *(done)*
5. Scraps, crates, robot kinds, night redesign *(done)*
6. Next: levels (fix every roof to finish one; scraps reset), playtest tuning,
   export presets

# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project uses
[Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-03

### Added

- Three handheld marker lights for Z-City: **Safe light** (green),
  **Special hazard light** (yellow) and **Danger light** (red).
- Hold-to-aim / release-to-throw controls with high and low throws, plus `R`
  to lower the light without throwing.
- Ignition flash on landing (2 s delay), then a steady glow with a breathing
  pulse.
- Sticky / non-sticky mode toggled from the Z-City action radial. Default is
  non-sticky; sticky lamps attach to walls, vehicles and movable props and
  follow them.
- Per-colour stack counts, 12 lamps total, 0.5 weight each.
- `+use` (default `E`) pickup for lamps dropped as weapons; thrown lamps are
  not retrievable.
- 25 HP durability: one 9mm Parabellum round destroys a lamp; buckshot, melee
  and explosions also damage it.
- Client-side quality presets via `hg_marklight_quality` (`0` low, `1` medium,
  `2` high).
- Weapon icons for all three colours and a `Zcity Sign` spawnmenu category.

### Fixed

- Removed a recursive `Give → PickupFunc → Give` loop that could overflow the
  Lua stack.
- Passive pickup attempts when walking near a ground lamp now require the
  player to actively press `+use`.
- Ground lamps are now marked for `+use` pickup regardless of how they were
  created.
- Full-inventory pickup spam is throttled.
- Dynamic lights no longer vanish when the lamp is outside the player's view.
- Sticky lamps follow moving props and vehicles instead of being welded to the
  world.

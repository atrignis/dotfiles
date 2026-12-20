# Token schema (v1, engine-agnostic)

Pipeline (planned): `palette source (hand-made or engine adapter)` → `tokens.json` + `palettes/<name>.json` → per-app template → `generated/`.
No engine, template, generator or switcher exists yet. An engine, if chosen later, only fills a `palettes/<name>.json` with the roles below.

## Files
| File | Holds | Varies per palette |
|---|---|---|
| `tokens.json` | shape, borders, spacing, layout, fonts, sizes, opacity, blur, motion, cursor | no |
| `palettes/dark.json`, `palettes/light.json`, `palettes/black.json` | `color`, `terminal`, `icon-theme`, `wallpaper` | yes |

Each value is defined once. Templates read these files only; no literal colours, sizes or font names in templates.

## Conventions
- Names are kebab-case and describe purpose (`surface-raised`), never hue (`green`) or app (`kitty-bg`). Exception: terminal slots use ANSI names because that is their purpose.
- Colours: `#RRGGBB`, uppercase, no alpha. Alpha comes from `opacity.*`. Other forms (`RRGGBB`, `rgba()`, `0xAARRGGBB`, RGB triples) are derived by the generator, never stored.
- Lengths: integers in logical px. Templates convert (e.g. GTK/Qt fonts in pt = px × 0.75).
- Durations: integers in ms. Easing: cubic-bezier control points `[x1, y1, x2, y2]`.
- Opacity: 0.0 to 1.0.
- `$doc` points here; `version` is bumped on any rename or removal.

## tokens.json
| Key | Type | Meaning |
|---|---|---|
| `radius` | px | corner radius everywhere; 0 by default, `switch.sh --radius 0..20` |
| `border.inner` | px | window/panel edge line (focus colour) |
| `border.gap` | px | gap between the two lines, colour `base` |
| `border.outer` | px | outer line, colour `border` |
| `border.divider` | px | separators inside panels and bar |
| `border.focus` | px | focus line on controls |
| `border.bar-edge` | px | single line on the bar's window-facing edge |
| `border.fallback-single` | px | window border if the double border plugin is dropped |
| `spacing.{xxs,xs,sm,md,lg,xl}` | px | 2, 4, 8, 12, 16, 24 |
| `layout.*` | px / count | `bar-position` (`left`, `right`, `top`, `bottom`; `switch.sh --bar-position`), gaps, bar width and cell, icon size, row heights, panel padding, width (416) and max height, launcher and notification sizes, emoji grid columns and rows (9, 6), desk widgets: `desk-block` (tty-clock block, 10) and `desk-tile` (2048 tile, 40) |
| `font.{ui,mono,icon,icon-mono,clock,arabic,arabic-alt,verse-arabic,verse-latin,emoji}` | family name | exact fontconfig family names (`clock`: DSEG7 Classic, ttf-dseg 0.46) |
| `font.fallback-ui`, `font.fallback-mono` | list | fallback order after the primary family |
| `font-size.{small,ui,title,mono,mono-large,display,clock,emoji}` | px | 11, 13, 15, 13, 16, 30 (calendar clock), 12 (bar clock: two digits = 20 px wide), 24 (emoji picker glyphs) |
| `font-weight.{regular,medium,semibold,bold}` | CSS weight | 400 to 700 |
| `opacity.{window,bar,notification}` | 0–1 | solid surfaces, 1.0; `window` and `bar` can be lowered with `switch.sh --window-opacity 50..100` / `--bar-opacity 0..100` (user choice: contrast is not checked for these) |
| `opacity.{panel,launcher}` | 0–1 | the only translucent surfaces, 0.92 |
| `opacity.min-text-surface` | 0–1 | floor for any surface carrying text; contrast is checked at this value |
| `opacity.lock-dim` | 0–1 | `color.base` laid over the blurred wallpaper behind the lock screen, 0.25 |
| `blur.{enabled,size,passes,popups,new-optimizations}` | | Hyprland blur settings |
| `blur.surfaces` | list | surface kinds allowed to be blurred: `launcher`, `panel` |
| `motion.enabled` | bool | false forces all durations to 0 |
| `motion.{instant,fast,normal}` | ms | 0, 100, 150 |
| `motion.easing` | bezier | ease-out |
| `motion.window` / `motion.workspace` | style | Hyprland styles, `normal` duration: window `fade` (no movement) or `slide`/`popin`/`gnomed`; workspace `none` (instant) or `slide`/`slidevert`/`fade`/`slidefade`/`slidefadevert`; now `slide` / `slide` |
| `cursor.{theme,size}` | default; the theme panel choice (current.json `cursor`, `cursor-size`) overrides it | Adwaita, 24 |
| `timeout.notification` | ms | how long a notification stays; 5000 |
| `timeout.notification-critical` | ms | same for critical urgency; 0 = until dismissed |

## palettes/<name>.json
| Key | Meaning |
|---|---|
| `name`, `variant` | palette id; `variant` is `dark`, `light` or `black` (black = dark with a true-black `base`; drives GTK/Qt prefer-dark like dark; icon theme Papirus-Dark) |
| `color.base` | darkest (dark) / dimmest (light) surface: bar, sunken areas, border gap |
| `color.surface` | windows, panels, terminal background |
| `color.surface-raised` | popups, menus, hover rows |
| `color.border` | inactive and decorative lines (not a state signal) |
| `color.border-active` | focused window / panel inner line |
| `color.text`, `color.text-muted` | primary and secondary text and glyphs |
| `color.accent`, `color.on-accent` | focus, active state, primary action; text on an accent fill |
| `color.selection` | selected row or text background (text on it is `text`) |
| `color.success`, `warning`, `error`, `info` | status; always paired with an icon or word |
| `terminal.{background,foreground,cursor}` | terminal basics |
| `terminal.{black,red,green,yellow,blue,magenta,cyan,white}` and `bright-*` | ANSI 16 |
| `icon-theme` | Papirus-Dark / Papirus-Light |
| `wallpaper` | path set by the future switcher; `null` until then |

## Proposed values
| Role | Dark | Light |
|---|---|---|
| base | `#101513` | `#E4E8E5` |
| surface | `#161B19` | `#F2F4F2` |
| surface-raised | `#1F2522` | `#FFFFFF` |
| border | `#36403B` | `#AEB7B2` |
| border-active / accent | `#6FC3A0` | `#1D6B52` |
| on-accent | `#0E1311` | `#FFFFFF` |
| selection | `#2A4A3D` | `#C5E3D5` |
| text | `#E1E6E3` | `#1A201D` |
| text-muted | `#98A39D` | `#55605A` |
| success | `#A7C76B` | `#4B6A12` |
| warning | `#DDB463` | `#805B00` |
| error | `#E8837A` | `#AD3328` |
| info | `#82AEDC` | `#2B5D99` |

## Contrast (WCAG 2 relative luminance; computed 2026-11-28)
Floor: 4.5:1 for text, 3:1 for state-carrying lines. `border` is decorative and exempt.

| Pair | Dark | Light |
|---|---|---|
| text on surface / raised / base | 13.80 / 12.35 / 14.60 | 14.98 / 16.56 / 13.38 |
| text-muted on surface / raised / base | 6.69 / 5.99 / 7.08 | 5.92 / 6.55 / 5.29 |
| accent on surface / raised / base | 8.29 / 7.42 / 8.77 | 5.80 / 6.41 / 5.18 |
| success on surface / raised / base | 9.15 / 8.19 / 9.68 | 5.64 / 6.23 / 5.04 |
| warning on surface / raised / base | 8.95 / 8.01 / 9.47 | 5.56 / 6.15 / 4.97 |
| error on surface / raised / base | 6.61 / 5.91 / 6.99 | 5.79 / 6.40 / 5.17 |
| info on surface / raised / base | 7.50 / 6.71 / 7.94 | 6.07 / 6.71 / 5.43 |
| on-accent on accent | 8.92 | 6.41 |
| text on selection | 7.75 | 12.08 |
| border-active on surface | 8.29 | 5.80 |
| border on surface (decorative) | 1.62 | 1.86 |

Translucent surface (`surface` at `opacity.min-text-surface` 0.92) over the worst wallpaper:
| | Dark over white | Dark over black | Light over white | Light over black |
|---|---|---|---|---|
| text | 11.05 | 14.08 | 15.11 | 12.51 |
| text-muted | 5.36 | 6.82 | 5.98 | 4.95 |
| accent | 6.64 | 8.46 | 5.85 | 4.84 |

Terminal colours against `terminal.background`:
| Slot | Dark | Light |
|---|---|---|
| foreground | 13.80 | 14.98 |
| red / green / yellow / blue | 6.61 / 9.15 / 8.95 / 7.50 | 5.79 / 5.64 / 5.56 / 6.07 |
| magenta / cyan | 7.54 / 8.43 | 6.00 / 5.69 |
| bright red / green / yellow / blue | 8.57 / 11.31 / 11.13 / 9.64 | 4.52 / 4.53 / 4.62 / 4.81 |
| bright magenta / cyan | 9.84 / 10.65 | 4.66 / 4.63 |
| bright-black (comments, suggestions) | 3.09 (secondary text, below AA by design) | 5.09 |
| black / white / bright-white | 1.19 / 10.52 / 15.60 | 14.98 / 1.20 / 1.11 |

Exempt slots (used as backgrounds, not text, in that variant): dark `black`; light `white`, `bright-white`.

## Generated palettes (`palette.sh`, added 2026-11-30)
`theme/palette.sh VARIANT ACCENT` (VARIANT dark, light or black) prints a palette built from `palettes/VARIANT.json` (the reference, hue ~165, jade).
ACCENT is a preset from `accents.json` (`green` = reference unchanged, `teal` 200, `indigo` 285, `violet` 315, `rose` 350),
`#RRGGBB` (hue only), or `hue:N`. Colour maths: `lib/color.jq` (OKLCH, WCAG contrast).
- Rotated to the accent hue, lightness and chroma kept (chroma clipped to sRGB): `base surface surface-raised border border-active text text-muted accent on-accent selection`, `terminal.{background foreground cursor black white bright-black bright-white}`.
- Fixed: `success warning error info`, ANSI colours. Hues within 20 degrees of a status hue (26/82/125/250) are pushed out.
- Floors checked on every output (else it fails, printing nothing): text, text-muted, accent >= 4.5 on base/surface/raised and on 0.92 surface over white and black; on-accent/accent and text/selection >= 4.5; border-active/surface >= 3. Accent lightness is nudged 0.01 per step (max 30) if needed.
- Sweep 2026-11-30: hues 0..355 step 5, both variants: all pass, no nudges. `green` reproduces both reference files exactly.
- Extra keys: `name` (`VARIANT-ACCENT`), `source` {accent, hue, lightness-nudges}. `render.sh` takes the file path in place of a palette name.

## Changing the schema
1. Reuse a role if one fits. 2. Name by purpose. 3. Add it to both palettes (or `tokens.json`) in the same commit.
4. Recompute and update the contrast tables for any colour change. 5. Bump `version` on rename or removal.

## Black variant (added 2026-12-10)
`palettes/black.json` = dark with base `#000000`, surface `#060908`, surface-raised `#121715`, border `#2F3833`, selection `#1F3A30`, terminal.background `#060908`; every other value (accent, text, status, ANSI) is dark's. Lowest pair contrast: text-muted/surface-raised 6.95, error/surface-raised 6.87, accent/base 9.99, text/base 16.63. `palette.sh black green` reproduces the file; sweep hues 0..355 step 5: all pass. All 19 templates render with it (scratch copy), pass their format checks, a second render is unchanged.

## Overrides: `--set`, `--fix`, `--force` (added 2026-12-10)
`palette.sh VARIANT ACCENT [--set ROLE=#RRGGBB]... [--fix] [--force]`: the manual-colour backend for the Quickshell picker.
- Order: palette from variant + ACCENT (hue rotation, accent nudge), then overrides on top, then the contrast floors again. ACCENT still tints the neutrals that are not overridden (pass the wheel's accent hex as ACCENT for a matching tint).
- Roles: every key under `color` and `terminal` (`terminal.red`, `terminal.cursor`, ...). Dependents follow unless set: `border-active` and `terminal.cursor` <- accent, `terminal.background` <- surface, `terminal.foreground` <- text, `surface-raised` <- surface (reference lightness step, flipped on mid-tones), `selection` <- 25 % accent over base (when base or accent is set).
- Floors missed and no flag: prints the failing pairs on stderr, exit 1, no palette. `--fix`: moves the blamed colour's OKLCH lightness 0.01 per step (max 60; on-accent 0.02 toward the better of black/white; selection toward base; dependents follow); still failing after 60 = same error. `--force`: prints the palette anyway; failures in `source.warnings` and on stderr.
- Output adds `source.overrides`, `source.fix-steps`, `source.warnings`; name gets `-custom`.
- Bug fixed same day: `checks` returned a stream, so only the first group (text/text-muted/accent on the backgrounds) was ever evaluated; on-accent, text/selection and border-active/surface were not enforced. Now all are. Re-sweep after the fix: hues 0..355 step 5 x dark/light/black = 216, plus all 67 wallpaper hues x 3 variants: 0 failures; green still reproduces all three reference files.
- Tested (2026-12-10): passing override; text #555 fails, `--fix` -> #949494 (21 steps), `--force` prints with 6 warnings; light text #BBB `--fix` -> #616161; selection #FFF `--fix` -> #666666; accent+on-accent yellow `--fix`; surface #FFF cannot be fixed (error, as it should); unknown role and bad hex rejected; `--fix` output identical on rerun; 19 templates render a custom palette.

## Switcher: `theme/switch.sh` (added 2026-12-10)
`switch.sh [--variant dark|light|black] [--accent PRESET|#HEX|hue:N|wallpaper] [--wallpaper NAME|PATH] [--set ROLE=#HEX]... [--reset] [--font ROLE=FAMILY] [--reset-fonts] [--fix] [--force] [--dry-run] [--live[=LIST]] [--rollback]`
- State: `theme/current.json` {variant, accent, wallpaper, copy, overrides, fix, force, palette, icon-theme, hue}; options not given come from it (first run: dark, green, no wallpaper). `--wallpaper` sets the accent from its hue (grey keeps the current one); `--set` replaces stored overrides, `--reset` clears them.
- Fonts (2026-12-19): `--font` roles ui, mono, clock, arabic, verse-arabic, verse-latin; installed families only (`fc-list`); stored as `fonts` in current.json and merged over `font.*` at render time. They survive `--reset` and theme changes; `--reset-fonts` clears them. The gtk live step also sets gsettings font-name, document-font-name and monospace-font-name. Sizes, icon and emoji fonts are not switchable.
- Flow: palette.sh -> render all templates into `theme/cache/stage.*` (`RENDER_OUT` in render.sh) -> format checks (bash -n, luac -p, zsh -n, rofi -rasi-validate) -> `--dry-run` stops -> snapshot `generated/` + current.json into `theme/cache/previous/` -> move changed files -> write current.json. `--rollback` restores that snapshot.
- Live steps run only with `--live[=awww,mako,kitty,hypr,gtk]`; otherwise printed as "would run". Commands: `awww img -t none <copy>`, `makoctl reload`, `pkill -USR1 -x kitty` (kitty docs: SIGUSR1 reloads config), `hyprctl reload`, gsettings color-scheme / icon-theme / gtk-theme (`adw-gtk3-dark` for dark and black, `adw-gtk3` for light; both themes and Papirus-{Dark,Light} installed). Claude never runs it except `--dry-run`.
- Tested 2026-12-10: real tree `--dry-run` (defaults; black + wallpaper) wrote nothing; in a scratch copy with stub commands: apply, rerun = 0 changes, variant change keeps wallpaper/accent, `--live=gtk,mako` ran exactly those stubs, no `--live` ran none, stored `--set ... --fix` persists across variants, `--rollback` restored variant + overrides. Not tested: the real live commands, Hyprland/Quickshell reload behaviour.
- Note: a hue near the info colour (250) is pushed to 270 by palette.sh, so a blue wallpaper gets a violet-leaning accent.

`switch.sh --token NAME=VALUE|default` overrides one gap, border, motion or blur token (allowed names and ranges: `token_ok` in switch.sh); stored in current.json "tokens".

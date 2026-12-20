# Design language

Status: approved direction (2026-11-28). Values live in `tokens.json` and `palettes/*.json`; this doc explains them.
Schema: `tokens.schema.md`. Review: `design-review-checklist.md`. Inputs: `design-brief.md`.
No theme engine is chosen. Nothing here is wired into any app yet.

## 1. Character
Quiet graphite with a faint green tint, one jade-green accent, square everywhere.
Depth comes from three surface steps and a double border, never from shadows or effects.
The accent is scarce: focus, selection, the active window and the one primary action in a view. If everything is green, nothing is.

## 2. Target
One screen: LVDS-1, 1366x768, scale 1 (treat as 96 logical DPI). Intel HD 3000, so every effect is a cost.
Design at this size first. No layout may assume more than 768 px of height.

## 3. Shape
- `radius = 0` everywhere by default: windows, bar, panels, buttons, inputs, notifications, rofi, selection highlights. The settings window can round them (user 2026-12-19).
- No shadows. No gradients. No outlines drawn with transparency.

## 4. Borders
The frame is a **double border**: line, gap, line.

| Part | Width | Colour token |
|---|---|---|
| inner line (window edge) | 2 px | `border-active` when focused, `border` otherwise |
| gap | 3 px | `base` |
| outer line | 2 px | `border` |

7 px per side. Previous setup for reference: native 2 px plus borders-plus-plus 7 px and 2 px.
- **Windows:** Hyprland native border = inner line; the borders-plus-plus plugin draws gap and outer line (2 extra borders).
  The plugin is ABI-bound and needs a rebuild after Hyprland upgrades; its draw order and cost are unverified until the Hyprland stage.
  Fallback if the plugin is dropped: inner line only (`border.fallback-single`).
- **Panels and rofi:** same double border (2/3/2), drawn by the app itself.
- **Settings window** (user 2026-12-20): an ordinary floating window, so Hyprland draws its border; `base` sidebar, `surface` page. Settings live there; panels are for quick controls.
- **Bar:** floating on the left (default), right, top or bottom edge (settings window, user 2026-12-19), `gaps-out` (8 px) from that edge and the two beside it, single 2 px `border` line all round (user decision 2026-11-30; was an edge-only line on a screen-edge strip).
- **Dividers** inside panels and the bar: 1 px `border`.
- **Focus indicator** on controls (buttons, list rows, inputs): 2 px `accent` line or `selection` fill; never colour alone without a shape change for state that matters.

## 5. Density and spacing
Base unit 4 px. Steps: `2 4 8 12 16 24`. Use only these.
- Window gaps: inner 4 px, outer 8 px (was 14).
- Bar width: 36 px (was 52). Icon cell 28x28, icon glyph 16 px.
- Panel padding 12 px; row height 28 px (compact) / 32 px (touch-ish, Wi-Fi and Bluetooth lists); gap between rows 2 px.
- Rofi: width 480 px, 8 visible rows of 28 px.
- Notifications: width 320 px, padding 8 px, max 3 visible.
- Popups must fit 768 px minus outer gaps: max panel height 720 px.

## 6. Typography
| Role | Family | Size | Weight |
|---|---|---|---|
| UI | Adwaita Sans | 13 px | Regular; Medium for emphasis |
| UI small (captions, bar labels) | Adwaita Sans | 11 px | Medium |
| UI title (panel headings) | Adwaita Sans | 15 px | SemiBold |
| Mono (terminal, editor, code) | GoogleSansCode Nerd Font Mono | 13 px | Regular; Bold for bold |
| Mono large (fastfetch header, big readouts) | GoogleSansCode Nerd Font Mono | 16 px | Medium |
| Display (calendar panel clock) | DSEG7 Classic | 30 px | Regular |
| Bar clock | DSEG7 Classic | 12 px | Bold, in a `surface-raised` box with 4 px padding |

Fallback chains (all installed, checked with `fc-list` 2026-11-28):
- UI: Adwaita Sans → Noto Sans Arabic UI → Noto Sans → Symbols Nerd Font → Noto Color Emoji
- Mono: GoogleSansCode Nerd Font Mono → Noto Sans Arabic UI → Symbols Nerd Font Mono → Noto Color Emoji
- Arabic (layout `ara`): Adwaita Sans and Google Sans Code have no Arabic; Noto Sans Arabic UI fills it, Noto Naskh Arabic as a second choice.

Packages: `adwaita-fonts` 51.0, `ttf-googlesanscode-nerd` 3.5.1, Noto from the repos. Nothing to install.
Rules: two families only (UI and mono), plus one exception: the clocks (bar and calendar) use DSEG7 Classic, a seven-segment font (user decision 2026-11-30; `ttf-dseg`), digits only, with dim "88" ghost segments behind. A second exception: the desk verse widget sets poetry in `verse-arabic` (Noto Nastaliq Urdu, user choice 2026-12-19) and `verse-latin` (Cormorant Garamond, `ttf-cormorant`; italic for the line, upright for the name). The settings window can override the families (user request 2026-12-19); this table is the default set. No italics in chrome. No all-caps labels longer than one word.

## 7. Icons
- Glyph icons in the bar, panels and rofi: Symbols Nerd Font, 16 px, coloured `text` or `text-muted`; `accent` only when the icon is the active state.
- App icons: Papirus (`Papirus-Dark` with the dark palette, `Papirus-Light` with the light one).
- Cursor: Adwaita, 24 px (the current `XCURSOR_SIZE=3` is a typo to fix at the Hyprland stage).
- One icon per meaning across all apps (e.g. one Wi-Fi glyph set, one volume glyph set).

## 8. Colour
Two palettes with identical role names: `palettes/dark.json`, `palettes/light.json`.
Roles: `base` (bar, sunken areas, border gap) < `surface` (windows, panels) < `surface-raised` (popups, hover);
`text`, `text-muted`; `accent`, `on-accent`, `selection`; `border`, `border-active`; `success`, `warning`, `error`, `info`.
- Accent is jade green; success is a yellower lime so the two stay distinct. Status always pairs colour with an icon or word.
- `border` (inactive) is decorative and intentionally low contrast (about 1.6 to 1.9 against surface). Anything that signals state uses `border-active` or `accent`.
- Every text pair meets WCAG AA (4.5:1). Ratios are listed in `tokens.schema.md`.
- Terminal 16 colours are their own group, tuned to the same hues.

## 9. Transparency and blur
Default is solid. Exactly two surface kinds may be translucent:

| Surface | Opacity | Blur |
|---|---|---|
| App windows, active and inactive | 1.0 | none |
| Bar | 1.0 | none |
| Notifications (mako), OSD | 1.0 | none |
| Rofi launcher | 0.92 | yes |
| Control centre, Wi-Fi, Bluetooth panels | 0.92 | yes |

- Blur is done by Hyprland only (layer surfaces). Settings: size 6, 1 pass, popups off, `new_optimizations` on. Was size 8, 2 passes, popups on.
- No blur, shader, MultiEffect or OpacityMask inside QML.
- Lowest allowed opacity is 0.92: text contrast is checked at that value over pure white and pure black wallpaper.
- Solid fallback: set `opacity.panel = 1.0` and `blur.enabled = false`; nothing else changes.
- Cost on HD 3000 is **unmeasured**. Measure before and after at the Hyprland stage.

## 10. Motion
Little and short. Windows and workspaces slide (user decision 2026-11-30: fades alone were invisible); everything else is opacity only.
- Durations: `instant 0`, `fast 100 ms`, `normal 150 ms`. Easing: ease-out (cubic-bezier 0.2, 0, 0, 1).
- Hyprland: windows slide in/out and workspaces slide sideways, 150 ms (`normal`); fades and layers 100 ms (`fast`); no borderangle, no overshoot or bounce.
- QML: popups fade in 100 ms; no loops, no continuous or idle animation, no animated progress except while a real operation runs.
- `motion.enabled = false` sets every duration to 0.

## 11. Light and dark
Both palettes are first-class: same roles, same contrast floor, same structure. The wallpaper is chosen with the palette by the future switcher.
Never hard-code a colour that only works in one mode.

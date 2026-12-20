# Design-review checklist

Use for every themed app, panel or palette change. Sources: `design-language.md`, `tokens.schema.md`.
Each item is pass / fail / not checked. "Not checked" is not a pass. Visual items need a screenshot from the user (renders can't be seen from here).

## A. Tokens (static, before any screenshot)
- [ ] No literal colour, size, font name or duration in the template or config; every value comes from a token.
- [ ] No unresolved placeholders in generated output; output passes its format checker.
- [ ] Same palette input gives byte-identical output on a second run.
- [ ] Works with both `dark` and `light` palettes (generated and checked for each).
- [ ] Any new colour pair has its contrast ratio recorded in `tokens.schema.md`.

## B. Shape and borders
- [ ] Corners square (radius 0) everywhere, including selection highlights, inputs and tooltips.
- [ ] Windows and panels: double border 2 / 3 / 2 px (inner line, `base` gap, `border` outer line).
- [ ] Bar: single 2 px line on the window-facing edge only.
- [ ] Dividers 1 px `border`; no other line widths.
- [ ] No shadows, gradients or glows.

## C. Density and layout (1366x768)
- [ ] Spacing uses only 2, 4, 8, 12, 16, 24 px.
- [ ] Rows 28 px (32 px in Wi-Fi/Bluetooth lists); icons 16 px.
- [ ] Nothing is cut off or scrolls needlessly at 768 px height; panels at most 720 px tall.
- [ ] Text does not truncate in the common case (long SSIDs, device and track names truncate with an ellipsis, not overflow).

## D. Typography
- [ ] UI text in Adwaita Sans, code and terminal in GoogleSansCode Nerd Font Mono; no third family.
- [ ] Sizes from `font-size.*` only (11 / 13 / 15, mono 13 / 16).
- [ ] Arabic text renders (switch to `ara` and type, or show an Arabic window title) with Noto Sans Arabic UI, no tofu boxes.
- [ ] Emoji and Nerd glyphs render, no tofu.
- [ ] No italics in UI chrome; no long all-caps labels.

## E. Colour and contrast
- [ ] Text pairs ≥ 4.5:1; state-carrying lines ≥ 3:1 (ratios from the schema, not eyeballed).
- [ ] Accent used only for focus, active state, selection and one primary action per view.
- [ ] Status (success, warning, error) always has an icon or word, not colour alone.
- [ ] Focused vs unfocused window is clear from the inner line colour.
- [ ] Light palette checked as carefully as dark (screenshot of both).

## F. Transparency and blur
- [ ] Only the launcher and the control-centre/Wi-Fi/Bluetooth panels are translucent (0.92); everything else is opaque.
- [ ] No opacity below `opacity.min-text-surface` (0.92) on any surface carrying text.
- [ ] Blur only from Hyprland, size 6, 1 pass, popups off; no blur, shader, MultiEffect or OpacityMask in QML.
- [ ] Text readable over the brightest and darkest wallpaper in use (screenshot over each).
- [ ] Solid fallback (`opacity.panel = 1.0`, blur off) still looks finished.
- [ ] GPU/CPU cost of blur measured before and after, or marked "unmeasured".

## G. Motion
- [ ] Only opacity fades, 100 or 150 ms, ease-out; no slide, bounce, overshoot or borderangle.
- [ ] Workspace switch instant.
- [ ] No looping or idle animation; nothing repaints while the desktop is idle.
- [ ] With `motion.enabled = false` everything still works.

## H. Icons and cursor
- [ ] Glyphs from Symbols Nerd Font at 16 px, coloured `text` / `text-muted` (accent only for active state).
- [ ] App icons Papirus-Dark / Papirus-Light matching the palette variant.
- [ ] One glyph per meaning across all apps.
- [ ] Cursor Adwaita 24 px.

## I. Cohesion and cost
- [ ] Looks like the same system as the apps already done (compare screenshots side by side).
- [ ] Idle CPU and RAM change stated (measured or estimated, labelled).
- [ ] Every finding lists file, token or setting, and the fix.

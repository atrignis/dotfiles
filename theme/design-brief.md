# Design brief: user's answers (2026-11-27)

Input for the design-language doc, token schema and review checklist. Those aren't written yet.

## Decided by the user
- **Start fresh.** Don't carry over the current palette or look.
- **Dark and light** variants.
- **Square borders** (no rounded corners).
- **Border thickness** similar to the current setup, not necessarily identical.
- **Fit the screen:** design for 1366x768, not 1080p designs.
- **Fonts:** use suitable ones (choosing is delegated; propose, with reasons).
- **Motion:** little.
- **Transparency and blur:** yes, kept limited.

## Notes for the author
- Current borders, for reference [read from config]: Hyprland `border_size = 2` plus borders-plus-plus with `add_borders = 2` (7 px and 2 px); the bar and rofi window use 2 px. "Current thickness" could mean the 2 px lines or the whole layered frame: propose concrete px values and ask.
- Blur comes from Hyprland only; blur and shader effects inside QML stay forbidden. Name every surface that gets blur or transparency, give blur settings, give a solid fallback, and state that the cost on HD 3000 is unmeasured until the user measures it. Current: blur size 8, 2 passes, popups on.
- Fonts: check with `fc-list` / `fc-match` before proposing. Cover mono, interface, icons, Arabic and emoji. A font that isn't installed needs the user's approval and an install command for them to run.
- Check contrast for text over translucent surfaces against both light and dark backgrounds.
- No theme engine is chosen. Tokens stay engine-agnostic.
- The user works from a TTY: screenshots come later.

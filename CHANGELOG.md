# Changelog

All notable changes to Shutterbar (called MacShot up to 0.3.2) are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/). Release notes on GitHub are taken from this file.

## [Unreleased]

## [0.5.1] - 2026-12-15

### Changed
- Signed with Developer ID and notarized by Apple again (0.5.0 was a pre-release without notarization), so Shutterbar opens with a normal double-click and the Homebrew cask follows this version.

### Fixed
- With the overlay rectangle tool on, **Delete** now removes the last rectangle (⇧⌘Z brings it back) instead of clearing the selection and every rectangle.

## [0.5.0] - 2026-12-15

### Added
- Overlay rectangle drawing tool: after selecting a region, press **D** (or click the rectangle button in the toolbar) to draw rectangles inside the selection (`Shift` for square, `⌘Z`/`⇧⌘Z` to undo/redo, with selectable color and line width); press **D** again or **Esc** to return to selection editing.
- **Open Folder** item in the menu bar menu to open the active screenshot save folder directly in Finder.

### Changed
- The selection border now shows animated marching ants (dashes that crawl along the edge), as in ShareX. It stays still when Reduce Motion is on.
- The screen is dimmed as soon as a capture starts (45% dim, as in ShareX); the hovered window and the selection stay bright.
- The capture toolbar stands out more: a darker background with a light edge, larger mode buttons, an accent-colored Capture button, and it rises into place when it appears.

### Fixed
- The cursor now shows what a press would do on an editable selection: a resize cursor over the handles, a hand inside the selection (move), the crosshair outside.

## [0.4.0] - 2026-11-01

### Changed
- **MacShot is now Shutterbar.** The name was already used by another open-source macOS screenshot app, and its Homebrew cask (`macshot`) made `brew upgrade` replace this app with that one. New bundle id `com.mucahitimre.shutterbar`, repository `mucahitimre/Shutterbar` (the old URL redirects), cask `mucahitimre/tap/shutterbar`.
- Preferences (shortcuts, after-capture tasks, save folder, last region) are copied once from MacShot. macOS treats Shutterbar as a new app, so the Screen Recording and Accessibility permissions have to be granted again; remove the old MacShot entries from System Settings first. The default save folder is now `~/Pictures/Shutterbar`.

## [0.3.2] - 2026-11-01

### Changed
- Release packages are signed with Developer ID and notarized by Apple: the app opens with a normal double-click, no right-click → Open needed.

## [0.3.1] - 2026-11-01

### Changed
- A selection dragged past the screen edge now shrinks instead of stopping (fully off removes it), and ⌘-drag starts a new selection even inside the current one — a large remembered region no longer blocks a new small capture.

## [0.3.0] - 2026-10-31

### Added
- Scrolling capture: select an area, scroll through it, and MacShot stitches the frames into one tall image (sticky headers/footers kept once, fixed sidebars left out).
- Automatic scrolling for scrolling capture in the GitHub build (Accessibility permission): stops at the end, on any user input or Esc, with time and frame limits.
- Capture toolbar modeled on macOS's screenshot toolbar: close, entire screen / window / selection modes, Options menu, Capture.
- Window mode (hover + click) and screen mode, with the system camera cursor and an accent-colored highlight.
- Self-timer (5 / 10 seconds).
- Floating thumbnail after each capture: click to annotate, drag to share, swipe to dismiss.
- Optional system screenshot sound.

### Changed
- The GitHub build is no longer sandboxed (needed for automatic scrolling); an `AppStore` configuration keeps the sandbox. Preferences are migrated once.
- Overlay styled like the system UI: no dimming until a selection exists, thin shadowed border, round handles, pill-shaped labels, HUD messages.
- Native tabbed Settings window, onboarding redesign, status menu with symbols and an About panel.
- Annotation editor uses a native unified toolbar with color / width menus and Share.

## [0.2.0] - 2026-10-31

### Added
- Window detection: the window under the cursor is highlighted in the overlay; clicking selects it. Window captures do not replace the remembered last region.
- Annotation editor (optional after-capture task): arrow, rectangle, text, pixelate and number badge tools, color and line width, undo/redo; Done runs the other tasks, ⌘C copies only.
- Magnifier size can be changed with the mouse wheel and is remembered.
- 1…9, 0 in the overlay capture the screen with that number.
- Notifications show a thumbnail of the capture.
- Option to also put the saved file's URL on the clipboard.
- App icon, English user interface, signed and notarized release packages (DMG and ZIP).

### Changed
- The user interface, documentation and code comments are now in English.

## [0.1.0] - 2026-10-31

### Added
- Region capture with a frozen screen (ScreenCaptureKit), one overlay per display, pixel-accurate cropping.
- Selection editing until Enter (quick capture off by default), ⌘C to copy to the clipboard only, Shift for square, ⌥ to move while drawing, arrow keys, Space for all screens, ~ for the current screen.
- After-capture tasks: save to file, copy to clipboard, show in Finder, notification; failures isolated and summarized.
- Last region: remembered across relaunches, previewed in the overlay, captured directly with ⌥⇧5, with a fallback when the display layout changed.
- Magnifier, launch at login, permission onboarding, hotkey registration check with fallback shortcuts.

[Unreleased]: https://github.com/mucahitimre/Shutterbar/compare/v0.5.1...HEAD
[0.5.1]: https://github.com/mucahitimre/Shutterbar/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/mucahitimre/Shutterbar/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/mucahitimre/Shutterbar/compare/v0.3.2...v0.4.0
[0.3.2]: https://github.com/mucahitimre/Shutterbar/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/mucahitimre/Shutterbar/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/mucahitimre/Shutterbar/compare/e06bd42...v0.3.0
[0.2.0]: https://github.com/mucahitimre/Shutterbar/compare/fbe4b7a...e06bd42
[0.1.0]: https://github.com/mucahitimre/Shutterbar/tree/fbe4b7a

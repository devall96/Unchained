<!-- What the next release's notes must say. When its version is picked, this becomes release-notes-<version>.md. -->

## What's new

- **Linux: closing the window, a key press or the game window's opening could be lost** while a controller was being read. Fixed.
- **If the picture stands still, the log now says what the game was waiting for.** A player on Windows reported freezes while loading; we couldn't make them happen, so they aren't fixed yet. If it happens to you, please send the log: after 5 and 30 seconds without a new picture it lists what the game was doing.
- **Linux, RecompLauncher: saves from 0.1.1 or older have to be moved by hand.** 0.1.2, 0.1.3 and 0.1.4 copied them into the launcher's data folder for the game on their first start; this release no longer does. It only concerns you if you play through RecompLauncher on Linux and last played on 0.1 or 0.1.1. Your saves are still there, in `usr/bin` inside the game's folder, but Unchained starts without them. To get them back:
  1. Close Unchained and open the game's folder.
  2. Move `hdd` (your saves) and `settings.toml` from `usr/bin` into `recompdata`, along with any of these you have there: `save backups`, `profiles`, `textures`, `luts`, `screenshots`. If `recompdata` already has an `hdd` or `settings.toml` because you started this release first, replace them.

  Do this before you uninstall the game in RecompLauncher. **If you've played 0.1.2, 0.1.3 or 0.1.4 there, change nothing:** your saves were copied already, and what is left in `usr/bin` is the older copy. Nothing changes on Windows, on macOS or for the AppImage run by itself.

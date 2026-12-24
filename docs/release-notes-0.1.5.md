**Unchained 0.1.5**: fixes for loading, menus on wide screens, windows and older saves.

> **Bring your own copy.** No game files are included. You need your own *Whiplash* for the original Xbox (USA), as a disc image or its extracted files. The game's code is built on your PC from your copy the first time you start it.

## Downloads

| File | For |
| --- | --- |
| `Unchained-0.1.5-Windows-x64-Setup.exe` | Windows 10 / 11: the installer (for your user only, no admin) |
| `Unchained-0.1.5-Windows-x64.zip` | Windows: portable, extract and run |
| `Unchained-0.1.5-Linux-x86_64.AppImage` | Linux and Steam Deck: one file, everything inside |
| `unchained-0.1.5-macos-arm64.zip` | macOS on Apple Silicon (M1 or newer, macOS 14 or newer): Unchained.app. See [macOS](https://github.com/devall96/Unchained/blob/main/docs/macos.md) |
| `SHA256SUMS.txt` | Checksums |

Unchained isn't code-signed yet, so Windows SmartScreen may warn on the first run (More info → Run anyway).

## What's new

- **Loading: two ways the game could stop for good are fixed.** If reading the disc image failed once, the game took its disc for damaged and stopped; now it keeps trying for up to 10 seconds. If a sound device stopped taking sound without saying so, a video could wait for it forever; now the game goes on. A player on Windows reported freezes while loading. We don't know yet whether one of these two was theirs.
- **If the picture stands still, the log says what the game was waiting for**, after 5 and 30 seconds without a new picture. If it happens to you, please send the log.
- **Most menus no longer come apart on wide screens.** Parts of the pause menu, the save list and the terminal pages were pulled to the screen's edges like the HUD. Those pages now stay together in the middle, as on the console. The HUD in play stays where it was. The "Instant Message" page in the first level is whole as well.
- **Linux: a windowed game opens at the size you set**, also when another screen has a different scale. On a 100% screen beside a 265% one, 1280x720 opened as a tiny window.
- **Windows: going from full screen at a lower resolution to "Windowed" gives the size you set**, also on a desktop scaled above 100%.
- **Linux: closing the window, a key press or the game window's opening could be lost** while a controller was being read. Fixed.
- **Linux, RecompLauncher: older saves that were never copied stay in use.** 0.1.2, 0.1.3 and 0.1.4 copied saves from 0.1 and 0.1.1 into the launcher's data folder for the game (`recompdata`); this release copies nothing. If your saves are only in the older place, `usr/bin` inside the game's folder, Unchained goes on using them there. If both places have saves, it uses the ones in `recompdata`. When it can't be sure that those are your newest, it tells you once and names both folders. Nothing is moved, changed or deleted. Before you uninstall the game in RecompLauncher, copy `usr/bin` somewhere safe if there are saves in it. A set of saves is more than `hdd`: `hdd2` and so on, `profiles` and `settings.toml` belong to it, and so does a save folder you chose yourself. Saves from the AppImage started by itself (in `~/.local/share/Unchained`) aren't used under RecompLauncher, as before; the game now says so. Nothing changes on Windows, on macOS or for the AppImage by itself.

## How it was tested

With the files attached here, by scripted input. The Linux AppImage was also played by hand for about 14 minutes, on an AMD PC: it was saved in that time, the log has no errors, and the player said it feels fine. The Windows and Mac versions were not played by hand.

- **Linux (AMD, Vulkan):** the AppImage set itself up from a disc image and reached the profile screen. With an existing profile it went into the first level, saved from the pause menu, and loaded that save after a restart. In RecompLauncher it was updated from 0.1, 0.1.1 and 0.1.4, uninstalled with its saves kept, installed again and the saves restored: none was lost (made-up save sets). Speed against 0.1.4, one round at one spot in the first level: no slowdown found on average.
- **macOS (MacBook Air M4):** setup, a new game, saving, and loading after a restart. A save made by 0.1.4 loads.
- **Windows:** the installer ran silently and set the game up from a disc image. The first level and most pause menu pages were seen with Vulkan and with Direct3D 12. A save made with one loaded with the other after a restart. Installing over 0.1.4 kept saves and settings, and so did uninstalling. The portable zip starts in its own folder. Not tried: the installer's own pages and starting as administrator.
- **The loading fixes:** the disc image was made unreadable on purpose. After 3 seconds the game went on (Windows with this release, Linux and macOS with builds of the same code); after 30 seconds it stopped with its own disc message (Linux and macOS). The stuck sound device was tried on Linux only.
- **The menus** were compared, with builds of the same code, with 0.1.4 on macOS, and with the code before the fix on Linux, in 16:9, 21:9 and 4:3. The tutorial, level end, game over and loading pages were not looked at.
- The Windows and Linux files were built by GitHub. The Mac file was built on a Mac of ours from the same source, because GitHub had no Mac free.

## Known issues

- **Windows may warn about Unchained or block it,** because it isn't signed.
- **Linux on X11, borderless, with screens of different scale:** the picture can be larger than the screen needs.
- **If the disc image can't be read for more than about 10 seconds, the game still stops with its disc message.** That happens when its drive is unplugged or another program (a backup, a sync program, a virus scan) keeps it locked. Close the game, make sure the image is there and free, and start again from your last save.
- **If the disk is full, a save can fail without the game saying so.** The log has a line about it.
- As before: some of the partner's spoken lines don't play yet, the lab's wall-lamp beams flicker at some distances, only the opening levels have been played through, and the frame cap stays at 60 by default. On Direct3D 12, particle effects are still built the first time they appear.

*Unchained is a fan project, not affiliated with Crystal Dynamics, Eidos, Square Enix, Embracer Group or Microsoft. Made with AI: written by Claude (Anthropic) through Claude Code, directed and played by devall96.*

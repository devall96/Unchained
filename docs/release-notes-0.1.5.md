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

- **Loading: three ways the game could stop for good are fixed.** If reading the disc image failed once, the game took its disc for damaged and stopped; now it keeps trying for up to 10 seconds. If a sound device stopped taking sound without saying so, a video could wait for it forever; now the game goes on. And a signal between two parts of the game could get lost, which could leave loading waiting for good; that is fixed. A player on Windows reported freezes while loading. We don't know yet whether one of these three was theirs.
- **If the picture stands still, the log says what the game was waiting for**, after 5 and 30 seconds without a new picture. If it happens to you, please wait at least 30 seconds before closing the game, then send the log.
- **Most menus no longer come apart on wide screens.** Parts of the pause menu, the save list and the terminal pages were pulled to the screen's edges like the HUD. Those pages now stay together in the middle, as on the console. The HUD in play stays where it was. The "Instant Message" page in the first level is whole as well.
- **Windows: the first setup could fail on PCs without Microsoft's Visual C++ runtime,** because a file was missing from the package. It's included now.
- **Linux: a windowed game opens at the size you set**, also when another screen has a different scale. On a 100% screen beside a 265% one, 1280x720 opened as a tiny window.
- **Windows: going from full screen at a lower resolution to "Windowed" gives the size you set**, also on a desktop scaled above 100%.
- **Linux: closing the window, a key press or the game window's opening could be lost** while a controller was being read. Fixed.
- **Linux, RecompLauncher: older saves that were never copied stay in use.** If your saves are only in the older place, `usr/bin` inside the game's folder, Unchained goes on using them there. If the launcher's data folder (`recompdata`) has saves too, it uses those, and tells you once when it can't be sure they are your newest. Nothing is moved, changed or deleted. **Before you uninstall the game in RecompLauncher, copy `usr/bin` somewhere safe if there are saves in it.** Saves from the AppImage started by itself (in `~/.local/share/Unchained`) aren't used under RecompLauncher, as before; the game now says so.

Thanks to the players who reported problems through RecompLauncher, and to those who sent in code.

## Known issues

- **Windows may warn about Unchained or block it,** because it isn't signed.
- **Linux on X11, borderless, with screens of different scale:** the picture can be larger than the screen needs.
- **No sound with a PS5 controller plugged in by USB:** the system may have made the controller its sound output. Choose your speakers or headphones in the system's sound menu.
- **If the disc image can't be read for more than about 10 seconds, the game still stops with its disc message.** That happens when its drive is unplugged or another program (a backup, a sync program, a virus scan) keeps it locked. Close the game, make sure the image is there and free, and start again from your last save.
- **Linux and Mac: the automatic save backups don't work yet.** On Linux it was the same in 0.1.4 and before. Your saves themselves are fine, but please copy the save folder yourself now and then, with the game closed: `hdd` in `~/.local/share/Unchained` (Linux) or `~/Library/Application Support/Unchained` (Mac), and `profiles` beside it if you use save profiles. Under RecompLauncher they are in the launcher's data folder for the game (`recompdata`), or on Linux in the older place described above. On Windows the backups work. The Configuration window still promises them on every system. This gets fixed in the next version.
- **If the disk is full, a save can fail without the game saying so.** The log has a line about it.
- As before: some of the partner's spoken lines don't play yet, the lab's wall-lamp beams flicker at some distances, only the opening levels have been played through, and the frame cap stays at 60 by default. On Direct3D 12, particle effects are still built the first time they appear.

> [!NOTE]
> **It's been tested, but if you run into any issues, please [report them](https://github.com/devall96/Unchained/issues) and I'll look into it.**
>
> **Believe it or not, I made this so I could play it!** That's the reason behind nearly all of my projects: I want to play these games myself, in a nicer way than I could before. I do play it, but between the holidays and dental work, playing it all the way through has had to wait a little. After the holidays, a few other testers and I plan to play it by hand, from start to finish.
>
> I'm still here maintaining all I can! The recomp scene changes and evolves so fast, and I'm just one person doing my best to keep up lol

*Unchained is a fan project, not affiliated with Crystal Dynamics, Eidos, Square Enix, Embracer Group or Microsoft. Made with AI: written by Claude (Anthropic) through Claude Code, directed and played by devall96.*

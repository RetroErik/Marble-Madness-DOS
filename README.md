# Marble Madness DOS - Retro Erik Patch v6

Marble Madness for DOS, updated with independent graphics and audio choices, correct CGA colours on VGA/MCGA, optional Tandy colours, composite startup, numeric keypad controls, a Pause key, a full-screen menu, and consistent game speed.

**Retro Erik using Codex** - [YouTube: Retro Erik](https://www.youtube.com/@RetroErik)

![Platform](https://img.shields.io/badge/Platform-DOS-blue)
![CPU](https://img.shields.io/badge/Patch_CPU-8086%2F8088-green)
![Language](https://img.shields.io/badge/Language-NASM_assembly-orange)
![License](https://img.shields.io/badge/License-original_game_rights-lightgrey)

## Overview

[**Download the complete DOS game ZIP**](downloads/MMADNESS-V6-FULL.ZIP?raw=1)

The complete download includes the patched programs, all six game data files, instructions, and original program backups. Extract it and run `MARBLE`. No assembler, Python, or slowdown utility is needed to play.

This is an unofficial patch for the exact DOS release preserved in this repository. Original game content retains its existing rights; see [copyright and licensing](LICENSE.md).

| Component | Details |
|-----------|---------|
| Platform | Real-mode DOS, DOSBox, or a DOS machine in 86Box |
| Patch CPU target | 8086/8088-compatible instructions |
| Graphics | CGA RGB/composite and native Tandy; corrected CGA or Tandy colours on VGA/MCGA |
| Sound | F2: PC speaker / Tandy / Off; F3: mute or restore the last active driver |
| Default startup | Automatic video detection; PC speaker on CGA/VGA/MCGA, Tandy audio on native/forced Tandy |
| Options | `/C` composite; `/T` Tandy hardware; `/P` Tandy colours on VGA/MCGA; `/U` uncapped; `/S:port` Tandy sound port |
| Game speed | Up to approximately 32 updates per second in CGA and Tandy |
| Launcher | `MARBLE.COM`, 20,096 bytes |
| Main program | `MAIN.PTL`, 43,766 bytes |
| Data | `1.PIC` through `6.PIC`, included in the complete download |
| Backups | Exact original programs in `game/ORIGINAL/` (`ORIGINAL/` in the DOS ZIP) |

## Features

- Cycle PC speaker, Tandy, and Off with F2 at the menu or during play, independently of graphics.
- Use Tandy sound with VGA/MCGA through PicoMEM or another compatible PSG device.
- Mute all music and sound effects with Off; F3 restores the last active audio choice.
- Read Esc navigation on one line: `ESC RETURN TO MENU / EXIT TO DOS`.
- Display the original CGA palette correctly on VGA/MCGA, including red in mode 5.
- Select the original Tandy colours on VGA/MCGA with `MARBLE /P` or P at the menu, independently of sound.
- Start in composite mode with `MARBLE /C`.
- Force the original Tandy video and sound paths with `MARBLE /T`.
- Use the numeric keypad alongside player 1's original letter keys.
- Boost with keypad 0 or Left Shift.
- Pause with the Pause key; Pause again or another key resumes.
- Press Esc during a race or name entry to return to the menu, then Esc again to exit to DOS.
- Calibrate a joystick only when J is pressed. Startup and C do not request calibration.
- Read the controls, composite selection, detected video path, and speed setting in the full-screen menu.
- Run with a hardware-timer speed limit on fast machines, including the second Tandy update path.
- Skip the PTL opening screen.

## Quick Start

### Download and play

1. Download [MMADNESS-V6-FULL.ZIP](downloads/MMADNESS-V6-FULL.ZIP?raw=1).
2. Extract the `MMADNESS` folder to your DOS machine or emulator's mounted drive.
3. Change to that folder and start the game:

```text
C:
CD \GAMES\MMADNESS
MARBLE
```

For a colour composite display:

```text
MARBLE /C
```

For Tandy-compatible hardware:

```text
MARBLE /T
```

On VGA or MCGA, plain `MARBLE` automatically corrects the CGA colours. For the original Tandy colour selections on those adapters:

```text
MARBLE /P
```

Press P at the VGA/MCGA menu to switch between **CGA RGB** and **Tandy colours**. The choice remains active across levels and when returning to the menu. `/P` changes the palette; VGA/MCGA starts with PC speaker sound. Press F2 to select Tandy audio or Off separately.

### Audio and PicoMEM

F2 cycles **PC Speaker -> Tandy -> Off**. It works at the menu and during a race. Off mutes both music and sound effects. F3 mutes or restores the last active driver. Audio choices survive level changes and returning to the menu; changing drivers during play restarts the current tune.

VGA/MCGA defaults to PC speaker, including when `/P` selects Tandy colours. Native Tandy hardware and `/T` default to Tandy audio. Tandy audio can also be selected with CGA or VGA graphics when a compatible sound device, such as PicoMEM, is present.

For PicoMEM configured at **C0h**, run plain `MARBLE`, then press F2 once at the VGA/MCGA menu. The screen stays in VGA/MCGA with the chosen palette. The default Tandy sound port is C0h.

To match a card configured at an alternative port:

```text
MARBLE /S:1E0
MARBLE /S:2C0
```

`/S` changes the Tandy sound port without changing graphics or the default audio choice. The supported ports are C0h, 1E0h, and 2C0h. Enable Tandy/SN76489 emulation in PicoMEM and match the game's port to that setting. Current PicoMEM documentation lists 2C0h for `PMINIT /TDY 1`; the author's C0h setup uses the game default. See [PicoMEM audio configuration](https://github.com/FreddyVRetro/ISA-PicoMEM/wiki/PicoMEM-Drivers).

Press 1 or 2 at the menu. Keyboard play requires no joystick calibration. If you use a joystick, centre it and press J before selecting the player count.

Keep these eight runtime files together:

```text
MARBLE.COM    MAIN.PTL
1.PIC         2.PIC         3.PIC
4.PIC         5.PIC         6.PIC
```

The ZIP includes these files. The original data files are not additional downloads.

If you cloned the repository instead, the complete runnable installation is in `game/`. Mount or copy that folder, then run `MARBLE` from it. The repository root contains project documentation and development folders.

### Updating an existing installation

Exit the game, then replace both `MARBLE.COM` and `MAIN.PTL` from the v6 download. Keep all six `.PIC` files beside them. The separate update ZIP in a GitHub release is also suitable.

If Windows copied files into a running DOSBox mount, use `RESCAN` or restart DOSBox. Check `MARBLE /?`: help and the menu must identify **v6**.

### Requirements and build tools

Playing requires DOS and compatible CGA, Tandy, VGA, or MCGA video hardware/emulation. Colour composite needs a CGA composite output and an NTSC-compatible display/decoder. `/T` needs Tandy-compatible graphics; `/P` selects Tandy colours on VGA/MCGA. Tandy audio needs native Tandy/PCjr sound or a compatible device/emulator at the selected port. Native CGA/Tandy adapters keep their original palette handling.

Building the patch requires NASM. Packaging requires Python 3.10 or later. Those tools run on the modern host, not on the DOS machine.

From Windows PowerShell:

```text
.\tools\BUILD.PS1
python tools/release.py
```

NASM can also rebuild the main program directly from the repository root:

```text
mkdir build
nasm -f bin -w+all -Werror -o build/MAIN.BUILT -l build/CGAOPT.LST src/CGAOPT.ASM
```

`tools/BUILD.PS1` checks the exact originals before installing either program in `game/`. Temporary build files and the NASM listing go in `build/`. `tools/release.py` checks the supported file hashes and produces the full, update, and source ZIPs in `dist/`. See [the publishing guide](docs/PUBLISH.md) for the GitHub steps.

## Usage examples

```text
MARBLE          Original RGB colours; automatic adapter detection.
MARBLE /C       Composite selected at startup.
MARBLE /c       Lowercase switches also work.
MARBLE /T       Force Tandy graphics; default to Tandy audio.
MARBLE /t       Lowercase Tandy switch.
MARBLE /P       Tandy colours on VGA/MCGA; original PC speaker sound.
MARBLE /p       Lowercase palette switch.
MARBLE /S:C0    Original Tandy sound port; the default.
MARBLE /S:1E0   Select a PSG device configured at 1E0h.
MARBLE /S:2C0   Select PicoMEM/PSG audio configured at 2C0h.
MARBLE /T /C    Tandy paths with the original composite option.
MARBLE /C /U    Composite, with the added speed limit disabled.
MARBLE /?       Help and version information.
```

`/C`, `/T`, `/P`, `/U`, and `/S:port` can be combined in any order, once each; switches and hexadecimal port letters are case-insensitive. `/P` takes effect only on detected VGA/MCGA; `/T` selects actual Tandy hardware paths. Unknown, incomplete, or duplicate switches, or help combined with another option, return DOS error level 2. Help alone returns 0.

## Controls and graphics

| Key | Action |
|-----|--------|
| 1 / 2 at the menu | One / two players |
| C at the menu | Toggle the original composite setting |
| P at the VGA/MCGA menu | Switch between CGA RGB and Tandy colours |
| J at the menu | Calibrate the joystick |
| Pause | Pause; Pause or another key resumes |
| Esc during play or name entry | Return to the menu |
| Esc at the menu | Exit to DOS |
| Left Shift / keypad 0 | Player 1 boost |
| F2 | Cycle PC speaker, Tandy, and Off; independent of graphics |
| F3 | Mute or restore the last active audio driver |

Both player 1 layouts remain active. The keypad works with Num Lock on or off. The centre key, keypad 5, has the same action as S.

```text
Player 1 letters    Numeric keypad    Player 2
Q W E              7 8 9             I O P
A S D              4 5 6             K L ;
Z X C              1 2 3             , . /
```

Player 2's controls and original Shift behaviour are retained. The unchanged [MMADNESS.DOC](game/MMADNESS.DOC) contains the original game guide; v4 replaces its Esc pause control with the Pause key. A dedicated Pause key requires an enhanced keyboard or equivalent emulator mapping.

### Composite and RGB are different connections

The game changes the video signal. It does not switch your monitor cable or an emulator's display type.

| Menu / first-level setting | RGB display | Composite display |
|----------------------------|-------------|-------------------|
| C OFF: mode 5 | Cyan, red, light grey, and black | Monochrome |
| C ON: mode 4 | Cyan, magenta, light grey, and black | NTSC-decoded colour |

The menu uses brighter variants of the RGB colours. Later levels use the game's original palette changes. Mode 5 disables colour burst, so a monochrome composite picture with C OFF is expected. Restarting the game resets its selection; it does not change the monitor connection.

### VGA and MCGA

VGA/MCGA normally treat BIOS mode 5 like mode 4, which can make a CGA game's red pixels appear magenta. V5 detects the adapter through its BIOS display-combination code and programs the colour DAC after each video setup and menu palette change. Plain `MARBLE` therefore reproduces the original CGA RGB colours on these adapters.

P at the menu or `/P` at startup applies the game's original Tandy palette tables instead. This retains the original four-colour artwork, including blue obstacles and a red marble on level 1. Each level's palette and the brighter menu are handled separately. The setting does not enable Tandy sound or require Tandy video hardware.

The C option still selects the original game's composite palette/mode tables. VGA/MCGA display those as RGB colours; physical composite output uses a CGA adapter and composite display.

### Real CGA hardware

Connect the CGA card's colour composite RCA output to an NTSC-compatible display and run `MARBLE /C`. For an RGBI monitor, use its RGBI connection and plain `MARBLE`.

### DOSBox

For RGB CGA, select `machine=cga`. The default `machine=svga_s3` also works with corrected colours in v5, and `machine=vgaonly` is supported. For Tandy, select `machine=tandy`; automatic detection normally works, and `/T` can force the game path.

For this game's 320x200 composite output, use [DOSBox Staging](https://www.dosbox-staging.org/) and the supplied `game/COMPOS.CNF` (`COMPOS.CNF` in the DOS ZIP):

```text
[dosbox]
machine=cga

[composite]
composite=on
```

The optional Windows helper starts it with that profile. Run this from `game/` or the extracted `MMADNESS` folder:

```text
RUNCOMP "C:\path\to\dosbox-staging\dosbox.exe"
```

Classic DOSBox 0.74-3 has an older composite renderer for 640-based graphics, which games such as Bruce Lee can use. Its 320x200 mode-4 path used by Marble Madness remains four-colour RGBI. Selecting C in the game cannot add that missing decoder.

### 86Box

Select **IBM CGA**, open **Configure**, and choose **Display type: Composite**. In DOS, run `MARBLE /C`. Choose **Display type: RGB** for an RGBI monitor instead.

V4 was checked directly in 86Box 6.0 build 9001 with both display types, including C off/on, keypad movement, Pause/resume, and Esc back to the menu and DOS. The complete game ZIP contains DOS game files; it does not contain a DOS operating system or an emulator boot image.

## Technical notes

The composite option uses the original flag at `06FFh`, mode selection, and per-level palette tables. It adds no artwork and does not establish that each screen uses all 16 possible artifact colours. The separate Tandy flags are set after original hardware detection when `/T` is supplied.

The countdown advances once per 32 simulation updates. The limiter uses approximately 37,287 PIT input clocks per update, accounting for the original `FF00h` menu period and `5000h` music period. Both input/update calls are paced, including the second XT/Tandy call. This corrects Tandy running approximately twice as fast in v3. A slow CPU can still run below the target; `/U` bypasses the wait.

The audio selector uses the original sound driver flag separately from Tandy graphics. Keyboard interrupts queue F2/F3 requests; the game applies them outside the interrupt handler. The PSG bridge routes the original sound writes to the selected port, and the stored `.PIC` files remain unchanged. Six-level CPU tests compare PC speaker and Tandy output with the original driver, including all three supported ports and complete muting.

New patch instructions target the 8086/8088. The original game and data remain specific to this supported release. The main program's original offsets are retained; appended code stays below its `AC00h` data/interface area. The loader patch changes its opening-screen jump. Full binary notes are in [CGACOMP.TXT](docs/CGACOMP.TXT), with sizes and SHA-256 hashes in [FILES.TXT](game/FILES.TXT).

### Restore the originals

After exiting the game, run these commands from `game/` or the extracted `MMADNESS` folder:

```text
COPY ORIGINAL\MARBLE.COM MARBLE.COM
COPY ORIGINAL\MAIN.PTL MAIN.PTL
```

The complete ZIP includes these exact backups. Reinstall both patched programs to return to v6.

## Project layout

| Path | Purpose |
|------|---------|
| `game/` | Complete DOS installation: programs, six data files, DOS instructions, and optional composite helper |
| `game/ORIGINAL/` | Exact original program backups used by the build and restore commands |
| `src/` | 8086 NASM patch source |
| `tools/` | Build, DOS README rendering, and release-packaging scripts |
| `docs/` | Binary findings, publishing guide, and release notes |
| `Screenshots/` | Menu, CGA RGB, composite, and Tandy screenshots |
| `TESTS/` | CPU checks, DOS integration checks, and recorded results |
| `downloads/` | Complete game ZIP linked above |
| `build/` | Generated assembly output and listing; excluded from Git |
| `dist/` | Generated full, update, and source release assets |
| `.github/workflows/` | Validation and draft-release workflows |

## Screenshots

### V6 VGA menu

VGA starts with PC speaker audio. F2 selects audio separately from the P colour option.

![Marble Madness v6 VGA menu with PC speaker selected and the single Esc line](Screenshots/VGA%20menu%20v6.png)

### VGA with Tandy audio

Press F2 once from the VGA default to use a compatible PSG device, such as PicoMEM. The video path and palette stay the same.

![Marble Madness v6 menu with VGA CGA RGB graphics and Tandy audio selected](Screenshots/VGA%20Tandy%20audio%20v6.png)

### VGA with corrected CGA colours

The first level now keeps its red marble and cyan obstacles on VGA.

![VGA reproducing the original CGA mode-5 palette](Screenshots/VGA%20RGB%20mode.png)

### VGA with Tandy colours

Start with `MARBLE /P` or press P at the menu.

![VGA using the original Tandy palette with blue obstacles](Screenshots/VGA%20Tandy%20colours.png)

### CGA RGB - mode 5

The original first-level RGB selection uses the red/cyan/light-grey palette.

![CGA RGB mode 5 with red marble and cyan obstacles](Screenshots/CGA%20Mode%205.png)

### Mode 4 on an RGB monitor

Selecting Composite changes the RGB palette to magenta/cyan/light grey. An RGB monitor still displays RGB colours.

![Mode 4 viewed on an RGB monitor, with magenta marble and cyan obstacles](Screenshots/CGA%20Mode%204%20%28Composite%20mode%20on%20RGB%20monitor%29.png)

### CGA composite - NTSC decoding

Actual composite decoding blends the pixel patterns and produces different colours and edge artifacts.

![Marble Madness with CGA composite NTSC decoding](Screenshots/CGA%20Composite.png)

### Tandy

The original Tandy palette path uses blue obstacles and a red marble on the first level. In DOSBox, select `machine=tandy` and start with `MARBLE /T`.

![Marble Madness in Tandy mode, with blue obstacles and a red marble](Screenshots/Tandy%20mode.png)

### Earlier v4 menu

![Preserved v4 menu screenshot supplied by Retro Erik](Screenshots/Menu.png)

### Earlier v5 menu

![Preserved v5 VGA menu before the audio selector](Screenshots/VGA%20menu%20v5.png)

## Testing

| Check | Coverage |
|-------|----------|
| 16-bit CPU execution | Command lines, preserved registers, VGA/MCGA detection, all six palettes, keyboard F2/F3, sound-driver output equivalence on three ports, mute/restore, keypad, Pause, and pacing |
| DOSBox 0.74-3 VGA/SVGA | Actual DAC and attribute-register reads for all six levels and both colour/composite choices; normal launcher/game flow |
| DOSBox-X 2026.12.01 MCGA | Actual MCGA DAC reads for 24 level/option combinations; normal launcher/game flow and six-level loads |
| DOSBox 0.74-3 CGA | Real loader/game launch, menu routing, six-level loads, timing at 5,000 and 50,000 cycles, Esc and cleanup |
| DOSBox 0.74-3 Tandy | Loader/game flow, six-level loads, and timing at 50,000 cycles |
| DOSBox Staging 0.83.1 | VGA/native Tandy audio defaults; F2/F3 in menu and race; VGA Tandy audio without Tandy graphics; `/P` isolation, 32 updates/second, Pause, and Esc |
| Historical v4: 86Box 6.0 build 9001 | Actual Composite/RGB output, C toggling, keypad 6 movement, Pause/resume, and Esc to menu/DOS |

These are focused functional checks, not complete playthroughs. Physical PicoMEM audio, VGA/MCGA and CGA/NTSC output, real joystick calibration, and physical-machine timing still need hardware testing.

After building the NASM listing, run the CPU checks:

```text
uv run --with unicorn==2.1.4 python TESTS/VERIFY.PY
uv run --with unicorn==2.1.4 python TESTS/AUDIO.PY
```

The Windows integration runners require separately installed DOSBox executables:

```text
.\TESTS\RUN.PS1 -Cycles 5000
.\TESTS\RUN.PS1 -Cycles 50000
.\TESTS\RUN.PS1 -Cycles 50000 -Machine tandy
.\TESTS\RUN.PS1 -Cycles 50000 -Machine vgaonly
.\TESTS\NTSC.PS1 -DosboxPath C:\path\to\dosbox-staging\dosbox.exe
.\TESTS\NTSC.PS1 -Machine svga_s3 -TandyPalette -DosboxPath C:\path\to\dosbox-staging\dosbox.exe
.\TESTS\NTSC.PS1 -Machine svga_s3 -AudioChecks -SoundPort 1E0 -DosboxPath C:\path\to\dosbox-staging\dosbox.exe
```

The palette probe executes the real video initializer and reads the emulated adapter's palette. It compares all six levels with the original CGA/Tandy register writes:

```text
uv run --with unicorn==2.1.4 python TESTS/PALETTE.PY --dosbox C:\path\to\DOSBox.exe --machine svga_s3
uv run --with unicorn==2.1.4 python TESTS/PALETTE.PY --dosbox C:\path\to\dosbox-x.exe --machine mcga --dosbox-x
```

See the result files in `TESTS/` and [the 86Box report](TESTS/86BOX/RESULTS.TXT). Release packaging checks every supported runtime file, each ZIP's contents and CRCs, documentation links, and the complete download's checksum.

The previous [v5 full download](downloads/MMADNESS-V5-FULL.ZIP?raw=1) and [v4 full download](downloads/MMADNESS-V4-FULL.ZIP?raw=1) are preserved unchanged.

## Credits, licensing, and contributions

Original game credits: **Atari Games / Electronic Arts**, with on-screen programming credits to **W. Harvey and J. Nitchals**. Original game content, documentation, and artwork retain their respective owners' rights. This project does not grant a new licence for them or claim that the game is public domain. See [LICENSE.md](LICENSE.md).

Patch and documentation: **Retro Erik using Codex**.

For bug reports, include the patch version, CPU or emulator, video adapter/display connection, launch command, and reproduction steps. For timing issues, compare the countdown with elapsed time and include whether `/U` was used. Keep preserved originals unchanged.

[YouTube: Retro Erik](https://www.youtube.com/@RetroErik)

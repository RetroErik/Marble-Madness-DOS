# Marble Madness DOS - Retro Erik Patch v4

Marble Madness for DOS, updated with composite startup, Tandy selection, numeric keypad controls, a Pause key, a full-screen menu, and consistent game speed.

**Retro Erik using Codex** - [YouTube: Retro Erik](https://www.youtube.com/@RetroErik)

![Platform](https://img.shields.io/badge/Platform-DOS-blue)
![CPU](https://img.shields.io/badge/Patch_CPU-8086%2F8088-green)
![Language](https://img.shields.io/badge/Language-NASM_assembly-orange)
![License](https://img.shields.io/badge/License-original_game_rights-lightgrey)

## Overview

[**Download the complete DOS game ZIP**](downloads/MMADNESS-V4-FULL.ZIP?raw=1)

The complete download includes the patched programs, all six game data files, instructions, and original program backups. Extract it and run `MARBLE`. No assembler, Python, or slowdown utility is needed to play.

This is an unofficial patch for the exact DOS release preserved in this repository. Original game content retains its existing rights; see [copyright and licensing](LICENSE.md).

| Component | Details |
|-----------|---------|
| Platform | Real-mode DOS, DOSBox, or a DOS machine in 86Box |
| Patch CPU target | 8086/8088-compatible instructions |
| Graphics | Original CGA RGB, CGA composite, and Tandy palette paths |
| Sound | Original PC speaker / Tandy sound paths; F3 toggles sound |
| Default startup | Original RGB setting, automatic Tandy detection |
| Options | `/C` composite; `/T` force Tandy; `/U` uncapped speed |
| Game speed | Up to approximately 32 updates per second in CGA and Tandy |
| Launcher | `MARBLE.COM`, 20,096 bytes |
| Main program | `MAIN.PTL`, 43,635 bytes |
| Data | `1.PIC` through `6.PIC`, included in the complete download |
| Backups | Exact original programs in `game/ORIGINAL/` (`ORIGINAL/` in the DOS ZIP) |

## Features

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

1. Download [MMADNESS-V4-FULL.ZIP](downloads/MMADNESS-V4-FULL.ZIP?raw=1).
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

Exit the game, then replace both `MARBLE.COM` and `MAIN.PTL` from the v4 download. Keep all six `.PIC` files beside them. The separate update ZIP in a GitHub release is also suitable.

If Windows copied files into a running DOSBox mount, use `RESCAN` or restart DOSBox. Check `MARBLE /?`: help and the menu must identify **v4**.

### Requirements and build tools

Playing requires DOS and compatible CGA or Tandy video hardware/emulation. Colour composite needs a CGA composite output and an NTSC-compatible display/decoder. `/T` needs Tandy-compatible hardware or emulation.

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
MARBLE          Original RGB setting; automatic Tandy detection.
MARBLE /C       Composite selected at startup.
MARBLE /c       Lowercase switches also work.
MARBLE /T       Force Tandy video and sound paths.
MARBLE /t       Lowercase Tandy switch.
MARBLE /T /C    Tandy paths with the original composite option.
MARBLE /C /U    Composite, with the added speed limit disabled.
MARBLE /?       Help and version information.
```

`/C`, `/T`, and `/U` can be combined in any order, once each. Unknown or duplicate switches, or help combined with another option, return DOS error level 2. Help alone returns 0.

## Controls and graphics

| Key | Action |
|-----|--------|
| 1 / 2 at the menu | One / two players |
| C at the menu | Toggle the original composite setting |
| J at the menu | Calibrate the joystick |
| Pause | Pause; Pause or another key resumes |
| Esc during play or name entry | Return to the menu |
| Esc at the menu | Exit to DOS |
| Left Shift / keypad 0 | Player 1 boost |
| F3 | Toggle sound |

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

### Real CGA hardware

Connect the CGA card's colour composite RCA output to an NTSC-compatible display and run `MARBLE /C`. For an RGBI monitor, use its RGBI connection and plain `MARBLE`.

### DOSBox

For RGB CGA, select `machine=cga`. For Tandy, select `machine=tandy`; automatic detection normally works, and `/T` can force the game path.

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

New patch instructions target the 8086/8088. The original game and data remain specific to this supported release. The main program's original offsets are retained; appended code stays below its `AC00h` data/interface area. The loader patch changes its opening-screen jump. Full binary notes are in [CGACOMP.TXT](docs/CGACOMP.TXT), with sizes and SHA-256 hashes in [FILES.TXT](game/FILES.TXT).

### Restore the originals

After exiting the game, run these commands from `game/` or the extracted `MMADNESS` folder:

```text
COPY ORIGINAL\MARBLE.COM MARBLE.COM
COPY ORIGINAL\MAIN.PTL MAIN.PTL
```

The complete ZIP includes these exact backups. Reinstall both patched programs to return to v4.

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

### V4 menu

![Marble Madness v4 menu, with controls and Retro Erik using Codex credit](Screenshots/Menu.png)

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

## Testing

| Check | Coverage |
|-------|----------|
| 16-bit CPU execution | Command lines, preserved registers, six-level video tables, keypad mappings, boost, Pause scan sequence, countdown, PIT wrap and pacing |
| DOSBox 0.74-3 CGA | Real loader/game launch, menu routing, six-level loads, timing at 5,000 and 50,000 cycles, Esc and cleanup |
| DOSBox 0.74-3 Tandy | Loader/game flow, six-level loads, and timing at 50,000 cycles |
| DOSBox Staging 0.83.1 | CGA composite renderer; automatic and forced Tandy; approximately 32 updates/second; pause and exit |
| 86Box 6.0 build 9001 | Actual Composite/RGB output, C toggling, keypad 6 movement, Pause/resume, and Esc to menu/DOS |

These are focused functional checks, not complete playthroughs. Physical CGA/NTSC output, real joystick calibration, and physical-machine timing still need hardware testing.

After building the NASM listing, run the CPU checks:

```text
uv run --with unicorn==2.1.4 python TESTS/VERIFY.PY
```

The Windows integration runners require separately installed DOSBox executables:

```text
.\TESTS\RUN.PS1 -Cycles 5000
.\TESTS\RUN.PS1 -Cycles 50000
.\TESTS\RUN.PS1 -Cycles 50000 -Machine tandy
.\TESTS\NTSC.PS1 -DosboxPath C:\path\to\dosbox-staging\dosbox.exe
```

See the result files in `TESTS/` and [the 86Box report](TESTS/86BOX/RESULTS.TXT). Release packaging checks every supported runtime file, each ZIP's contents and CRCs, documentation links, and the complete download's checksum.

## Credits, licensing, and contributions

Original game credits: **Atari Games / Electronic Arts**, with on-screen programming credits to **W. Harvey and J. Nitchals**. Original game content, documentation, and artwork retain their respective owners' rights. This project does not grant a new licence for them or claim that the game is public domain. See [LICENSE.md](LICENSE.md).

Patch and documentation: **Retro Erik using Codex**.

For bug reports, include the patch version, CPU or emulator, video adapter/display connection, launch command, and reproduction steps. For timing issues, compare the countdown with elapsed time and include whether `/U` was used. Keep preserved originals unchanged.

[YouTube: Retro Erik](https://www.youtube.com/@RetroErik)

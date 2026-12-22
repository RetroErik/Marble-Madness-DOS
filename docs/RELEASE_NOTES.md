# Marble Madness DOS - Retro Erik Patch v5

A complete DOS download with the tested v5 programs and all six game data files.

**Retro Erik using Codex** - https://www.youtube.com/@RetroErik

## Downloads

- **MMADNESS-V5-FULL.ZIP**: for players. Extract the `MMADNESS` folder and run `MARBLE`. Includes all required data, instructions, and original program backups.
- **MMADNESS-V5-UPDATE.ZIP**: for an existing installation. Replace both programs and retain the six `.PIC` files.
- **MMADNESS-V5-SOURCE.ZIP**: patch source, game files, build tools, screenshots, tests, and recorded results.
- **SHA256SUMS.TXT**: checksums for the three archives.

## Changes

- VGA/MCGA are detected automatically. Default CGA colours now match the original adapter, including red in mode 5.
- `/P` or P at the VGA/MCGA menu selects the original Tandy colour tables. The choice persists across levels and menu returns and keeps PC speaker sound.
- The menu displays VGA/MCGA and the active CGA RGB/Tandy colour choice.

## Retained improvements

- `/C` or `/c` starts with Composite selected.
- `/T` or `/t` forces the original Tandy video and sound paths.
- Numeric keypad `789 / 456 / 123` mirrors player 1's original letter controls. Keypad 0 provides boost.
- Pause pauses; Pause or another key resumes.
- Esc returns to the menu; a separate Esc exits to DOS.
- Joystick calibration happens only on J.
- A full-screen menu shows the controls, video path, composite setting, speed, and patch credit.
- Both CGA and Tandy update paths are paced at approximately 32 updates/second.
- The PTL opening screen is skipped.

## Verified

CPU checks cover all six original CGA and Tandy palettes, menu brightness, VGA/MCGA detection, preserved registers, input, and pacing. DOSBox VGA/SVGA and DOSBox-X 2026.12.01 MCGA palette probes read actual emulated DAC values for 24 level/option combinations per adapter. Launcher/game integration, six-level loads, and Staging P, Pause, Esc, and timing checks passed. MAIN.PTL is 43,751 bytes; MARBLE.COM is 20,096 bytes. Earlier v4 86Box evidence is preserved separately.

Composite output needs a composite display/decoder and C enabled. C OFF uses mode 5 on the menu/first level, giving monochrome on a composite display. In DOSBox, `/T` selects the game path; `machine=tandy` selects the emulated hardware.

Original game content retains its existing rights. See LICENSE.md in the repository or LICENSE.TXT in the DOS download. This release grants no new licence for the original game.

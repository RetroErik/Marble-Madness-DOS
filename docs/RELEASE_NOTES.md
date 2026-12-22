# Marble Madness DOS - Retro Erik Patch v4

A complete DOS download with the tested v4 programs and all six game data files.

**Retro Erik using Codex** - https://www.youtube.com/@RetroErik

## Downloads

- **MMADNESS-V4-FULL.ZIP**: for players. Extract the `MMADNESS` folder and run `MARBLE`. Includes all required data, instructions, and original program backups.
- **MMADNESS-V4-UPDATE.ZIP**: for an existing installation. Replace both programs and retain the six `.PIC` files.
- **MMADNESS-V4-SOURCE.ZIP**: patch source, game files, build tools, screenshots, tests, and recorded results.
- **SHA256SUMS.TXT**: checksums for the three archives.

## Changes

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

CPU execution checks, DOSBox CGA/Tandy integration and six-level checks, DOSBox Staging timing and pause checks, and live 86Box Composite/RGB and input checks passed. MAIN.PTL is 43,635 bytes; MARBLE.COM is 20,096 bytes.

Composite output needs a composite display/decoder and C enabled. C OFF uses mode 5 on the menu/first level, giving monochrome on a composite display. In DOSBox, `/T` selects the game path; `machine=tandy` selects the emulated hardware.

Original game content retains its existing rights. See LICENSE.md in the repository or LICENSE.TXT in the DOS download. This release grants no new licence for the original game.

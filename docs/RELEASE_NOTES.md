# Marble Madness DOS - Retro Erik Patch v6

A complete DOS download with the tested v6 programs and all six game data files.

**Retro Erik using Codex** - https://www.youtube.com/@RetroErik

## Downloads

- **MMADNESS-V6-FULL.ZIP**: for players. Extract the `MMADNESS` folder and run `MARBLE`. Includes all required data, instructions, and original program backups.
- **MMADNESS-V6-UPDATE.ZIP**: for an existing installation. Replace both programs and retain the six `.PIC` files.
- **MMADNESS-V6-SOURCE.ZIP**: patch source, game files, build tools, screenshots, tests, and recorded results.
- **SHA256SUMS.TXT**: checksums for the three archives.

## Changes

- F2 cycles PC speaker, Tandy, and Off at the menu or during play. Graphics and audio can be chosen independently on every adapter.
- VGA/MCGA starts with PC speaker, including with `/P` Tandy colours. Native/forced Tandy still starts with Tandy audio.
- Off mutes all music and sound effects. F3 mutes or restores the last active audio driver. The menu shows the selected audio mode.
- Tandy audio works with CGA/VGA graphics through a compatible PSG device, including PicoMEM. The default port is C0h; `/S:C0`, `/S:1E0`, and `/S:2C0` select the configured sound port.
- For PicoMEM configured at C0h, start with `MARBLE`, then press F2 once on VGA. `/T` is not required for Tandy sound.
- Esc navigation now fits on one menu line: `ESC RETURN TO MENU / EXIT TO DOS`.

## Retained improvements

- Automatic VGA/MCGA detection corrects CGA colours, including red in mode 5.
- `/P` or P at the VGA/MCGA menu selects the original Tandy colour tables independently of audio. The choice persists across levels and menu returns.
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

CPU checks cover all six original CGA and Tandy palettes, menu brightness, VGA/MCGA detection, preserved registers, input, and pacing. New audio checks exercise real F2/F3 keyboard handling and compare 180 sound updates with the original driver for all six levels, both drivers, and all three ports. All 36 output cases and both default/control cases pass, including complete mute and restore.

DOSBox Staging checks pass for VGA, VGA with `/P`, and native Tandy: defaults, menu/race F2 cycles, F3, graphics isolation, Pause, Esc, and approximately 32 updates/second. Launcher/game integration and six-level loads pass on CGA, Tandy, VGA, and DOSBox-X MCGA. Earlier v5 adapter palette probes and v4 86Box evidence are preserved. These are focused checks, not complete playthroughs; physical PicoMEM audio still needs confirmation.

MAIN.PTL is 43,766 bytes; MARBLE.COM is 20,096 bytes. The six `.PIC` files and original backups are unchanged.

Composite output needs a composite display/decoder and C enabled. C OFF uses mode 5 on the menu/first level, giving monochrome on a composite display. In DOSBox, `/T` selects the game path; `machine=tandy` selects the emulated hardware.

Original game content retains its existing rights. See LICENSE.md in the repository or LICENSE.TXT in the DOS download. This release grants no new licence for the original game.

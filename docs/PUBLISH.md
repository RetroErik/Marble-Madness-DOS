# Releasing Marble Madness DOS v5

Repository: [RetroErik/Marble-Madness-DOS](https://github.com/RetroErik/Marble-Madness-DOS).

This guide covers rebuilding the complete game download and preparing a reviewed GitHub release.

## Review and package

From the repository root:

```text
git status --short
python tools/release.py
python tools/release.py --check
```

The full download is also in `downloads/MMADNESS-V5-FULL.ZIP`, so the README download link works directly from the repository. All README images come from `Screenshots/`. The runnable game is in `game/`, assembly source in `src/`, scripts in `tools/`, and supporting documentation in `docs/`. Generated listings stay in `build/`.

The source/archive lists intentionally exclude local emulator installations, ROMs, DOS boot images, logs, earlier releases, and the unused menu preview. `game/ORIGINAL/` contains the two exact game programs needed by the build and restore instructions. The full ZIP still extracts into a DOS-ready `MMADNESS` folder, without the repository's development folders.

Review [LICENSE.md](../LICENSE.md) before publishing. The game retains its original rights; the name "abandonware" does not itself provide a redistribution licence. No new open-source licence has been assigned to the game or patch contributions.

## Push reviewed changes

The repository already exists. Clone it with GitHub CLI if you do not have a local checkout:

```text
gh repo clone RetroErik/Marble-Madness-DOS
cd Marble-Madness-DOS
```

In an existing checkout, review and commit the prepared files, then push `main`:

```text
git diff --cached --stat
git commit -m "Prepare Marble Madness DOS v5"
git push origin main
```

Do not add the excluded local emulator directories or boot images.

Suggested repository description:

```text
Marble Madness DOS v5: corrected VGA/MCGA colours, optional Tandy colours,
composite startup, keypad controls, Pause/Esc and paced gameplay. Retro Erik using Codex.
```

## Prepare the GitHub release

After the repository's validation workflow passes, tag the reviewed commit:

```text
git tag -a v5 -m "Marble Madness DOS patch v5"
git push origin v5
```

Preserve existing release tags and assets. The v4 full download remains unchanged in downloads/.

The tag workflow rebuilds the source, runs CPU checks, verifies the packages, and creates a **draft** release with all four assets. Review it in GitHub and publish it when ready.

If you prefer to create the draft locally instead of using the tag workflow:

```text
gh release create v5 --draft --verify-tag --title "Marble Madness DOS - Retro Erik Patch v5" --notes-file docs/RELEASE_NOTES.md dist/MMADNESS-V5-FULL.ZIP dist/MMADNESS-V5-UPDATE.ZIP dist/MMADNESS-V5-SOURCE.ZIP dist/SHA256SUMS.TXT
```

Use one release-creation method. The workflow does not overwrite an existing release.

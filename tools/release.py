"""Build and verify the v6 DOS and source downloads using Python's standard library.

Retro Erik using Codex - https://www.youtube.com/@RetroErik
"""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
import posixpath
import re
import zipfile
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
VERSION = "6"
STEM = f"MMADNESS-V{VERSION}"
RUNTIME = ("MARBLE.COM", "MAIN.PTL", *(f"{n}.PIC" for n in range(1, 7)))
EXPECTED = {
    "MARBLE.COM": "2a497d11d8ada8cff3902b0713ede3d3608527a663b90b4aa99d6644c337fe72",
    "MAIN.PTL": "d8e84d5d7a4b57c9dd36276231b375f1d0304c58dce45c16399a7ec21e542036",
    "1.PIC": "a86f31d31a127b7137a142cdea137db16b88cb9eb1d5af35bd0fc05c396687f0",
    "2.PIC": "78de34370cd3d3807397c5cab2aaf8629dca4868bdca4ed3ecfa2ed2272227d8",
    "3.PIC": "8b0a4ddce6fd3a7765e2f7316ae126e04a945268d774aeb86d33db5e0c761265",
    "4.PIC": "7db4fcd9dcf3dd9e648b33125d1f281f60a7e2597af8e457e8da1900b3d39b26",
    "5.PIC": "ed96865bde3c539f1086a6f20b9a8567591dcc9b10e2c5963c351869fb278b9e",
    "6.PIC": "dc0e12b6225e4c7c7644697e4e87ffd54204d53c791b88436fda4cc47a221d4a",
    "ORIGINAL/MARBLE.COM": "6e1c0c892a0f0bd3d0b0232362d396f6c0c4572394160df7b44036e8f3695940",
    "ORIGINAL/MAIN.PTL": "47b7773e66e9862a31711c66fd3eea9e94d395393c284d8fded04d027fff2b75",
    "MMADNESS.DOC": "c5d1d77d4312f31d50bfc2efc53eeda4fc69c44cca63cb7fc99fe723c456fa4a",
}
FULL_FILES = (*RUNTIME, "README.TXT", "FILES.TXT", "LICENSE.TXT", "CREDITS.TXT",
              "MMADNESS.DOC", "COMPOS.CNF", "RUNCOMP.BAT",
              "ORIGINAL/MARBLE.COM", "ORIGINAL/MAIN.PTL")
UPDATE_FILES = tuple(name for name in FULL_FILES if not name.endswith(".PIC"))
SCREENSHOTS = ("Menu.png", "CGA Composite.png", "CGA Mode 5.png",
               "CGA Mode 4 (Composite mode on RGB monitor).png", "Tandy mode.png",
               "VGA menu v5.png", "VGA RGB mode.png", "VGA Tandy colours.png",
               "VGA menu v6.png", "VGA Tandy audio v6.png")
PRESERVED_DOWNLOADS = {
    "MMADNESS-V4-FULL.ZIP": "0c89b0c8d00d62e7d825c320a276701408931edba1896afd128532f6ee8b96bc",
    "MMADNESS-V5-FULL.ZIP": "3ebc12e84ed03899be139f19f8ef8f8824bc0b4d790ba4096f0c3c4e03f22aa3",
}
VIDEO_REPORTS = ("V5-CGA.TXT", "V5-TANDY.TXT", "V5-VGAONLY.TXT", "V5-SVGA_S3.TXT", "V5-MCGA.TXT")
AUDIO_REPORTS = ("V6-SVGA_S3-AUDIO.TXT", "V6-SVGA_S3-AUDIO-P.TXT", "V6-TANDY-AUDIO.TXT")
TEST_FILES = (
    "VERIFY.PY", "SMOKE.ASM", "RUN.PS1", "RENDER.PY", "NTSC.PS1", "PALETTE.ASM", "PALETTE.PY",
    "R5000.TXT", "R50000.TXT", "R50000-TANDY.TXT", "RESULTS.TXT",
    "NTSC.TXT", "TANDY-AUTO.TXT", "TANDY-FORCED.TXT", "MENU1.PNG", "GAME1.PNG",
    *VIDEO_REPORTS, "V5-VGA-LIVE.TXT", "V5-VGA-P-LIVE.TXT", "R50000-VGAONLY.TXT", "R50000-MCGA.TXT",
    "AUDIO.PY", "V6-AUDIO.TXT", *AUDIO_REPORTS,
)
BOX_FILES = (
    "RESULTS.TXT", "SENDKEY.PS1", "V4-COMPOSITE-ON.PNG", "V4-COMPOSITE-OFF.PNG",
    "V4-RGB-ON.PNG", "V4-RGB-OFF.PNG", "V4-PAUSED-A.PNG", "V4-PAUSED-B.PNG",
    "V4-RESUMED.PNG", "V4-RGB-KEYPAD-BEFORE.PNG", "V4-RGB-KEYPAD-AFTER.PNG",
    "V4-RGB-ESC-6SEC.PNG", "V4-EXIT-TO-DOS.PNG",
)
SOURCE_FILES = tuple(sorted(set((
    *("game/" + name for name in FULL_FILES),
    ".gitignore", ".gitattributes", "README.md", "LICENSE.md",
    "docs/RELEASE_NOTES.md", "docs/PUBLISH.md", "docs/CGACOMP.TXT", "src/CGAOPT.ASM",
    "tools/BUILD.PS1", "tools/DOCS.PS1", "tools/PACK.PS1", "tools/release.py",
    ".github/workflows/ci.yml", ".github/workflows/release.yml",
    *("Screenshots/" + name for name in SCREENSHOTS),
    *("TESTS/" + name for name in TEST_FILES),
    *("TESTS/86BOX/" + name for name in BOX_FILES),
    f"downloads/{STEM}-FULL.ZIP", "downloads/SHA256SUMS.TXT",
    *("downloads/" + name for name in PRESERVED_DOWNLOADS),
))))


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def dos_readme() -> bytes:
    """Match DOCS.PS1: CP437, CRLF, 78-column paragraphs, literal DOS commands."""
    result: list[str] = []
    code = False
    for line in (ROOT / "README.md").read_text(encoding="utf-8").splitlines():
        if line.startswith("```"):
            code = not code
            continue
        if code:
            result.append("    " + line if line else "")
            continue
        if line.startswith("![") or re.match(r"^\|[-| ]+\|$", line):
            continue
        clean = line.replace("**", "").replace("`", "")
        clean = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1 (\2)", clean)
        title = re.match(r"^(#{1,6}) (.+)$", clean)
        if title:
            label = title[2].upper()
            result.extend((label, ("=" if len(title[1]) == 1 else "-") * len(label)))
            continue
        indent = 2 if clean.startswith(("|", "- ")) else 0
        if clean.startswith("|"):
            clean = ": ".join(part.strip() for part in clean.strip("|").split("|"))
        current = ""
        for word in clean.split():
            if len(current) > indent and len(current) + 1 + len(word) > 78:
                result.append(current)
                current = " " * indent
            if current and not current.endswith(" "):
                current += " "
            current += word
        result.append(current)
    return ("\r\n".join(result) + "\r\n").encode("cp437", errors="strict")


def manifest() -> bytes:
    lines = ["Marble Madness - usability patch v6",
             "Complete download: both patched programs and all six .PIC data files.", "",
             "Bytes    SHA-256                                                           File"]
    for name in EXPECTED:
        data = (GAME / name).read_bytes()
        dos_name = name.replace("/", "\\")
        lines.append(f"{len(data):6}   {digest(data).upper()}   {dos_name}")
    lines.extend(("", "Retro Erik using Codex", "https://www.youtube.com/@RetroErik"))
    return ("\r\n".join(lines) + "\r\n").encode("cp437")


def verify_inputs() -> None:
    for name, expected in EXPECTED.items():
        require(digest((GAME / name).read_bytes()) == expected, f"Unsupported or changed game file: {name}")
    for name, expected in PRESERVED_DOWNLOADS.items():
        require(digest((ROOT / "downloads" / name).read_bytes()) == expected, f"Preserved download changed: {name}")
    for name in VIDEO_REPORTS:
        lines = (ROOT / "TESTS" / name).read_text(encoding="ascii").splitlines()
        require(lines and all(line.startswith("PASS:") for line in lines), f"Failed adapter palette evidence: {name}")
    lines = (ROOT / "TESTS/V6-AUDIO.TXT").read_text(encoding="ascii").splitlines()
    require(len(lines) == 38 and all(line.startswith("PASS:") for line in lines), "Failed CPU audio evidence")
    for name in AUDIO_REPORTS:
        lines = (ROOT / "TESTS" / name).read_text(encoding="ascii").splitlines()
        require(len(lines) == 9 and sum(line.startswith("PASS:") for line in lines) == 8
                and "F2 cycles both drivers/off in menu and race; F3 mute/restores" in lines[-2]
                and "output unmuted" in lines[-1], f"Failed live audio evidence: {name}")
    for name in ("R5000.TXT", "R50000.TXT", "R50000-TANDY.TXT"):
        lines = (ROOT / "TESTS" / name).read_text(encoding="ascii").splitlines()
        require(len(lines) == 6 and all(line.endswith(" PASS") for line in lines), f"Failed integration evidence: {name}")
    for name in ("LICENSE.TXT", "CREDITS.TXT", "README.TXT", "FILES.TXT"):
        data = (GAME / name).read_bytes()
        data.decode("cp437")
        require(b"\n" not in data.replace(b"\r\n", b""), f"DOS text must use CRLF: {name}")
    require((GAME / "README.TXT").read_bytes() == dos_readme(), "game/README.TXT is out of date")
    require((GAME / "FILES.TXT").read_bytes() == manifest(), "game/FILES.TXT is out of date")


def source_bytes(name: str) -> bytes:
    data = (ROOT / name).read_bytes()
    if Path(name).suffix.lower() in (".md", ".py", ".ps1", ".asm", ".yml") or name in (".gitignore", ".gitattributes"):
        data = data.replace(b"\r\n", b"\n")
    return data


def archive_bytes(name: str, source: bool) -> bytes:
    return source_bytes(name) if source else (GAME / name).read_bytes()


def make_zip(target: Path, files: tuple[str, ...], prefix: str, *, source: bool = False) -> None:
    target.resolve().relative_to(ROOT)
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_suffix(".ZIP.tmp")
    with zipfile.ZipFile(temporary, "w", compression=zipfile.ZIP_DEFLATED,
                         compresslevel=9, allowZip64=False) as archive:
        for name in sorted(files):
            # Fixed metadata keeps full downloads reproducible across hosts.
            entry = zipfile.ZipInfo(prefix + name, date_time=(1980, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.create_system = 3
            entry.external_attr = (0o100644 << 16) | 0x20
            archive.writestr(entry, archive_bytes(name, source), compresslevel=9)
    temporary.replace(target)


def check_zip(target: Path, files: tuple[str, ...], prefix: str, *, source: bool = False) -> None:
    with zipfile.ZipFile(target) as archive:
        require(archive.testzip() is None, f"ZIP CRC failure: {target.name}")
        require(archive.namelist() == [prefix + name for name in sorted(files)], f"Unexpected ZIP contents: {target.name}")
        for name in files:
            require(archive.read(prefix + name) == archive_bytes(name, source), f"ZIP byte mismatch: {name}")


def check_links() -> None:
    allowed = set(SOURCE_FILES)
    for document in ("README.md", "LICENSE.md", "docs/PUBLISH.md", "docs/RELEASE_NOTES.md"):
        text = (ROOT / document).read_text(encoding="utf-8")
        for link in re.findall(r"!?\[[^\]]*\]\(([^)]+)\)", text):
            url = urlsplit(link)
            if url.scheme or not url.path:
                continue
            name = posixpath.normpath(posixpath.join(posixpath.dirname(document), unquote(url.path)))
            require(name in allowed and (ROOT / name).is_file(), f"Broken or unpublished link in {document}: {name}")
    for name in SCREENSHOTS:
        require((ROOT / "Screenshots" / name).read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), f"Invalid screenshot: {name}")


def checksum_lines(names: tuple[str, ...], directory: Path) -> bytes:
    return "".join(f"{digest((directory / name).read_bytes())}  {name}\n" for name in names).encode("ascii")


def check_release() -> None:
    verify_inputs()
    require(all((ROOT / name).is_file() for name in SOURCE_FILES), "A reviewed source file is missing")
    check_links()
    check_zip(ROOT / "downloads" / f"{STEM}-FULL.ZIP", FULL_FILES, "MMADNESS/")
    check_zip(ROOT / "dist" / f"{STEM}-FULL.ZIP", FULL_FILES, "MMADNESS/")
    check_zip(ROOT / "dist" / f"{STEM}-UPDATE.ZIP", UPDATE_FILES, "")
    check_zip(ROOT / "dist" / f"{STEM}-SOURCE.ZIP", SOURCE_FILES, "Marble-Madness-DOS/", source=True)
    require((ROOT / "downloads/SHA256SUMS.TXT").read_bytes() == checksum_lines((*PRESERVED_DOWNLOADS, f"{STEM}-FULL.ZIP"), ROOT / "downloads"), "Download checksum mismatch")
    names = tuple(f"{STEM}-{kind}.ZIP" for kind in ("FULL", "UPDATE", "SOURCE"))
    require((ROOT / "dist/SHA256SUMS.TXT").read_bytes() == checksum_lines(names, ROOT / "dist"), "Release checksum mismatch")
    print(f"PASS: supported game hashes; DOS text; README links; all {len(SCREENSHOTS)} screenshots.")
    print(f"PASS: full ZIP has all eight runtime files; update/source ZIPs match their allowlists and CRCs.")
    print("PASS: no emulator media, ROMs, logs, local release folders, or menu preview in packages; v4/v5 downloads preserved.")


def build() -> None:
    (GAME / "README.TXT").write_bytes(dos_readme())
    (GAME / "FILES.TXT").write_bytes(manifest())
    for name in ("LICENSE.TXT", "CREDITS.TXT"):
        text = (GAME / name).read_text(encoding="cp437")
        (GAME / name).write_bytes(text.replace("\r\n", "\n").replace("\n", "\r\n").encode("cp437"))
    verify_inputs()
    full_name = f"{STEM}-FULL.ZIP"
    make_zip(ROOT / "downloads" / full_name, FULL_FILES, "MMADNESS/")
    (ROOT / "downloads/SHA256SUMS.TXT").write_bytes(checksum_lines((*PRESERVED_DOWNLOADS, full_name), ROOT / "downloads"))
    (ROOT / "dist").mkdir(exist_ok=True)
    (ROOT / "dist" / full_name).write_bytes((ROOT / "downloads" / full_name).read_bytes())
    make_zip(ROOT / "dist" / f"{STEM}-UPDATE.ZIP", UPDATE_FILES, "")
    make_zip(ROOT / "dist" / f"{STEM}-SOURCE.ZIP", SOURCE_FILES, "Marble-Madness-DOS/", source=True)
    names = tuple(f"{STEM}-{kind}.ZIP" for kind in ("FULL", "UPDATE", "SOURCE"))
    (ROOT / "dist/SHA256SUMS.TXT").write_bytes(checksum_lines(names, ROOT / "dist"))
    check_release()
    for name in (*names, "SHA256SUMS.TXT"):
        print(f"{name}: {(ROOT / 'dist' / name).stat().st_size:,} bytes")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify existing packages without changing files")
    args = parser.parse_args()
    if args.check:
        check_release()
    else:
        build()


if __name__ == "__main__":
    main()

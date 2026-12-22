"""Render menu CGA VRAM captured by the DOS integration observer.

Retro Erik using Codex
https://www.youtube.com/@RetroErik
"""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parent
for capture in sorted((root / 'WORK-CGA').glob('*.BIN')):
    if capture.stem[:4] not in ('MENU', 'GAME'):
        continue
    number = int(capture.stem[-1])
    data = capture.read_bytes()
    palette = [(0, 0, 0), (0, 170, 170), (170, 0, 0) if number == 0 else (170, 0, 170), (170, 170, 170)]
    if capture.stem.startswith('MENU'):
        palette = [(0, 0, 0), (85, 255, 255), (255, 85, 85) if number == 0 else (255, 85, 255), (255, 255, 255)]
    image = Image.new('RGB', (320, 200))
    pixels = image.load()
    for y in range(200):
        row = (y & 1) * 8192 + (y >> 1) * 80
        for x in range(320):
            value = (data[row + (x >> 2)] >> (6 - (x & 3) * 2)) & 3
            pixels[x, y] = palette[value]
    image.resize((960, 720), Image.Resampling.NEAREST).save(root / f'{capture.stem}.PNG')
    print(f'Wrote {capture.stem}.PNG (RGBI preview; not NTSC decoding).')

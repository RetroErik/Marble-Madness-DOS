"""Verify actual DOSBox/DOSBox-X VGA/MCGA DAC colours against original hardware writes.

Retro Erik using Codex - https://www.youtube.com/@RetroErik
Run through uv with unicorn==2.1.4 after building the patch.
"""
import argparse
import os
from pathlib import Path
import re
import runpy
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dosbox', type=Path, required=True)
    parser.add_argument('--machine', choices=('cga','tandy','vgaonly','svga_s3','mcga'), required=True)
    parser.add_argument('--dosbox-x', action='store_true')
    args = parser.parse_args()
    reference = runpy.run_path(str(ROOT/'TESTS/VERIFY.PY'))
    work = ROOT/'TESTS/V5-VIDEO'/args.machine
    work.mkdir(parents=True, exist_ok=True)
    listing = (ROOT/'build/CGAOPT.LST').read_text(encoding='utf-8')
    definitions = []
    for name in ('video_kind','tandy_colours','palette_control'):
        address = int(re.search(rf'^\s*\d+\s+([0-9A-F]{{8}})\s+\S+\s+{name} db',listing,re.M)[1],16)+0x100
        definitions.append(f'-d{name.upper()}={address}')
    subprocess.run(['nasm','-f','bin','-Werror',*definitions,'-o',str(work/'PALETTE.COM'),'TESTS/PALETTE.ASM'], cwd=ROOT,check=True)
    config = f'''[sdl]
output=surface
fullscreen=false
[dosbox]
machine={args.machine}
memsize=16
[cpu]
core=normal
cycles=10000
[mixer]
nosound=true
[joystick]
joysticktype=none
[autoexec]
mount c "{work}"
c:
palette
exit
'''
    (work/'PALETTE.CONF').write_text(config,encoding='ascii')
    result = work/'PALETTE.BIN'
    if result.exists():
        result.unlink()
    environment = dict(os.environ, SDL_VIDEODRIVER='dummy', SDL_AUDIODRIVER='dummy')
    command = [str(args.dosbox),'-noconsole']
    if args.dosbox_x:
        command += ['-defaultconf','-fastlaunch']
    command += ['-conf',str(work/'PALETTE.CONF')]
    with (work/'EMULATOR.LOG').open('wb') as log:
        process = subprocess.run(command,cwd=work,env=environment,stdout=log,stderr=subprocess.STDOUT,timeout=30,
                                 creationflags=subprocess.CREATE_NO_WINDOW if os.name=='nt' else 0)
    assert process.returncode==0, f'Emulator exited with {process.returncode}; see {work}/EMULATOR.LOG'
    data = result.read_bytes()
    assert data[:4]==b'PAL5' and len(data)==4+204*24
    kind = 2 if args.machine=='mcga' else (1 if args.machine in ('vgaonly','svga_s3') else 0)
    lines = []
    for record_number in range(24):
        record = data[4+record_number*204:4+(record_number+1)*204]
        level,composite,choice,mode,detected,video,sound,control = record[:8]
        assert (level,composite,choice)==(record_number%6+1,255 if record_number//6 & 1 else 0,16 if record_number//6 & 2 else 0)
        assert detected==kind, (args.machine,record_number,detected)
        assert mode==(4 if composite else [5,5,4,5,4,5][level-1])
        if kind:
            assert (video,sound)==(0,0), 'Palette choice enabled Tandy hardware flags'
            rgb = list(zip(record[12::3],record[13::3],record[14::3]))
            mapping = list(record[8:12]) if kind==1 else ([0,3,5,7] if control & 32 else [0,2,4,6])
            if kind==2 and control & 16:
                mapping[1:]=[value+8 for value in mapping[1:]]
            actual = [rgb[index] for index in mapping]
            expected = reference['original_colours'](level,bool(composite),bool(choice))
            assert actual==expected, (args.machine,level,composite,choice,actual,expected,mapping)
            lines.append(f'PASS: {args.machine} level={level} C={bool(composite)} Tandy-colours={bool(choice)} RGB6={actual}')
        else:
            assert (video,sound)==((255,255) if args.machine=='tandy' else (0,0))
    lines.append(f'PASS: {args.machine}; 24 level/option combinations; adapter detection and hardware flags.')
    report = ROOT/'TESTS'/('V5-'+args.machine.upper()+'.TXT')
    report.write_bytes(('\r\n'.join(lines)+'\r\n').encode('ascii'))
    print('\n'.join(lines))


if __name__=='__main__':
    main()

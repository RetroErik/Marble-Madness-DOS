"""Execute real keyboard, audio-selection and six-level sound routines.

Retro Erik using Codex - https://www.youtube.com/@RetroErik
Run: uv run --with unicorn==2.1.4 python TESTS/AUDIO.PY
"""
from pathlib import Path
import runpy
import struct

from unicorn import UC_HOOK_INSN
from unicorn.x86_const import (
    UC_X86_INS_OUT, UC_X86_REG_IP, UC_X86_REG_CS,
    UC_X86_REG_SS, UC_X86_REG_SP,
)

ROOT = Path(__file__).resolve().parents[1]
v = runpy.run_path(str(ROOT/'TESTS/VERIFY.PY'))
BASE, SEGMENT = v['BASE'], v['SEGMENT']
symbol, run_entry, run_video, scan, subroutine = (v[n] for n in ('symbol','run_entry','run_video','scan','subroutine'))


def get(cpu, name):
    return cpu.mem_read(BASE+symbol(name),1)[0]


def put(cpu, name, value):
    cpu.mem_write(BASE+symbol(name),bytes([value]))


def key(cpu, code):
    scan(cpu,code)
    subroutine(cpu,symbol('audio_poll'))
    scan(cpu,code|128)


def unpack(level):
    # Original 27D9h decoder: literal runs, repeated words and three
    # two-byte back references. Stored game data is never modified.
    source=(ROOT/'game'/f'{level}.PIC').read_bytes()
    offset=1
    result=bytearray()
    while len(result)<0x23400:
        code=source[offset]
        offset+=1
        if not code:
            break
        if code>=128:
            result.extend(source[offset:offset+2]*(code&127))
            offset+=2
        elif code in (125,126,127):
            distance={125:160,126:252,127:640}[code]
            assert len(result)>=distance
            result.extend(result[-distance:-distance+2])
        else:
            result.extend(source[offset:offset+code])
            offset+=code
    return bytes(result)


def tick(cpu):
    address=int.from_bytes(cpu.mem_read(0x70,2),'little')
    assert int.from_bytes(cpu.mem_read(0x72,2),'little')==SEGMENT
    cpu.reg_write(UC_X86_REG_SS,SEGMENT)
    cpu.reg_write(UC_X86_REG_SP,0xfff8)
    cpu.reg_write(UC_X86_REG_CS,SEGMENT)
    cpu.mem_write(BASE+0xfff8,struct.pack('<HHH',0xfe00,SEGMENT,0x202))
    cpu.emu_start(BASE+address,BASE+0xfe00,count=50000)
    assert cpu.reg_read(UC_X86_REG_IP)==0xfe00


def main():
    reports=[]
    for native in (False,True):
        cpu,_=run_entry(v['PATCHED'],b'')
        run_video(cpu,1,0,tandy=native,display_code=None if native else 8)
        assert get(cpu,'audio_mode')==int(native)
        cpu.reg_write(UC_X86_REG_SS,SEGMENT)
        put(cpu,'in_menu',1)
        cpu.mem_write(BASE+0x843,b'\x34\x12')
        initial=int(native)
        for press in range(6):
            scan(cpu,0x3c)
            assert get(cpu,'audio_request')==1,(native,press,'F2 request missing')
            subroutine(cpu,symbol('audio_poll'))
            expected=(initial+press+1)%3
            assert get(cpu,'audio_mode')==expected,(native,press,expected)
            assert cpu.mem_read(BASE+0x843,2)==b'\x34\x12','F2 changed joystick calibration'
            scan(cpu,0x3c)  # Held-key typematic must not advance again.
            assert get(cpu,'audio_request')==0
            subroutine(cpu,symbol('audio_poll'))
            assert get(cpu,'audio_mode')==expected
            scan(cpu,0xbc)
            assert cpu.mem_read(BASE+0x700,1)[0]==(255 if native else 0)
            assert cpu.mem_read(BASE+0x701,1)[0]==(255 if get(cpu,'audio_device') else 0)
            assert cpu.mem_read(BASE+0x63f,1)[0]==(255 if expected==2 else 0)
            run_video(cpu,1,0,tandy=native,display_code=None if native else 8)
            assert get(cpu,'audio_mode')==expected,'Machine reset lost audio choice'
        while get(cpu,'audio_mode')!=1:
            key(cpu,0x3c)
        key(cpu,0x3d)
        assert get(cpu,'audio_mode')==2 and get(cpu,'audio_device')==1
        key(cpu,0x3d)
        assert get(cpu,'audio_mode')==1 and cpu.mem_read(BASE+0x63f,1)[0]==0
        reports.append(f'PASS: native Tandy={native}; default driver, all F2 choices, held-key filtering, F3 restore, joystick and graphics isolation, reset persistence.')

    for level in range(1,7):
        for device in (0,1):
            original,_=run_entry(v['ORIGINAL'],b'')
            run_video(original,level,0)
            original.mem_write(BASE+0xac00,unpack(level))
            original.mem_write(BASE+0x701,bytes([255 if device else 0]))
            reference=[]
            original.hook_add(UC_HOOK_INSN,lambda m,p,s,value,u:reference.append((p,value)),None,1,0,UC_X86_INS_OUT)
            subroutine(original,0xac2e)
            reference.clear()
            for _ in range(180):
                tick(original)
            reference=[item for item in reference if item[0] in (0xc0,0x42,0x61)]
            for port in (0xc0,0x1e0,0x2c0):
                cpu,_=run_entry(v['PATCHED'],f'/S:{port:X}'.encode())
                run_video(cpu,level,0,display_code=8)
                cpu.mem_write(BASE+0xac00,unpack(level))
                put(cpu,'audio_mode',device)
                put(cpu,'audio_device',device)
                cpu.mem_write(BASE+0x701,bytes([255 if device else 0]))
                writes=[]
                cpu.hook_add(UC_HOOK_INSN,lambda m,p,s,value,u:writes.append((p,value)),None,1,0,UC_X86_INS_OUT)
                subroutine(cpu,symbol('music_setup'))
                writes.clear()
                for _ in range(180):
                    tick(cpu)
                assert not any(p in {0xc0,0x1e0,0x2c0}-{port} for p,_ in writes)
                actual=[(0xc0 if p==port else p,value) for p,value in writes if p in (port,0x42,0x61)]
                assert actual==reference,(level,device,hex(port),'Audio differs from original driver')
                assert any(p==(port if device else 0x42) for p,_ in writes),(level,'No driver output')
                put(cpu,'in_menu',0)
                key(cpu,0x3d)
                assert get(cpu,'audio_mode')==2,(level,device,'F3 did not mute')
                assert [value for p,value in writes if p==0x61][-1]&3==0
                assert [value for p,value in writes if p==port][-4:]==[0x9f,0xbf,0xdf,0xff]
                writes.clear()
                for _ in range(32):
                    tick(cpu)
                assert not any(p in (port,0x42,0x61) for p,_ in writes),(level,'Audio continued after mute')
                key(cpu,0x3d)
                assert get(cpu,'audio_mode')==device and cpu.mem_read(BASE+0x63f,1)[0]==0
                subroutine(cpu,symbol('music_setup'))
                writes.clear()
                for _ in range(180):
                    tick(cpu)
                assert any(p==(port if device else 0x42) for p,_ in writes),(level,device,'No restored output')
                reports.append(f'PASS: level {level}; {"Tandy" if device else "PC speaker"}; port {port:X}; original audio trace, mute and restore; no writes to other PSG ports.')
    report='\r\n'.join(reports)+'\r\n'
    (ROOT/'TESTS/V6-AUDIO.TXT').write_bytes(report.encode('ascii'))
    print('\n'.join(reports))


if __name__=='__main__':
    main()

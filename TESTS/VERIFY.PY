"""Execute the actual patch and original video routine in a 16-bit x86 CPU.

Retro Erik using Codex
https://www.youtube.com/@RetroErik

Run with Python 3 and Unicorn 2.1.4:
    uv run --with unicorn==2.1.4 python TESTS/VERIFY.PY
"""

from pathlib import Path
import hashlib
import re
import struct

from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_CODE, UC_HOOK_INTR, UC_HOOK_INSN
from unicorn.x86_const import (
    UC_X86_REG_AX, UC_X86_REG_BX, UC_X86_REG_CX, UC_X86_REG_DX,
    UC_X86_REG_SI, UC_X86_REG_DI, UC_X86_REG_BP, UC_X86_REG_SP,
    UC_X86_REG_CS, UC_X86_REG_DS, UC_X86_REG_ES, UC_X86_REG_SS,
    UC_X86_REG_IP, UC_X86_REG_EFLAGS, UC_X86_INS_OUT, UC_X86_INS_IN,
)

ROOT = Path(__file__).resolve().parents[1]
ORIGINAL = (ROOT / 'game' / 'ORIGINAL' / 'MAIN.PTL').read_bytes()
PATCHED = (ROOT / 'game' / 'MAIN.PTL').read_bytes()
LISTING = (ROOT / 'build' / 'CGAOPT.LST').read_text(encoding='utf-8')
UNCAPPED = int(re.search(r'^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+uncapped db', LISTING, re.M).group(1), 16) + 0x100
SEGMENT = 0x2000
BASE = SEGMENT << 4
REGISTERS = (
    UC_X86_REG_AX, UC_X86_REG_BX, UC_X86_REG_CX, UC_X86_REG_DX,
    UC_X86_REG_SI, UC_X86_REG_DI, UC_X86_REG_BP, UC_X86_REG_SP,
    UC_X86_REG_DS, UC_X86_REG_ES, UC_X86_REG_SS, UC_X86_REG_EFLAGS,
)


def symbol(name):
    data = re.search(rf'^\s*\d+\s+([0-9A-F]{{8}})\s+\S+\s+{name} (?:db|dw)', LISTING, re.M)
    if data:
        return int(data.group(1), 16) + 0x100
    following = LISTING.split(name + ':', 1)[1]
    return int(re.search(r'^\s*\d+\s+([0-9A-F]{8})\s', following, re.M).group(1), 16) + 0x100


def run_entry(image, tail):
    cpu = Uc(UC_ARCH_X86, UC_MODE_16)
    cpu.mem_map(0, 0x100000)
    cpu.mem_write(BASE + 0x100, image)
    cpu.mem_write(BASE + 0x80, bytes([len(tail)]) + tail + b'\r')
    for register in (UC_X86_REG_CS, UC_X86_REG_DS, UC_X86_REG_ES, UC_X86_REG_SS):
        cpu.reg_write(register, SEGMENT)
    cpu.reg_write(UC_X86_REG_SP, 0xfffe)
    cpu.reg_write(UC_X86_REG_EFLAGS, 0x202)
    outcome = {'started': False, 'exit': None, 'output': b''}

    def code_hook(machine, address, size, user_data):
        if address == BASE + 0x7c4:
            outcome['started'] = True
            machine.emu_stop()

    def interrupt_hook(machine, number, user_data):
        assert number == 0x21, f'Unexpected startup interrupt {number:02x}'
        ax = machine.reg_read(UC_X86_REG_AX)
        if ax >> 8 == 9:
            address = (machine.reg_read(UC_X86_REG_DS) << 4) + machine.reg_read(UC_X86_REG_DX)
            outcome['output'] += bytes(machine.mem_read(address, 1000)).split(b'$', 1)[0]
        elif ax >> 8 == 0x4c:
            outcome['exit'] = ax & 0xff
            machine.emu_stop()
        else:
            raise AssertionError(f'Unexpected DOS function {ax:04x}')

    hooks = [
        cpu.hook_add(UC_HOOK_CODE, code_hook),
        cpu.hook_add(UC_HOOK_INTR, interrupt_hook),
    ]
    cpu.emu_start(BASE + 0x100, BASE + 0xffff, count=10000)
    for handle in hooks:
        cpu.hook_del(handle)
    outcome['flag'] = cpu.mem_read(BASE + 0x6ff, 1)[0]
    outcome['uncapped'] = cpu.mem_read(BASE + UNCAPPED, 1)[0]
    outcome['options'] = int.from_bytes(cpu.mem_read(BASE + symbol('options'), 2), 'little') if image is PATCHED else 0
    outcome['registers'] = tuple(cpu.reg_read(register) for register in REGISTERS)
    assert outcome['started'] or outcome['exit'] is not None, 'Startup did not complete'
    return cpu, outcome


def run_video(cpu, level, expected_flag, *, tandy=False, display_code=None, trace=None):
    # Run the original machine reset, then the original video initializer.
    # Stop before the unrelated drawing routines at the end of video setup.
    modes = []
    palettes = []
    stage = {'video': False, 'finished': False}
    cpu.mem_write(BASE + 0x418, bytes([level]))
    cpu.mem_write(0xffffe, b'\xff')
    cpu.mem_write(0xfc000, bytes([0x21 if tandy else 0]))
    cpu.reg_write(UC_X86_REG_DS, SEGMENT)
    cpu.reg_write(UC_X86_REG_ES, SEGMENT)
    cpu.reg_write(UC_X86_REG_BX, 0)

    def code_hook(machine, address, size, user_data):
        if address == BASE + 0x7c2 and not stage['video']:
            assert machine.mem_read(BASE + 0x6ff, 1)[0] == expected_flag
            stage['video'] = True
            machine.reg_write(UC_X86_REG_IP, 0x65c)
        elif address == BASE + 0x6f8 and stage['video']:
            stage['finished'] = True
            machine.emu_stop()

    def interrupt_hook(machine, number, user_data):
        assert number == 0x10
        ax = machine.reg_read(UC_X86_REG_AX)
        if ax == 0x1a00:
            machine.reg_write(UC_X86_REG_AX, 0 if display_code is None else 0x1a)
            machine.reg_write(UC_X86_REG_BX, 0 if display_code is None else display_code)
        else:
            assert ax >> 8 == 0, hex(ax)
            modes.append(ax & 0xff)

    def out_hook(machine, port, size, value, user_data):
        if trace is not None:
            trace.append((port, value))
        if port == 0x3d9:
            palettes.append(value)

    hooks = [
        cpu.hook_add(UC_HOOK_CODE, code_hook),
        cpu.hook_add(UC_HOOK_INTR, interrupt_hook),
        cpu.hook_add(UC_HOOK_INSN, out_hook, None, 1, 0, UC_X86_INS_OUT),
    ]
    cpu.emu_start(BASE + 0x76e, BASE + 0xffff, count=10000)
    for handle in hooks:
        cpu.hook_del(handle)
    assert stage['finished'], 'Original video initialization did not complete'
    assert cpu.mem_read(BASE + 0x6ff, 1)[0] == expected_flag
    return modes, palettes


def subroutine(cpu, address, *, hook=None):
    cpu.reg_write(UC_X86_REG_CS, SEGMENT)
    cpu.reg_write(UC_X86_REG_DS, SEGMENT)
    cpu.reg_write(UC_X86_REG_ES, SEGMENT)
    cpu.reg_write(UC_X86_REG_SS, SEGMENT)
    cpu.reg_write(UC_X86_REG_SP, 0xfffc)
    cpu.mem_write(BASE + 0xfffc, b'\x00\xfe')
    def stop(machine, location, size, user):
        if location == BASE + 0xfe00:
            machine.emu_stop()
        elif hook:
            hook(machine, location)
    handle = cpu.hook_add(UC_HOOK_CODE, stop)
    cpu.emu_start(BASE + address, BASE + 0xfe00, count=10000)
    cpu.hook_del(handle)
    assert cpu.reg_read(UC_X86_REG_IP) == 0xfe00


def scan(cpu, value):
    # Execute the complete original IRQ1 handler and the new prefix decoder.
    cpu.reg_write(UC_X86_REG_SP, 0xfff8)
    cpu.mem_write(BASE + 0xfff8, struct.pack('<HHH', 0xfe00, SEGMENT, 0x202))
    incoming = cpu.hook_add(UC_HOOK_INSN, lambda m, p, s, u: value if p == 0x60 else 0,
                            None, 1, 0, UC_X86_INS_IN)
    cpu.emu_start(BASE + 0x900, BASE + 0xfe00, count=1000)
    cpu.hook_del(incoming)
    assert cpu.reg_read(UC_X86_REG_IP) == 0xfe00


def input_checks():
    original_scans = [0x10,0x11,0x12,0x1e,0x1f,0x20,0x2c,0x2d,0x2e]
    keypad_scans = [0x47,0x48,0x49,0x4b,0x4c,0x4d,0x4f,0x50,0x51]
    def motion(key, *, patched=True):
        cpu, _ = run_entry(PATCHED if patched else ORIGINAL, b'')
        cpu.mem_write(BASE + 0x87f, b'\xff' * 128)
        cpu.mem_write(BASE + 0x87f + key, b'\x00')
        cpu.mem_write(BASE + 0x400, bytes(6))
        cpu.mem_write(BASE + 0x410, b'\x00')
        cpu.mem_write(BASE + 0x412, b'\x01')
        subroutine(cpu, 0xeca)
        return bytes(cpu.mem_read(BASE + 0x400, 6))
    for letter, keypad in zip(original_scans, keypad_scans):
        expected = motion(letter, patched=False)
        assert motion(letter) == expected, hex(letter)
        assert motion(keypad) == expected, (hex(keypad), expected, motion(keypad))
    for player_two in [0x17,0x18,0x19,0x25,0x26,0x27,0x33,0x34,0x35]:
        assert motion(player_two) == motion(player_two, patched=False)
    for index, (letter, keypad) in enumerate(zip(original_scans, keypad_scans)):
        for original_state, added_state in [(0,0),(0,255),(255,0),(255,255)]:
            cpu, _ = run_entry(PATCHED, b'')
            cpu.mem_write(BASE + 0x87f, b'\xff' * 128)
            cpu.mem_write(BASE + 0x87f + letter, bytes([original_state]))
            cpu.mem_write(BASE + 0x87f + keypad, bytes([added_state]))
            before = bytes(cpu.mem_read(BASE + 0x87f, 128))
            cpu.reg_write(UC_X86_REG_BX, index)
            cpu.reg_write(UC_X86_REG_SI, letter)
            subroutine(cpu, symbol('keypad_state'))
            assert cpu.reg_read(UC_X86_REG_AX) & 0xff == original_state & added_state
            assert bytes(cpu.mem_read(BASE + 0x87f, 128)) == before
            assert cpu.reg_read(UC_X86_REG_SI) == letter
    cpu, _ = run_entry(PATCHED, b'')
    cpu.mem_write(BASE + 0x87f, b'\xff' * 128)
    for left, zero, expected in [(0xff,0xff,0xff),(0,0xff,0),(0xff,0,0),(0,0,0)]:
        cpu.mem_write(BASE + 0x8a9, bytes([left]))
        cpu.mem_write(BASE + 0x8d1, bytes([zero]))
        subroutine(cpu, symbol('keypad_turbo'))
        assert cpu.reg_read(UC_X86_REG_AX) & 0xff == expected
    for state in [0, 0xff]:
        cpu.mem_write(BASE + 0x89c, bytes([state]))  # A real Ctrl may be held.
        for value in [0xe1,0x1d,0x45,0xe1,0x9d,0xc5]:
            scan(cpu, value)
        assert cpu.mem_read(BASE + symbol('pause_request'), 1) == b'\xff'
        assert cpu.mem_read(BASE + symbol('pause_skip'), 1) == b'\x00'
        assert cpu.mem_read(BASE + 0x89c, 1) == bytes([state])
        assert cpu.mem_read(BASE + 0x8c4, 1) == b'\xff'  # Num Lock untouched.
    for value, expected in [(0x48,0),(0xc8,0xff),(0x11,0),(0x91,0xff)]:
        scan(cpu, value)
        assert cpu.mem_read(BASE + 0x87f + (value & 0x7f), 1) == bytes([expected])
    for resume in ['pause', 'key', 'escape']:
        cpu, _ = run_entry(PATCHED, b'')
        cpu.mem_write(BASE + 0x87f, b'\xff' * 128)
        cpu.mem_write(BASE + symbol('pause_request'), b'\xff')
        cpu.mem_write(BASE + 0x63f, b'\x00')
        cpu.mem_write(BASE + symbol('clock_valid'), b'\x01')
        observed = []
        def paused(machine, address):
            if address == BASE + 0xe39:
                observed.append(True)
                machine.mem_write(BASE + 0x8ff, bytes([27 if resume == 'escape' else 0xfe if resume == 'pause' else 32]))
                if resume == 'pause':
                    machine.mem_write(BASE + symbol('pause_request'), b'\xff')
            if resume == 'escape' and address == BASE + 0x640 and observed:
                machine.reg_write(UC_X86_REG_IP, 0xfe00)
        subroutine(cpu, 0xcb4, hook=paused)
        assert observed
        assert cpu.mem_read(BASE + symbol('pause_request'), 1) == b'\x00'
        assert cpu.mem_read(BASE + symbol('clock_valid'), 1) == b'\x00'
        if resume != 'escape':
            assert cpu.mem_read(BASE + 0x63f, 1) == b'\x00'
    print('PASS: keypad mirrors all nine P1 keys; P2 unchanged; keypad 0 boost; raw Pause sequence; Pause/key resume and Esc while paused')


def run_pacer(period, tick, counter, elapsed, *, valid=True, uncapped=False):
    cpu, _ = run_entry(PATCHED, b'')
    for name, value in [('pit_period', period), ('last_tick', tick), ('last_counter', counter)]:
        cpu.mem_write(BASE + symbol(name), struct.pack('<H', value))
    cpu.mem_write(BASE + symbol('clock_valid'), bytes([valid]))
    cpu.mem_write(BASE + UNCAPPED, bytes([uncapped]))
    cpu.reg_write(UC_X86_REG_DS, 0x1234)
    cpu.reg_write(UC_X86_REG_ES, 0x5678)
    before = tuple(cpu.reg_read(register) for register in REGISTERS)
    samples = []
    for clocks in elapsed:
        total = tick * period + period - counter + clocks
        samples.append(((total // period) & 0xffff, period - total % period))
    consumed = []
    finished = []

    def hook(machine, address, size, user_data):
        if address == BASE + symbol('read_clock'):
            assert len(consumed) < len(samples), 'Limiter waited past the deadline'
            sample = samples[len(consumed)]
            consumed.append(sample)
            machine.reg_write(UC_X86_REG_DX, sample[0])
            machine.reg_write(UC_X86_REG_CX, sample[1])
            sp = machine.reg_read(UC_X86_REG_SP)
            stack_base = machine.reg_read(UC_X86_REG_SS) << 4
            destination = int.from_bytes(machine.mem_read(stack_base + sp, 2), 'little')
            machine.reg_write(UC_X86_REG_SP, sp + 2)
            machine.reg_write(UC_X86_REG_IP, destination)
        elif address == BASE + 0xcb4:
            finished.append(True)
            machine.emu_stop()

    cpu.hook_add(UC_HOOK_CODE, hook)
    cpu.emu_start(BASE + symbol('frame_input'), BASE + 0xffff, count=2000)
    assert finished, 'Limiter did not return to the original input routine'
    assert tuple(cpu.reg_read(register) for register in REGISTERS) == before
    assert consumed == samples
    if samples:
        assert int.from_bytes(cpu.mem_read(BASE + symbol('last_tick'), 2), 'little') == samples[-1][0]
        assert int.from_bytes(cpu.mem_read(BASE + symbol('last_counter'), 2), 'little') == samples[-1][1]


RGBI = (
    (0,0,0), (0,0,42), (0,42,0), (0,42,42),
    (42,0,0), (42,0,42), (42,21,0), (42,42,42),
    (21,21,21), (21,21,63), (21,63,21), (21,63,63),
    (63,21,21), (63,21,63), (63,63,21), (63,63,63),
)

def original_colours(level, composite, tandy, control=None):
    # Execute the original native video routine and interpret its actual
    # CGA/Tandy port writes, independently of the new DAC conversion.
    cpu, _ = run_entry(ORIGINAL, b'')
    cpu.mem_write(BASE + 0x6ff, bytes([255 if composite else 0]))
    ports = []
    modes, palettes = run_video(cpu, level, 255 if composite else 0, tandy=tandy, trace=ports)
    selected = palettes[0] if control is None else control
    colours = [0,3,4,7] if modes[0] == 5 else ([0,3,5,7] if selected & 32 else [0,2,4,6])
    colours = [selected & 15, *(value + (8 if selected & 16 else 0) for value in colours[1:])]
    registers = list(range(16))
    index = 0
    for port, value in ports:
        if port == 0x3da:
            index = value
        elif port == 0x3de and 0x10 <= index <= 0x1f:
            registers[index & 15] = value & 15
    return [RGBI[registers[value] if tandy else value] for value in colours]


def palette_checks():
    for display in (7,8,10,11,12):
        for composite in (False, True):
            for tandy_palette in (False, True):
                tail = (b'/C ' if composite else b'') + (b'/P' if tandy_palette else b'')
                cpu, _ = run_entry(PATCHED, tail)
                for level in range(1, 7):
                    ports = []
                    modes, controls = run_video(cpu, level, 255 if composite else 0, display_code=display, trace=ports)
                    assert cpu.mem_read(BASE + symbol('video_kind'), 1)[0] == (1 if display < 10 else 2)
                    assert bytes(cpu.mem_read(BASE + 0x700, 2)) == b'\0\0', 'Palette must not enable Tandy video/sound'
                    writes = [value for port,value in ports if port == 0x3c9]
                    assert [value for port,value in ports if port == 0x3c8] == [0]
                    assert len(writes) == 192
                    dac = list(zip(writes[::3],writes[1::3],writes[2::3]))
                    # VGA's default attribute map and MCGA's fixed CGA map.
                    mapping = [0,0x13,0x15,0x17] if display < 10 else ([0,3,5,7] if controls[0] & 32 else [0,2,4,6])
                    if display >= 10 and controls[0] & 16:
                        mapping[1:] = [value + 8 for value in mapping[1:]]
                    expected = original_colours(level, composite, tandy_palette)
                    assert [dac[index] for index in mapping] == expected, (display, level, tail, expected, dac)
                    assert not any(port == 0x3de for port,_ in ports), 'VGA/MCGA must not program Tandy registers'
                    # The menu changes only colour select to high intensity.
                    ports.clear()
                    handle = cpu.hook_add(UC_HOOK_INSN, lambda m,p,s,v,u: ports.append((p,v)), None, 1, 0, UC_X86_INS_OUT)
                    cpu.reg_write(UC_X86_REG_AX, 0xab30)
                    cpu.reg_write(UC_X86_REG_EFLAGS, 0x602)  # DF must be restored.
                    cpu.reg_write(UC_X86_REG_SS, SEGMENT)
                    cpu.reg_write(UC_X86_REG_SP, 0xfffe)
                    before = tuple(cpu.reg_read(r) for r in REGISTERS)
                    subroutine(cpu, symbol('apply_palette'))
                    after = tuple(cpu.reg_read(r) for r in REGISTERS)
                    assert after == before, (display, level, tail, [(r,hex(a),hex(b)) for r,a,b in zip(REGISTERS,before,after) if a != b])
                    cpu.hook_del(handle)
                    writes = [value for port,value in ports if port == 0x3c9]
                    dac = list(zip(writes[::3],writes[1::3],writes[2::3]))
                    mapping = [0,0x13,0x15,0x17] if display < 10 else [0,11,13,15]
                    assert [dac[index] for index in mapping] == original_colours(level, composite, tandy_palette, 0x30)
    for display in (None,0,1,2,3,4,5,6,9,13,255):
        cpu, _ = run_entry(PATCHED, b'/P')
        ports = []
        run_video(cpu, 1, 0, display_code=display, trace=ports)
        assert cpu.mem_read(BASE + symbol('video_kind'), 1)[0] == 0
        assert not any(port in (0x3c8,0x3c9) for port,_ in ports)
    for native, tail in ((True,b'/P'), (False,b'/T /P')):
        cpu, _ = run_entry(PATCHED, tail)
        ports = []
        run_video(cpu, 1, 0, tandy=native, display_code=8, trace=ports)
        assert cpu.mem_read(BASE + symbol('video_kind'), 1)[0] == 0
        assert not any(port in (0x3c8,0x3c9) for port,_ in ports)
    print('PASS: VGA/MCGA detection; all six original CGA and Tandy palettes; bright menus; register/DF preservation; sound isolation')


def main():
    assert hashlib.sha256(ORIGINAL).hexdigest() == '47b7773e66e9862a31711c66fd3eea9e94d395393c284d8fded04d027fff2b75'
    ranges = [(0x38,0x3b), (0x500,0x50d), (0x525,0x535), (0x540,0x55c), (0x5a3,0x5a7), (0x6bf,0x6c2), (0x6de,0x6e1), (0x705,0x70b),
              (0x718,0x71b), (0x817,0x81b), (0x837,0x83c), (0x872,0x882), (0x8be,0x8c1), (0x907,0x963), (0x97f,0x982), (0x988,0x9af),
              (0xd1c,0xd1f), (0xd26,0xd2d), (0xd44,0xd66), (0xd70,0xd73), (0xddf,0xde3), (0x57b4,0x583f)]
    for offset, value in enumerate(ORIGINAL):
        if not any(start <= offset < end for start, end in ranges):
            assert PATCHED[offset] == value, hex(offset)
    assert PATCHED[0x38] == 0xe9
    assert len(ORIGINAL) < len(PATCHED) <= 0xab00

    _, original_result = run_entry(ORIGINAL, b'')
    valid = [b'', b' ', b'\t', b'/c', b'/C', b' /c', b' /C  ', b'\t/c\t', b'/U', b'/u', b'/C /U', b' /u /c ',
             b'/T', b'/t', b'/C /T', b'/t /U', b'/U /c /T', b'/P', b'/p', b'/P /C', b'/p /u', b'/P /T /U /C',
             b'/S:C0', b'/s:c0', b'/S:1E0', b'/s:1e0', b'/S:2C0', b'/p /s:2c0 /u /c', b'/T /S:1e0']
    for tail in valid:
        cpu, result = run_entry(PATCHED, tail)
        options = tail.upper().split()
        expected = 0xff if b'/C' in options else 0
        assert result['started'] and result['exit'] is None, (tail, result)
        assert result['flag'] == expected, (tail, result)
        assert result['uncapped'] == (0xff if b'/U' in options else 0), tail
        assert bool(result['options'] & 8) == (b'/T' in options), tail
        assert bool(result['options'] & 16) == (b'/P' in options), tail
        port_option=next((item for item in options if item.startswith(b'/S:')),None)
        assert bool(result['options'] & 32)==(port_option is not None),tail
        port=int(port_option[3:],16) if port_option else 0xc0
        assert int.from_bytes(cpu.mem_read(BASE+symbol('psg_out')+2,2),'little')==port,tail
        assert bool(cpu.mem_read(BASE + symbol('tandy_colours'), 1)[0]) == (b'/P' in options), tail
        assert result['registers'] == original_result['registers'], tail
        assert result['output'] == b'', tail
    print(f'PASS: {len(valid)} valid command tails; original entry register state preserved')

    invalid = [b'/', b'c', b'/cat', b'/Cfoo', b'/C /C', b'/C /?', b'/? /C', b'/X', b'--c', b'/U /U', b'/U /?',
               b'/T /t', b'/tandy', b'/T /?', b'/? /T', b'/P /p', b'/P /?', b'/palette', b'/c' + b'x' * 124,
               b'/S', b'/S:', b'/S:C', b'/S:0C0', b'/S:1E', b'/S:3C0', b'/S:C00', b'/S:2C00', b'/S:2C0 /S:C0', b'/S:C0 /?']
    for tail in invalid:
        _, result = run_entry(PATCHED, tail)
        assert not result['started'] and result['exit'] == 2, (tail, result)
        assert b'Usage: MARBLE [/C] [/T] [/P] [/U]' in result['output']
    print(f'PASS: {len(invalid)} invalid command tails rejected before game startup')

    for tail in [b'/?', b' /?  ', b'\t/?\t']:
        _, result = run_entry(PATCHED, tail)
        assert not result['started'] and result['exit'] == 0, (tail, result)
        assert b'Retro Erik using Codex' in result['output']
    print('PASS: help and requested credit')

    default_modes = [5, 5, 4, 5, 4, 5]
    default_palettes = [0x20, 0x20, 0x10, 0, 0x20, 0x10]
    composite_palettes = [0x20, 0x20, 0x10, 0x20, 0x20, 0]
    for index in range(6):
        for tail, expected_flag, mode, palette in [
            (b'', 0, default_modes[index], default_palettes[index]),
            (b' /c', 0xff, 4, composite_palettes[index]),
        ]:
            cpu, _ = run_entry(PATCHED, tail)
            modes, palettes = run_video(cpu, index + 1, expected_flag)
            assert modes == [mode] and palettes == [palette], (tail, index + 1, modes, palettes)
    print('PASS: original machine reset preserves the option; correct BIOS mode and CGA palette for all six levels')
    for native in [False, True]:
        for tail in [b'', b'/T', b'/T /C']:
            cpu, _ = run_entry(PATCHED, tail)
            for level in range(1, 7):
                run_video(cpu, level, 0xff if b'/C' in tail else 0, tandy=native)
                assert bool(cpu.mem_read(BASE + 0x700, 1)[0]) == (native or b'/T' in tail)
    palette_checks()
    input_checks()

    cpu, _ = run_entry(PATCHED, b'')
    for offset, value in {0x40e:1, 0x42a5:0, 0x556:0, 0x418:1, 0x42cf:0,
                          0x4351:0, 0x4311:40, 0x432f:0}.items():
        cpu.mem_write(BASE + offset, bytes([value]))
    def countdown_stop(machine, address, size, user_data):
        if address == BASE + 0x8d13:
            machine.emu_stop()
    cpu.hook_add(UC_HOOK_CODE, countdown_stop)
    for frame in range(1, 65):
        cpu.reg_write(UC_X86_REG_DX, 0)
        cpu.emu_start(BASE + 0x8c04, BASE + 0xffff, count=10000)
        assert cpu.mem_read(BASE + 0x4311, 1)[0] == 40 - frame // 32, frame
    print('PASS: original gameplay countdown decrements once per 32 updates')

    for period in (0xff00, 0x5000):
        for tick in (0, 1, 0xfffe, 0xffff):
            for counter in (1, period // 2, period):
                run_pacer(period, tick, counter, [37286, 37287])
                run_pacer(period, tick, counter, [100000])
                run_pacer(period, tick, counter, [period * 0xff50])
        run_pacer(period, 123, 1, [-9, 37287])
        run_pacer(period, 0xffff, 1, [0], valid=False)
        run_pacer(period, 0, 1, [], uncapped=True)
    print('PASS: pacing deadline at both timer rates, IRQ/counter wrap, long frames, first frame, /U, and register preservation')
    print('All checks passed. This tests CPU execution, not NTSC decoding or a full playthrough.')


if __name__ == '__main__':
    main()

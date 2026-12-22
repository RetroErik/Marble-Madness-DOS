; Marble Madness usability, video palette and speed patch, revision 5.
; Retro Erik using Codex
; https://www.youtube.com/@RetroErik
bits 16
cpu 8086
org 100h

%define P(x) (x - $$ + 100h)
%define G(x) ($$ + x - 100h)
%define COMPOSITE_FLAG 06ffh
%define MENU_PERIOD 0ff00h
%define MUSIC_PERIOD 05000h
%define FRAME_CLOCKS 37287

%macro keep_to 1
    incbin "game/ORIGINAL/MAIN.PTL", ($ - $$), %1 - ($ - $$)
%endmacro

keep_to 038h
    jmp near parse_command_line
keep_to 0500h
    call menu_timer
    times 10 nop                ; Replace the original 13-byte PIT setup.
keep_to 05a3h
    call video_palette          ; Original OUT and Tandy flag load, plus DAC colours.
    nop
keep_to 06bfh
    call machine_override       ; After original detection, before its RET.
keep_to 06deh
    times 3 nop                 ; Remove automatic startup calibration.
keep_to 0705h
    call music_setup
keep_to 0708h
    call frame_input            ; Pace each update, then original input.
keep_to 0718h
    call frame_input            ; XT/Tandy executes a second update per loop.
keep_to 0817h
    jmp near keyboard_decode    ; Raw scan byte, after keyboard acknowledge.
    nop
keep_to 0907h
    jmp near menu_loop
; The old selector is bypassed by menu_loop. Keep its player-start tail.
detect_video:
    pushf
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es
    mov byte [cs:P(video_kind)], 0
    cmp byte [cs:0700h], 0
    jne .done                   ; Native/forced Tandy keeps its original path.
    mov ax, 1a00h
    xor bx, bx
    int 10h
    cmp al, 1ah
    jne .done
    mov al, 1                   ; VGA monochrome or colour display.
    cmp bl, 7
    je .found
    cmp bl, 8
    je .found
    inc al                      ; MCGA display combination codes 0Ah..0Ch.
    cmp bl, 0ah
    jb .done
    cmp bl, 0ch
    ja .done
.found:
    mov [cs:P(video_kind)], al
.done:
    pop es
    pop ds
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    popf
    ret
keep_to 0963h
keep_to 097fh
    call music_setup
keep_to 0d1ch
    call escape_check           ; Replace the original pause-key sample.
keep_to 0d44h
    jmp near pause_resumed
keep_to 0d70h
    call keypad_turbo
keep_to 0ddfh
    call keypad_state
    nop
keep_to 057b4h
    call draw_menu
; The old inline menu text is skipped by draw_menu's final jump to 593Fh.
video_palette:
    out dx, al
    call apply_palette
    mov al, [0700h]
    ret
rgb_colours:
    db 0,0,0,     0,0,42,    0,42,0,    0,42,42
    db 42,0,0,    42,0,42,   42,21,0,   42,42,42
    db 21,21,21,  21,21,63,  21,63,21,  21,63,63
    db 63,21,21,  63,21,63,  63,63,21,  63,63,63
keep_to 0583fh
keep_to 0a100h

parse_command_line:
    pushf
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    cld
    xor bx, bx                  ; BL composite; BH uncapped.
    xor di, di                  ; C=1, U=2, help=4, T=8, P=16 (Tandy colours).
    xor cx, cx
    mov cl, [80h]
    mov si, 81h
.next:
    test cx, cx
    jz .complete
    lodsb
    dec cx
    cmp al, ' '
    je .next
    cmp al, 9
    je .next
    cmp al, '/'
    jne invalid_arguments
    test cx, cx
    jz invalid_arguments
    lodsb
    dec cx
    cmp al, '?'
    je .help
    and al, 0dfh
    cmp al, 'C'
    je .composite
    cmp al, 'T'
    je .tandy
    cmp al, 'P'
    je .palette
    cmp al, 'U'
    jne invalid_arguments
    test di, 2
    jnz invalid_arguments
    or di, 2
    mov bh, 0ffh
    jmp .delimiter
.composite:
    test di, 1
    jnz invalid_arguments
    or di, 1
    mov bl, 0ffh
    jmp .delimiter
.tandy:
    test di, 8
    jnz invalid_arguments
    or di, 8
    jmp .delimiter
.palette:
    test di, 16
    jnz invalid_arguments
    or di, 16
    jmp .delimiter
.help:
    test di, di
    jnz invalid_arguments
    mov di, 4
.delimiter:
    jcxz .complete
    lodsb
    dec cx
    cmp al, ' '
    je .next
    cmp al, 9
    je .next
    jmp invalid_arguments
.complete:
    cmp di, 4
    je display_help
    test di, 4
    jnz invalid_arguments
    mov [COMPOSITE_FLAG], bl
    mov [P(uncapped)], bh
    mov [P(options)], di
    mov ax, di
    and al, 16
    mov [P(tandy_colours)], al
    mov byte [P(clock_valid)], 0
    push es
    xor ax, ax
    mov es, ax
    mov ax, [es:24h]
    mov [P(old_keyboard)], ax
    mov ax, [es:26h]
    mov [P(old_keyboard)+2], ax
    mov ax, [es:70h]
    mov [P(old_clock)], ax
    mov ax, [es:72h]
    mov [P(old_clock)+2], ax
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    popf
    mov [cs:P(entry_sp)], sp
    jmp near G(07c4h)

machine_override:
    pushf
    test byte [P(options)], 8
    jz .detect
    mov word [0700h], 0ffffh    ; Original Tandy video and sound flags.
.detect:
    call detect_video
    popf
    mov ax, 0                   ; Original detection's final instruction.
    ret

keyboard_decode:
    cmp byte [P(pause_skip)], 0
    je .prefix
    dec byte [P(pause_skip)]
    jmp near G(0950h)
.prefix:
    cmp al, 0e1h               ; Pause: E1 1D 45 E1 9D C5, no break code.
    jne .ordinary
    mov byte [P(pause_skip)], 5
    mov byte [P(pause_request)], 0ffh
    mov byte [08ffh], 0feh      ; Also wakes the original paused input loop.
    jmp near G(0950h)
.ordinary:
    cmp al, 0e0h
    je .ignore
    test al, al
    js .release
    jmp near G(091bh)
.release:
    jmp near G(0945h)
.ignore:
    jmp near G(0950h)

keypad_state:
    mov al, [si+087fh]
    cmp bl, 9                  ; Only player one's 3x3 direction keys.
    jae .done
    push si
    mov si, [bx+P(keypad_scans)]
    and si, 0ffh
    and al, [si+087fh]          ; Either physical key may remain held.
    pop si
.done:
    ret
keypad_turbo:
    mov al, [08a9h]            ; Left Shift or numeric keypad 0.
    and al, [08d1h]
    ret
keypad_scans db 47h,48h,49h,4bh,4ch,4dh,4fh,50h,51h,0

invalid_arguments:
    mov dx, P(usage_text)
    mov ah, 09h
    int 21h
    mov ax, 4c02h
    int 21h
display_help:
    mov dx, P(usage_text)
    mov ah, 09h
    int 21h
    mov ax, 4c00h
    int 21h

menu_loop:
    mov byte [P(in_menu)], 1
    mov byte [084bh], 0ffh
    mov byte [040eh], 0
    mov byte [0410h], 0
    mov byte [0412h], 1
    call G(058a3h)              ; Draw after the original attract-mode pass.
menu_poll:
    mov byte [0406h], 0
    call frame_input
    mov al, [0406h]
    cmp al, '1'
    je .one
    cmp al, '2'
    je .two
    cmp al, 'C'
    je .composite
    cmp al, 'P'
    je .palette
    cmp al, 'J'
    jne menu_poll
    mov bx, 08a3h              ; Scan 24h: wait until J is released.
    call key_release
    call G(00aafh)
    jmp .redraw
.composite:
    mov bx, 08adh              ; Scan 2Eh: C is a toggle, not a repeat key.
    call key_release
    xor byte [COMPOSITE_FLAG], 0ffh
    call G(065ch)
    jmp .redraw
.palette:
    cmp byte [P(video_kind)], 0
    je menu_poll
    mov bx, 0898h              ; P scan 19h: one change per physical press.
    call key_release
    xor byte [P(tandy_colours)], 16
    call G(065ch)
.redraw:
    call G(058a3h)
    jmp menu_poll
.one:
    mov al, 1
    jmp .start
.two:
    mov al, 2
.start:
    mov byte [P(in_menu)], 0
    mov byte [0424h], 3
    push ax
    call G(065ch)               ; Remove the full menu before game prompts.
    pop ax
    jmp near G(00a63h)

key_release:
    test byte [bx], 80h         ; Original key table: FFh up, 00h down.
    jz key_release
    mov byte [08ffh], 0
    ret

escape_check:
    cmp byte [08ffh], 1bh
    je .pressed
    cmp byte [0880h], 0
    jns .pressed
    cmp byte [P(pause_request)], 0
    je .done
    mov byte [P(pause_request)], 0
    cmp byte [P(in_menu)], 0
    jne .done
    add sp, 2                  ; Continue inside original input's pause body.
    jmp near G(0e2dh)
.done:
    mov al, 0ffh               ; Suppress the original Esc pause handler.
    ret
.pressed:
    mov bx, 0880h
    call key_release
    cmp byte [P(in_menu)], 0
    jne quit_game
    call G(0640h)
    mov sp, [P(entry_sp)]       ; Discard nested game/name-input call frames.
    mov byte [0406h], 0
    mov byte [02697h], 0
    mov al, 1
    call G(02871h)
    call G(0745h)               ; Preserve joystick calibration at 0843h.
    jmp near G(07e7h)

pause_resumed:
    mov byte [P(pause_request)], 0
    mov byte [P(clock_valid)], 0
    jmp near G(0e1ch)          ; Esc also works while paused.

quit_game:
    call G(0640h)
    cli
    xor ax, ax
    mov es, ax
    mov ax, [P(old_keyboard)]
    mov [es:24h], ax
    mov ax, [P(old_keyboard)+2]
    mov [es:26h], ax
    mov ax, [P(old_clock)]
    mov [es:70h], ax
    mov ax, [P(old_clock)+2]
    mov [es:72h], ax
    mov al, 36h
    out 43h, al
    mov al, 0
    out 40h, al
    out 40h, al
    sti
    mov ax, 3
    int 10h
    mov ax, 4c00h
    int 21h

draw_menu:
    add sp, 2                   ; Discard the original inline-text return.
    mov byte [0424h], 25
    call G(0442h)
    mov dx, 03d9h
    mov al, 30h                 ; Bright CGA menu; video setup restores game palette.
    out dx, al
    call apply_palette
    mov byte [041ch], 1
    call G(0439h)
    db ' +------------------------------------+', 13, 13, 13, 13
    db '         THE CLASSIC MARBLE RACE', 13
    db ' +------------------------------------+', 13, 13, 0
    call G(0439h)
    db '   1  ONE PLAYER       2  TWO PLAYERS', 13, 13
    db '   C  CGA COMPOSITE OPTION: ', 0
    cmp byte [COMPOSITE_FLAG], 0
    je .rgb
    call G(0439h)
    db 'ON', 0
    jmp .controls
.rgb:
    call G(0439h)
    db 'OFF', 0
.controls:
    call G(0439h)
    db 13, '   J  CALIBRATE JOYSTICK', 13, '   VIDEO: ', 0
    cmp byte [P(video_kind)], 0
    je .original_video
    cmp byte [P(video_kind)], 1
    jne .mcga
    call G(0439h)
    db 'VGA', 0
    jmp .palette_label
.mcga:
    call G(0439h)
    db 'MCGA', 0
.palette_label:
    call G(0439h)
    db '  P: ', 0
    cmp byte [P(tandy_colours)], 0
    je .cga_colours
    call G(0439h)
    db 'TANDY COLOURS', 0
    jmp .video_done
.cga_colours:
    call G(0439h)
    db 'CGA RGB', 0
    jmp .video_done
.original_video:
    cmp byte [0700h], 0
    je .cga
    call G(0439h)
    db 'TANDY', 0
    jmp .video_done
.cga:
    call G(0439h)
    db 'CGA', 0
.video_done:
    call G(0439h)
    db 13
    db '   ESC  EXIT TO DOS', 13
    db '        FROM A RACE: RETURN TO MENU', 13
    db ' +------------------------------------+', 13
    db '   SPEED: ', 0
    cmp byte [P(uncapped)], 0
    jne .fast
    call G(0439h)
    db '32 UPDATES/SEC', 0
    jmp .details
.fast:
    call G(0439h)
    db 'ORIGINAL /U', 0
.details:
    call G(0439h)
    db 13, '   P1: QWE/ASD/ZXC OR NUMERIC KEYPAD', 13
    db '   PAUSE: PAUSE/RESUME  0/SHIFT: BOOST', 13
    db '   STARTUP: /C COMPOSITE /P PALETTE', 13
    db '         Retro Erik using Codex', 13
    db '            USABILITY PATCH v5', 13, 0
    call G(0439h)
    db ' +------------------------------------+', 13
    db '     Game: W. Harvey / J. Nitchals', 13
    db '    Atari Games / Electronic Arts', 13
    db ' +------------------------------------+', 0
    mov ax, 0b800h
    mov es, ax
    mov ax, 5555h
    xor di, di
    mov cx, 160
    call tint_rows
    mov di, 0640h               ; Row 5 separator.
    mov cx, 160
    call tint_rows
    mov di, 01180h              ; Row 14 separator.
    mov cx, 160
    call tint_rows
    mov di, 017c0h              ; Row 19 credit.
    mov cx, 160
    call tint_rows
    mov di, 01a40h              ; Row 21 separator.
    mov cx, 160
    call tint_rows
    mov di, 01e00h              ; Row 24 footer.
    mov cx, 160
    call tint_rows
    mov di, 02ddh               ; Magenta title shadow, 4 pixels right / 2 down.
    mov byte [P(title_ink)], 0aah
    call draw_title
    mov di, 028ch               ; Centred 224x16-pixel title.
    mov byte [P(title_ink)], 0ffh
    call draw_title
    push cs
    pop es
    jmp near G(0593fh)

tint_rows:
    and [es:di], ax
    and [es:di+2000h], ax
    add di, 2
    loop tint_rows
    ret

draw_title:
    push bp
    mov si, P(title_text)
.character:
    lodsb
    test al, al
    jz .done
    push si
    push di
    xor ah, ah
    mov cl, 4
    shl ax, cl
    add ax, 03248h
    mov si, ax
    mov bp, 8
.row:
    lodsw
    xchg al, ah
    mov dx, ax
    mov bx, P(double_pixels)
    mov cx, 0404h
.nibble:
    rol dx, cl
    mov al, dl
    and al, 0fh
    xlat
    and al, [P(title_ink)]
    or [es:di], al
    or [es:di+2000h], al
    inc di
    dec ch
    jnz .nibble
    add di, 76
    dec bp
    jnz .row
    pop di
    add di, 4
    pop si
    jmp .character
.done:
    pop bp
    ret

title_text db 'MARBLE MADNESS', 0
title_ink db 0ffh
double_pixels db 00h,05h,0ah,0fh,50h,55h,5ah,5fh
              db 0a0h,0a5h,0aah,0afh,0f0h,0f5h,0fah,0ffh

apply_palette:
    ; Input AL is the game's CGA colour-select value. Preserve its callers.
    pushf
    cmp byte [P(video_kind)], 0
    je .done
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    cld
    mov [P(palette_control)], al
    xor bx, bx
    mov bl, [0418h]
    dec bx
    mov bp, bx                  ; Zero-based level for all original tables.
    mov di, 3
.pixel:
    mov al, [P(palette_control)]
    mov dl, al
    and dl, 0fh
    test di, di
    jz .mapped
    mov dx, di
    shl dl, 1                   ; Palette 0: green, red, brown.
    test al, 20h
    jz .mode
    inc dl                      ; Palette 1: cyan, magenta, light grey.
.mode:
    cmp byte [COMPOSITE_FLAG], 0
    jne .intensity
    mov bx, bp
    cmp byte [bx+0703h], 5
    jne .intensity
    or dl, 1                    ; Real CGA mode 5: cyan, red, light grey.
    cmp di, 2
    jne .intensity
    and dl, 0feh
.intensity:
    and al, 10h
    shr al, 1
    or dl, al
.mapped:
    mov dh, dl
    cmp byte [P(tandy_colours)], 0
    je .store
    mov si, bp
    mov cx, 2                   ; Original Tandy register/value table pairs.
    cmp byte [COMPOSITE_FLAG], 0
    je .tandy
    mov cx, 4
.tandy:
    mov al, [si+0715h]
    and al, 0fh
    cmp al, dl
    jne .next_pair
    mov dh, [si+071bh]
    and dh, 0fh
.next_pair:
    add si, 12
    loop .tandy
.store:
    mov [di+P(pixel_colours)], dh
    dec di
    jns .pixel
    mov dx, 03c8h
    xor al, al
    out dx, al                  ; DAC entries 0..63 cover MCGA and VGA maps.
    inc dx
    xor cx, cx
.entry:
    mov bx, cx
    and bx, 6                   ; CGA pixel bits select pairs 2/3, 4/5, 6/7.
    shr bx, 1
    mov bl, [bx+P(pixel_colours)]
    xor bh, bh
    mov si, bx
    shl bx, 1
    add si, bx
    add si, P(rgb_colours)
    lodsb
    out dx, al
    lodsb
    out dx, al
    lodsb
    out dx, al
    inc cl
    cmp cl, 64
    jb .entry
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
.done:
    popf
    ret

menu_timer:
    ; Original setup is entered with interrupts disabled and leaves them so.
    cli
    mov word [cs:P(pit_period)], MENU_PERIOD
    mov byte [cs:P(clock_valid)], 0
    mov al, 34h
    out 43h, al
    mov al, 0
    out 40h, al
    mov al, 0ffh
    out 40h, al
    ret

music_setup:
    call G(0ac2eh)
    ; The sound module changes channel 0 to period 5000h. Retain its IRQ
    ; rate, use a linear mode-2 counter, and restart the pacing baseline.
    pushf
    push ax
    cli
    mov word [cs:P(pit_period)], MUSIC_PERIOD
    mov byte [cs:P(clock_valid)], 0
    mov al, 34h
    out 43h, al
    mov al, 0
    out 40h, al
    mov al, 50h
    out 40h, al
    pop ax
    popf
    ret

frame_input:
    pushf
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es
    push cs
    pop ds
    cmp byte [P(uncapped)], 0
    jne .done
    mov ax, 40h
    mov es, ax
.wait:
    call read_clock
    mov si, dx
    cmp byte [P(clock_valid)], 0
    je .ready
    mov ax, dx
    sub ax, [P(last_tick)]
    mul word [P(pit_period)]     ; Elapsed = IRQs*period + old - new counter.
    add ax, [P(last_counter)]
    adc dx, 0
    sub ax, cx
    sbb dx, 0
    cmp dx, 0ffffh              ; IRQ pending at counter wrap: resample.
    je .wait
    test dx, dx
    jnz .ready
    cmp ax, FRAME_CLOCKS
    jb .wait
.ready:
    mov [P(last_tick)], si
    mov [P(last_counter)], cx
    mov byte [P(clock_valid)], 1
.done:
    pop es
    pop ds
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    popf
    jmp near G(00cb4h)

read_clock:
    ; Both timer setup paths use mode 2, which counts once per PIT clock.
    mov dx, [es:6ch]
    mov al, 0
    out 43h, al
    in al, 40h
    mov cl, al
    in al, 40h
    mov ch, al
    cmp dx, [es:6ch]
    jne read_clock
    ret

clock_valid db 0
uncapped db 0
last_tick dw 0
last_counter dw 0
pit_period dw MENU_PERIOD
entry_sp dw 0
old_keyboard dd 0
old_clock dd 0
in_menu db 0
options dw 0
pause_skip db 0
pause_request db 0
video_kind db 0                ; 0: original path; 1: VGA; 2: MCGA.
tandy_colours db 0             ; Palette choice only; never enables Tandy sound.
palette_control db 0
pixel_colours times 4 db 0

usage_text:
    db 13, 10, 'Marble Madness - usability patch v5', 13, 10
    db 'Usage: MARBLE [/C] [/T] [/P] [/U]  or  MARBLE /?', 13, 10
    db '/C Composite /T Tandy hardware /P VGA/MCGA Tandy colours', 13, 10
    db '/U Uncapped; default 32 updates/sec.', 13, 10
    db 'C composite; P colours; J joystick. See menu for controls.', 13, 10
    db 'Esc: race -> menu -> DOS. Pause pauses.', 13, 10
    db 'Retro Erik using Codex', 13, 10
    db 'https://www.youtube.com/@RetroErik', 13, 10, '$'

%if ($ - $$ + 100h) > 0ac00h
    %error "Patch overlaps the game data/interface at AC00h."
%endif

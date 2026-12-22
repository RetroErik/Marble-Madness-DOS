; Exercise the real MARBLE.COM -> MAIN.PTL DOS EXEC path in DOSBox.
; Retro Erik using Codex
; https://www.youtube.com/@RetroErik
; Assemble: nasm -f bin -o SMOKE.COM SMOKE.ASM
;
; Run through startup to the actual menu. Exercise C twice, then J.
; A calibration breakpoint counts J's request and returns in place of the
; physical joystick probe. Startup and C must never reach that breakpoint.
; Measure 128 update intervals in the menu and in an actual race. The /c
; case measures 32 intervals per level and forces all six level loads.
; Accept default names automatically and capture both screens. The two
; PIT periods require different BIOS tick totals for the same elapsed time.
; The calibration body is unchanged.

bits 16
cpu 8086
org 100h

start:
    mov ax, cs
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, stack_top
    mov bx, (image_end - $$ + 100h + 15) / 16
    mov ah, 4ah
    int 21h
    jc fatal
    mov dx, result_name
    xor cx, cx
    mov ah, 3ch
    int 21h
    jc fatal
    mov [result_handle], ax

    mov ax, 3510h
    int 21h
    mov [old_video], bx
    mov [old_video + 2], es
    mov dx, observe_video
    mov ax, 2510h
    int 21h
    mov ax, 3503h
    int 21h
    mov [old_breakpoint], bx
    mov [old_breakpoint + 2], es
    mov dx, observe_breakpoint
    mov ax, 2503h
    int 21h
    mov ax, 351ch
    int 21h
    mov [old_clock], bx
    mov [old_clock + 2], es
    mov ax, 3509h
    int 21h
    mov [old_keyboard], bx
    mov [old_keyboard + 2], es
    mov ax, cs
    mov [tail_segment], ax
    mov [fcb1_segment], ax
    mov [fcb2_segment], ax

next_case:
    mov byte [observed_seen], 0
    mov byte [observed_flag], 0
    mov byte [observed_mode], 0
    mov byte [exec_failed], 0
    mov byte [phase], 0
    mov byte [calibrations], 0
    mov byte [flow_failed], 0
    mov byte [levels_seen], 0
    mov word [game_segment], 0
    mov word [frame_count], 0
    mov word [menu_ticks], 0
    mov word [play_ticks], 0
    mov byte [menu_pit], 0
    mov byte [play_pit], 0
    mov byte [escape_release], 0
    mov word [status_text], 'FA'
    mov word [status_text + 2], 'IL'
    mov bx, [case_number]
    shl bx, 1
    shl bx, 1
    shl bx, 1
    mov ax, [cases + bx]
    mov [tail_offset], ax

    push cs
    pop es
    mov dx, loader_name
    mov bx, exec_parameters
    mov ax, 4b00h
    int 21h
    push cs
    pop ds
    jnc check_result
    mov byte [exec_failed], 1

check_result:
    cmp byte [observed_seen], 0
    je .no_cleanup_check
    xor ax, ax
    mov es, ax
    mov ax, [es:24h]
    cmp ax, [old_keyboard]
    jne .cleanup_bad
    mov ax, [es:26h]
    cmp ax, [old_keyboard + 2]
    jne .cleanup_bad
    mov ax, [es:70h]
    cmp ax, [old_clock]
    jne .cleanup_bad
    mov ax, [es:72h]
    cmp ax, [old_clock + 2]
    jne .cleanup_bad
    mov ax, 40h
    mov es, ax
    cmp byte [es:49h], 3
    je .no_cleanup_check
.cleanup_bad:
    mov byte [flow_failed], 1
.no_cleanup_check:
    mov bx, [case_number]
    shl bx, 1
    shl bx, 1
    shl bx, 1
    cmp byte [exec_failed], 0
    jne failed_case
    cmp byte [flow_failed], 0
    jne failed_case
    cmp byte [observed_seen], 0
    je .levels_ok
    mov al, 1
    cmp word [case_number], 1
    jne .check_levels
    mov al, 3fh
.check_levels:
    cmp al, [levels_seen]
    jne failed_case
.levels_ok:
    mov al, [observed_seen]
    cmp al, [cases + bx + 2]
    jne failed_case
    mov al, [observed_flag]
    cmp al, [cases + bx + 3]
    jne failed_case
    mov al, [observed_mode]
    cmp al, [cases + bx + 4]
    jne failed_case
    mov word [status_text], 'PA'
    mov word [status_text + 2], 'SS'
    jmp write_result

failed_case:
    inc byte [failures]

write_result:
    cmp byte [observed_seen], 3
    jne .no_image
    call write_menu_image
.no_image:
    mov ax, [case_number]
    add al, '0'
    mov [case_character], al
    mov al, [observed_seen]
    add al, '0'
    mov [seen_character], al
    mov al, [observed_flag]
    mov di, flag_characters
    call hex_byte
    mov al, [observed_mode]
    mov di, mode_characters
    call hex_byte
    mov al, [exec_failed]
    add al, '0'
    mov [exec_character], al
    mov al, [menu_ticks]
    mov di, menu_tick_characters
    call hex_byte
    mov al, [play_ticks]
    mov di, play_tick_characters
    call hex_byte
    mov al, [menu_pit]
    mov di, menu_pit_characters
    call hex_byte
    mov al, [play_pit]
    mov di, play_pit_characters
    call hex_byte
    mov al, [levels_seen]
    mov di, level_characters
    call hex_byte
    mov bx, [result_handle]
    mov dx, line_text
    mov cx, line_end - line_text
    mov ah, 40h
    int 21h
    inc word [case_number]
    cmp word [case_number], 6
    jb next_case

    lds dx, [old_video]
    mov ax, 2510h
    int 21h
    push cs
    pop ds
    lds dx, [old_clock]
    mov ax, 251ch
    int 21h
    push cs
    pop ds
    lds dx, [old_breakpoint]
    mov ax, 2503h
    int 21h
    push cs
    pop ds
    mov bx, [result_handle]
    mov ah, 3eh
    int 21h
    mov ax, 4c00h
    cmp byte [failures], 0
    je finish
    inc al
finish:
    int 21h

fatal:
    mov ax, 4c02h
    int 21h

hex_byte:
    push ax
    mov cl, 4
    shr al, cl
    call hex_digit
    mov [di], al
    pop ax
    and al, 0fh
    call hex_digit
    mov [di + 1], al
    ret

hex_digit:
    add al, '0'
    cmp al, '9'
    jbe hex_done
    add al, 7
hex_done:
    ret

observe_video:
    push bp
    mov bp, sp
    cmp word [ss:bp + 2], 0689h
    jne chain_video
    push ax
    push ds
    mov ax, [ss:bp + 4]
    mov ds, ax
    cmp word [067eh], 06f6h
    jne different_caller
    mov [cs:game_segment], ax
    mov byte [MENU_POLL], 0cch
    mov byte [0aafh], 0cch
    mov byte [594ch], 0cch
    mov byte [0cb4h], 0cch
    pop ds
    pop ax
    jmp chain_video
different_caller:
    pop ds
    pop ax
chain_video:
    pop bp
    jmp far [cs:old_video]

observe_breakpoint:
    push bp
    mov bp, sp
    push ax
    mov ax, [ss:bp + 4]
    cmp ax, [cs:game_segment]
    jne .other
    cmp word [ss:bp + 2], 0ab0h
    je .calibration
    cmp word [ss:bp + 2], 594dh
    je .play
    cmp word [ss:bp + 2], 0cb5h
    je .input
    cmp word [ss:bp + 2], MENU_POLL + 1
    jne .other
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es
    mov ds, ax
    mov ax, 40h
    mov es, ax
    mov dl, [06ffh]
    mov dh, [es:49h]
    cmp byte [cs:phase], 7
    je .back_to_menu
    cmp byte [cs:phase], 4
    je .frame
    cmp byte [cs:phase], 0
    je .initial
    mov al, [cs:observed_flag]
    mov ah, [cs:observed_mode]
    cmp byte [cs:phase], 1
    jne .compare
    xor al, 0ffh
    xor ah, 1                    ; CGA mode 4 <-> 5 on level 1.
.compare:
    cmp ax, dx
    jne .mismatch
    jmp .route
.mismatch:
    mov byte [cs:flow_failed], 1
    jmp .route
.initial:
    mov [cs:menu_stack], bp
    mov [cs:observed_flag], dl
    mov [cs:observed_mode], dh
    mov al, 0e2h
    out 43h, al
    in al, 40h
    mov [cs:menu_pit], al
    and al, 3fh
    cmp al, 34h
    je .menu_timer_ok
    mov byte [cs:flow_failed], 1
.menu_timer_ok:
    push ds
    mov ax, 0b800h
    mov ds, ax
    push cs
    pop es
    xor si, si
    mov di, menu_buffer
    mov cx, 2000h
    cld
    rep movsw
    pop ds
.route:
    cmp byte [cs:phase], 3
    je .finish_menu
    cmp byte [cs:calibrations], 0
    je .no_calibration
    mov byte [cs:flow_failed], 1
.no_calibration:
    mov al, 'C'
    cmp byte [cs:phase], 2
    jne .inject
    mov al, 'J'
.inject:
    mov [08ffh], al
    inc byte [cs:phase]
.resume_menu:
    mov byte [0406h], 0
    mov word [ss:bp + 2], MENU_POLL + 5
    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    iret
.finish_menu:
    cmp byte [cs:calibrations], 1
    je .finish_ok
    mov byte [cs:flow_failed], 1
.finish_ok:
    mov byte [cs:observed_seen], 2
    mov byte [cs:phase], 4
    jmp .resume_menu
.back_to_menu:
    cmp bp, [cs:menu_stack]
    jne .bad_return
    cmp byte [040eh], 0
    jne .bad_return
    cmp byte [cs:calibrations], 1
    jne .bad_return
    cmp dl, [cs:observed_flag]
    jne .bad_return
    cmp dh, [cs:observed_mode]
    je .return_ok
.bad_return:
    mov byte [cs:flow_failed], 1
.return_ok:
    mov byte [cs:observed_seen], 3
    mov byte [cs:phase], 8
    mov byte [08ffh], 1bh
    jmp .resume_menu
.calibration:
    inc byte [cs:calibrations]
    mov word [ss:bp + 2], 07c3h ; Existing RET, returns from calibration.
    pop ax
    pop bp
    iret
.input:
    push bx
    push ds
    push es
    mov ds, ax
    xor ax, ax
    mov es, ax
    mov ax, [es:72h]
    push cs
    pop bx
    cmp ax, bx
    je .clock_hooked
    mov [cs:game_clock + 2], ax
    mov ax, [es:70h]
    mov [cs:game_clock], ax
    mov word [es:70h], automatic_enter
    mov [es:72h], bx
.clock_hooked:
    cmp byte [cs:phase], 5
    jne .input_done
    cmp byte [040eh], 0
    je .input_done
    mov byte [08ffh], 13
.input_done:
    mov [0f5ah], dl             ; Emulate the original first instruction.
    mov word [ss:bp + 2], 0cb8h
    pop es
    pop ds
    pop bx
    pop ax
    pop bp
    iret
.frame:
    mov ax, 40h
    mov es, ax
    mov dx, [es:6ch]
    cmp word [cs:frame_count], 0
    jne .count_frame
    mov [cs:start_tick], dx
.count_frame:
    inc word [cs:frame_count]
    cmp word [cs:frame_count], 129
    jb .resume_menu
    sub dx, [cs:start_tick]
    mov [cs:menu_ticks], dx
    cmp dx, 71
    jb .bad_menu_rate
    cmp dx, 76
    jbe .start_play
.bad_menu_rate:
    mov byte [cs:flow_failed], 1
.start_play:
    mov byte [cs:phase], 5
    mov ax, [cs:game_segment]
    mov ds, ax
    mov byte [08ffh], '1'
    jmp .resume_menu
.play:
    push bx
    push dx
    push ds
    push es
    mov ax, [cs:game_segment]
    mov ds, ax
    cmp byte [cs:phase], 5
    jb .resume_play
    jne .count_play
    mov byte [cs:phase], 6
    mov word [cs:frame_count], 0
.count_play:
    mov ax, 40h
    mov es, ax
    mov dx, [es:6ch]
    cmp word [cs:frame_count], 0
    jne .play_tick
    mov [cs:start_tick], dx
.play_tick:
    inc word [cs:frame_count]
    cmp word [cs:case_number], 1
    jne .long_race_sample
    cmp word [cs:frame_count], 33
    jb .resume_play
    sub dx, [cs:start_tick]
    mov [cs:play_ticks], dx
    cmp dx, 56
    jb .bad_play_rate
    cmp dx, 62
    jbe .play_complete
    jmp .bad_play_rate
.long_race_sample:
    cmp word [cs:frame_count], 129
    jb .resume_play
    sub dx, [cs:start_tick]
    mov [cs:play_ticks], dx
    cmp dx, 230
    jb .bad_play_rate
    cmp dx, 237
    jbe .play_complete
.bad_play_rate:
    mov byte [cs:flow_failed], 1
.play_complete:
    mov al, 0e2h
    out 43h, al
    in al, 40h
    mov [cs:play_pit], al
    and al, 3fh
    cmp al, 34h
    je .play_timer_ok
    mov byte [cs:flow_failed], 1
.play_timer_ok:
    mov al, [06ffh]
    cmp al, [cs:observed_flag]
    je .flag_ok
    mov byte [cs:flow_failed], 1
.flag_ok:
    push cx
    mov cl, [0418h]
    dec cl
    mov al, 1
    shl al, cl
    or [cs:levels_seen], al
    pop cx
    cmp word [cs:case_number], 1
    jne .capture_race
    cmp byte [es:49h], 4
    je .level_video_ok
    mov byte [cs:flow_failed], 1
.level_video_ok:
    cmp byte [0418h], 1
    je .capture_race
    cmp byte [0418h], 6
    jb .next_level
    jmp .race_finished
.capture_race:
    push ds
    mov ax, 0b800h
    mov ds, ax
    push cs
    pop es
    xor si, si
    mov di, game_buffer
    mov cx, 2000h
    cld
    rep movsw
    pop ds
    cmp word [cs:case_number], 1
    jne .race_finished
.next_level:
    mov al, [0418h]
    inc al
    mov [ss:bp - 2], al
    mov byte [cs:phase], 5
    mov word [ss:bp + 2], 07f6h ; Exercise the real next-level load path.
    pop es
    pop ds
    pop dx
    pop bx
    pop ax
    pop bp
    iret
.race_finished:
    mov byte [cs:phase], 7
    mov byte [cs:escape_release], 2
    mov byte [08ffh], 1bh
    mov byte [0880h], 0
    jmp .resume_play
.resume_play:
    mov al, [040ch]
    mov [ss:bp - 2], al
    mov word [ss:bp + 2], 594fh
    pop es
    pop ds
    pop dx
    pop bx
    pop ax
    pop bp
    iret
.other:
    pop ax
    pop bp
    jmp far [cs:old_breakpoint]

automatic_enter:
    push ax
    push ds
    cmp byte [cs:phase], 5
    jb .done
    mov ax, [cs:game_segment]
    mov ds, ax
    cmp byte [cs:escape_release], 0
    je .check_names
    dec byte [cs:escape_release]
    jnz .done
    mov byte [0880h], 0ffh
.check_names:
    cmp byte [cs:phase], 5
    jne .done
    cmp byte [040eh], 0
    je .done
    mov byte [08ffh], 13
.done:
    pop ds
    pop ax
    jmp far [cs:game_clock]


write_menu_image:
    mov word [image_name], 'ME'
    mov word [image_name + 2], 'NU'
    mov si, menu_buffer
    call .write
    mov word [image_name], 'GA'
    mov word [image_name + 2], 'ME'
    mov si, game_buffer
.write:
    mov ax, [case_number]
    add al, '0'
    mov [image_digit], al
    mov dx, image_name
    xor cx, cx
    mov ah, 3ch
    int 21h
    jc .done
    mov bx, ax
    mov dx, si
    mov cx, 4000h
    mov ah, 40h
    int 21h
    mov ah, 3eh
    int 21h
.done:
    ret

loader_name db 'MARBLE.COM', 0
result_name db 'RESULTS.TXT', 0
result_handle dw 0
old_video dd 0
old_breakpoint dd 0
old_clock dd 0
game_clock dd 0
old_keyboard dd 0
menu_stack dw 0
escape_release db 0
game_segment dw 0
frame_count dw 0
start_tick dw 0
menu_ticks dw 0
play_ticks dw 0
menu_pit db 0
play_pit db 0
phase db 0
calibrations db 0
flow_failed db 0
levels_seen db 0
case_number dw 0
failures db 0
observed_seen db 0
observed_flag db 0
observed_mode db 0
exec_failed db 0

exec_parameters:
    dw 0
tail_offset dw 0
tail_segment dw 0
    dw 5ch
fcb1_segment dw 0
    dw 6ch
fcb2_segment dw 0

cases:
    dw tail_default
    db 3, 00h, 05h, 0, 0, 0
    dw tail_lowercase
    db 3, 0ffh, 04h, 0, 0, 0
    dw tail_uppercase
    db 3, 0ffh, 04h, 0, 0, 0
    dw tail_help
    db 0, 0, 0, 0, 0, 0
    dw tail_invalid
    db 0, 0, 0, 0, 0, 0
    dw tail_duplicate
    db 0, 0, 0, 0, 0, 0

tail_default db 0, 13
tail_lowercase db 3, ' /c', 13
tail_uppercase db 3, ' /C', 13
tail_help db 3, ' /?', 13
tail_invalid db 5, ' /cat', 13
tail_duplicate db 6, ' /C /C', 13

line_text db 'CASE '
case_character db '0'
    db ': seen='
seen_character db '0'
    db ' flag='
flag_characters db '00'
    db ' mode='
mode_characters db '00'
    db ' execerr='
exec_character db '0'
    db ' menu_ticks='
menu_tick_characters db '00'
    db ' play_ticks='
play_tick_characters db '00'
    db ' pit='
menu_pit_characters db '00'
    db '/'
play_pit_characters db '00'
    db ' levels='
level_characters db '00'
    db ' '
status_text db 'FAIL', 13, 10
line_end:
image_name db 'MENU'
image_digit db '0'
    db '.BIN', 0
menu_buffer:
    times 4000h db 0
game_buffer:
    times 4000h db 0
    times 1024 db 0
stack_top:
image_end:

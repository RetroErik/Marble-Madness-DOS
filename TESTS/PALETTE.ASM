; Run the actual MAIN video initializer on the emulator's adapter and read
; its hardware palette. Retro Erik using Codex - https://youtube.com/@RetroErik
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
    jc failed
    mov bx, 1000h
    mov ah, 48h
    int 21h
    jc failed
    mov [game_entry+2], ax
    mov es, ax
    xor ax, ax
    xor di, di
    mov cx, 8000h
    cld
    rep stosw
    mov si, game_image
    mov di, 100h
    mov cx, game_end-game_image
    rep movsb
    mov si, game_wrapper
    mov di, 50h
    mov cx, wrapper_end-game_wrapper
    rep movsb
    xor bp, bp
.case:
    mov ax, bp
    xor dx, dx
    mov bx, 6
    div bx
    inc dl
    mov [es:0418h], dl
    mov dl, al
    and dl, 1
    neg dl
    mov [es:06ffh], dl
    and al, 2
    mov cl, 3
    shl al, cl
    mov [es:TANDY_COLOURS], al
    call invoke_game
    mov ax, bp
    mov bx, RECORD_SIZE
    mul bx
    mov di, records
    add di, ax
    mov al, [es:0418h]
    mov [di], al
    mov al, [es:06ffh]
    mov [di+1], al
    mov al, [es:TANDY_COLOURS]
    mov [di+2], al
    push es
    mov ax, 40h
    mov es, ax
    mov al, [es:49h]
    pop es
    mov [di+3], al
    mov al, [es:VIDEO_KIND]
    mov [di+4], al
    mov ax, [es:0700h]
    mov [di+5], ax
    mov al, [es:PALETTE_CONTROL]
    mov [di+7], al
    cmp byte [di+4], 0
    je .next
    cmp byte [di+4], 1
    jne .dac
    xor bx, bx
.attribute:
    push bx
    push di
    push es
    mov ax, 1007h
    int 10h
    pop es
    pop di
    mov al, bh
    pop bx
    mov [bx+di+8], al
    inc bl
    cmp bl, 4
    jb .attribute
.dac:
    push es
    push ds
    pop es
    add di, 12
    mov dx, 03c7h
    xor al, al
    out dx, al
    mov dx, 03c9h
    mov cx, 192
.component:
    in al, dx
    stosb
    loop .component
    pop es
.next:
    inc bp
    cmp bp, 24
    jb .case
    mov dx, result_name
    xor cx, cx
    mov ah, 3ch
    int 21h
    jc failed
    mov bx, ax
    mov dx, signature
    mov cx, 4+RECORD_SIZE*24
    mov ah, 40h
    int 21h
    jc failed
    cmp ax, 4+RECORD_SIZE*24
    jne failed
    mov ah, 3eh
    int 21h
    mov ax, 3
    int 10h
    mov ax, 4c00h
    int 21h
failed:
    mov ax, 4c01h
    int 21h

invoke_game:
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
    call far [cs:game_entry]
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

game_entry dw 50h,0
game_wrapper:
    db 0eh,1fh,0e8h             ; At game PSP 0050h: PUSH CS; POP DS; CALL reset.
    dw 076eh-0055h
    db 0e8h                     ; CALL the original video initializer.
    dw 065ch-0058h
    db 0cbh                     ; RETF to the observer.
wrapper_end:
result_name db 'PALETTE.BIN',0
RECORD_SIZE equ 204
signature db 'PAL5'
records times RECORD_SIZE*24 db 0
game_image:
    incbin "game/MAIN.PTL"
game_end:
    times 1024 db 0
stack_top:
image_end:

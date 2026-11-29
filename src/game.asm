;Group members:
;Muhammad Ibrahim       25L-0716
;Muhammad Hassaan Sajid 25L-2555




[org 0x0100]
        jmp start


start:
        call load_art
        jc missing_art
        mov ax, 0x000d          ; 320 by 200 graphics mode from example 12.3
        int 0x10
        call show_start_screen
        call wait_for_enter

start_round:
        call reset_round
        call play_round
        call show_end_screen

read_end_choice:
        mov ah, 0
        int 0x16
        cmp al, 13              ; Enter starts a fresh round
        je start_round
        cmp al, 27              ; Escape returns to DOS
        jne read_end_choice

        mov ax, 0x0003          ; restore DOS text mode
        int 0x10
        mov ax, 0x4c00
        int 0x21

missing_art:
        mov ax, 0x0003
        int 0x10
        mov dx, art_error
        mov ah, 9
        int 0x21
        mov ax, 0x4c01
        int 0x21

; Assemble this file to pull in all five modules.
%include "data.asm"
%include "graphics.asm"
%include "input.asm"
%include "gameplay.asm"
%include "screens.asm"

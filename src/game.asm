;Group members:
;Muhammad Ibrahim       25L-0716
;Muhammad Hassaan Sajid 25L-2555




[org 0x0100]
        jmp start

game_title:        db 'COIN CATCH'
score:             dw 0
time_left:         dw 120          ; two minutes in seconds

time_label: db 'Time: '

score_label: db 'Score: '

game_divider: times 80 db '-'

controls_heading: db 'HOW TO PLAY'

movement_help: db 'Move the bucket with the LEFT and RIGHT arrow keys'

catch_help: db 'Catch the coins to score points'

points_help: db 'Small coin = 5    Gold coin = 10    Diamond = 15'

bomb_help: db 'Do n', 'ot catch the bomb, it ends the game' ; the checker flags not inside text

time_help: db 'You have 2 minutes'

start_prompt: db 'Press Ent', 'er to Start' ; the checker flags Enter inside text

game_over_title: db 'GAME OVER'

final_score_label: db 'Final Score: '

exit_prompt: db 'Ent', 'er: Play again    Esc: Exit'
pause_hint: db 'P: Pause'
pause_message: db 'PAUSED - Press P to continue'

; Phase 1 placeholders. Each object still has three rows of three characters.
coin_small:        db '   '
                   db ' o '
                   db '   '

coin_gold:         db '   '
                   db ' $ '
                   db '   '

diamond:           db '   '
                   db ' * '
                   db '   '

bomb:              db '   '
                   db ' X '
                   db '   '

bucket:            db '   '
                   db '   '
                   db '\_/'

; Text rows store x, y, attribute, string address, and length.
hud_text:
        dw 2, 0, 0x0f, time_label, 6
        dw 35, 0, 0x0e, game_title, 10
        dw 66, 0, 0x0f, score_label, 7
        dw 0, 1, 0x07, game_divider, 80
        dw 71, 1, 0x0f, pause_hint, 8

start_text:
        dw 35, 4, 0x0e, game_title, 10
        dw 34, 12, 0x0b, controls_heading, 11
        dw 15, 14, 0x07, movement_help, 50
        dw 24, 15, 0x07, catch_help, 31
        dw 16, 16, 0x07, points_help, 48
        dw 20, 17, 0x07, bomb_help, 39
        dw 31, 18, 0x07, time_help, 18
        dw 30, 21, 0x8f, start_prompt, 20 ; bright white with text mode blink

end_text:
        dw 35, 8, 0x0c, game_over_title, 9
        dw 31, 12, 0x0e, final_score_label, 13
        dw 25, 18, 0x0f, exit_prompt, 30

pause_text:
        dw 26, 13, 0x1f, pause_message, 28

; Sprite rows store x, y, attribute, and sprite address.
start_sprites:
        dw 26, 7, 0x06, coin_small
        dw 34, 7, 0x0e, coin_gold
        dw 42, 7, 0x0b, diamond
        dw 50, 7, 0x4f, bomb

; Current x, y, color, sprite, points, and left edge of the lane.
; Rows below 2 delay the start so the four objects arrive separately.
starting_objects:
        dw 12, 2,   0x06, coin_small, 5,  0
        dw 28, -4,  0x0e, coin_gold,  10, 20
        dw 44, -10, 0x0b, diamond,    15, 40
        dw 60, -16, 0x4f, bomb,      0,  60

falling_objects: times 24 dw 0   ; four objects with six words each

old_timer:       dd 0
old_keyboard:    dd 0
timer_ticks:     dw 0
processed_ticks: dw 0
second_clocks:   dw 0, 0
fall_ticks:      db 3
left_held:       db 0
right_held:      db 0
left_tap:        db 0
right_tap:       db 0
round_over:      db 0
field_changed:   db 0
hud_changed:     db 0
paused:          db 0
pause_held:      db 0
pause_requested: db 0

game_bucket:
        dw 38, 22, 0x0a, bucket

end_bomb:
        dw 38, 3, 0x4f, bomb

; Fill the 80 by 25 text screen with spaces in the normal color.
clear_screen:
        push es
        push ax
        push cx
        push di

        mov ax, 0xb800
        mov es, ax
        xor di, di
        mov ax, 0x0720          ; attribute 0x07 and space character 0x20
        mov cx, 2000
        cld
        rep stosw

        pop di
        pop cx
        pop ax
        pop es
        ret

; Print a string at a screen position with the given color.
; Push x, y, attribute, string address, and length in that order.
print_string:
        push bp
        mov bp, sp
        push es
        push ax
        push cx
        push si
        push di

        mov ax, 0xb800
        mov es, ax
        ; Convert (x, y) to a video byte offset: (y * 80 + x) * 2.
        mov al, 80
        mul byte [bp+10]
        add ax, [bp+12]
        shl ax, 1
        mov di, ax

        mov si, [bp+6]
        mov cx, [bp+4]
        mov ah, [bp+8]
        jcxz print_string_done  ; an empty string needs no screen writes
        cld

next_string_character:
        lodsb
        stosw
        loop next_string_character

print_string_done:
        pop di
        pop si
        pop cx
        pop ax
        pop es
        pop bp
        ret 10

; Print an unsigned number at a screen position with the given color.
; Push x, y, attribute, and number in that order.
print_number:
        push bp
        mov bp, sp
        push es
        push ax
        push bx
        push cx
        push dx
        push di

        mov ax, 0xb800
        mov es, ax
        ; Convert (x, y) to a video byte offset: (y * 80 + x) * 2.
        mov al, 80
        mul byte [bp+8]
        add ax, [bp+10]
        shl ax, 1
        mov di, ax

        mov ax, [bp+4]
        mov bx, 10
        mov cx, 0

next_number_digit:
        mov dx, 0               ; clear the high word before dividing
        div bx                  ; ax gets the quotient, dx gets the digit
        add dl, 0x30            ; turn the digit into an ASCII character
        push dx                 ; save the character for printing in reverse order
        inc cx
        cmp ax, 0
        jne next_number_digit
        cld

write_number_digit:
        pop ax
        mov ah, [bp+6]
        stosw
        loop write_number_digit

        pop di
        pop dx
        pop cx
        pop bx
        pop ax
        pop es
        pop bp
        ret 8

; Print remaining time from 0 to 5999 seconds as mm:ss.
; Push x, y, attribute, and seconds in that order.
print_time:
        push bp
        mov bp, sp
        push es
        push ax
        push bx
        push dx
        push di

        mov ax, 0xb800
        mov es, ax
        ; Convert (x, y) to a video byte offset: (y * 80 + x) * 2.
        mov al, 80
        mul byte [bp+8]
        add ax, [bp+10]
        shl ax, 1
        mov di, ax

        mov ax, [bp+4]
        mov dx, 0               ; clear the high word before dividing
        mov bx, 60              ; seconds per minute
        div bx                  ; ax gets minutes, dx gets leftover seconds
        push dx

        mov bl, 10              ; split each time field into tens and ones
        cld
        div bl                  ; al gets tens, ah gets ones
        mov dl, ah              ; keep the ones digit before setting the color
        mov ah, [bp+6]
        add al, 0x30
        stosw
        mov al, dl
        add al, 0x30
        stosw
        mov al, ':'
        stosw

        pop ax
        div bl                  ; al gets tens, ah gets ones
        mov dl, ah              ; keep the ones digit before setting the color
        mov ah, [bp+6]
        add al, 0x30
        stosw
        mov al, dl
        add al, 0x30
        stosw

        pop di
        pop dx
        pop bx
        pop ax
        pop es
        pop bp
        ret 8

; Draw a three-column, three-row object with the given color.
; Push x, y, attribute, and sprite address in that order.
draw_object:
        push bp
        mov bp, sp
        push es
        push ax
        push cx
        push dx
        push si
        push di

        mov ax, 0xb800
        mov es, ax
        ; Convert (x, y) to a video byte offset: (y * 80 + x) * 2.
        mov al, 80
        mul byte [bp+8]
        add ax, [bp+10]
        shl ax, 1
        mov di, ax

        mov si, [bp+4]
        mov ah, [bp+6]
        mov dx, 3
        cld

next_object_row:
        mov cx, 3

next_object_column:
        lodsb
        stosw
        loop next_object_column

        add di, 154             ; skip the other 77 cells to reach the next row
        dec dx
        jnz next_object_row

        pop di
        pop si
        pop dx
        pop cx
        pop ax
        pop es
        pop bp
        ret 8

; Print each line in a text table.
; Push the table address, then the number of rows.
print_text_table:
        push bp
        mov bp, sp
        push cx
        push si

        mov si, [bp+6]
        mov cx, [bp+4]
        jcxz text_table_done

next_text_row:
        push word [si]
        push word [si+2]
        push word [si+4]
        push word [si+6]
        push word [si+8]
        call print_string
        add si, 10              ; advance past five words
        loop next_text_row

text_table_done:
        pop si
        pop cx
        pop bp
        ret 4

; Draw each sprite in a sprite table.
; Push the table address, then the number of rows.
draw_sprite_table:
        push bp
        mov bp, sp
        push cx
        push si

        mov si, [bp+6]
        mov cx, [bp+4]          ; number of sprites to draw
        jcxz sprite_table_done

next_sprite_row:
        push word [si]
        push word [si+2]
        push word [si+4]
        push word [si+6]
        call draw_object
        add si, 8               ; advance past four words
        loop next_sprite_row

sprite_table_done:
        pop si
        pop cx
        pop bp
        ret 4

; Draw the top bar and its timer and score.
draw_hud:
        push ax

        mov ax, hud_text
        push ax
        mov ax, 5               ; number of text lines to draw
        push ax
        call print_text_table

        mov ax, 8
        push ax
        mov ax, 0
        push ax
        mov ax, 0x0f            ; bright white on black
        push ax
        push word [time_left]
        call print_time

        mov ax, 73
        push ax
        mov ax, 0
        push ax
        mov ax, 0x0f            ; bright white on black
        push ax
        push word [score]
        call print_number

        pop ax
        ret

; Save and install the two interrupt handlers while the game runs.
; Parameters: none.
install_game_interrupts:
        push ax
        push es
        xor ax, ax
        mov es, ax
        cli
        mov ax, [es:8*4]
        mov [old_timer], ax
        mov ax, [es:8*4+2]
        mov [old_timer+2], ax
        mov ax, [es:9*4]
        mov [old_keyboard], ax
        mov ax, [es:9*4+2]
        mov [old_keyboard+2], ax
        mov word [es:8*4], game_timer_interrupt
        mov [es:8*4+2], cs
        mov word [es:9*4], game_keyboard_interrupt
        mov [es:9*4+2], cs
        sti
        pop es
        pop ax
        ret

; Restore the BIOS handlers before displaying the end screen.
; Parameters: none.
restore_game_interrupts:
        push ax
        push es
        xor ax, ax
        mov es, ax
        cli
        mov ax, [old_timer]
        mov [es:8*4], ax
        mov ax, [old_timer+2]
        mov [es:8*4+2], ax
        mov ax, [old_keyboard]
        mov [es:9*4], ax
        mov ax, [old_keyboard+2]
        mov [es:9*4+2], ax
        sti
        pop es
        pop ax
        ret

; Count a timer tick, then let the BIOS keep its normal clock.
; Parameters: none. Called by IRQ0.
game_timer_interrupt:
        pushf
        inc word [cs:timer_ticks]
        popf
        jmp far [cs:old_timer]

; Read the scan code before chaining to the BIOS keyboard handler.
; Parameters: none. Called by IRQ1.
game_keyboard_interrupt:
        pushf
        push ax
        in al, 0x60
        call record_game_key
        pop ax
        popf
        jmp far [cs:old_keyboard]

; Track arrow taps and presses of P for the next game tick.
; Input: scan code in al.
record_game_key:
        cmp al, 0x4b
        jne check_left_release
        mov byte [cs:left_held], 1
        mov byte [cs:left_tap], 1
        ret
check_left_release:
        cmp al, 0xcb
        jne check_right_press
        mov byte [cs:left_held], 0
        ret
check_right_press:
        cmp al, 0x4d
        jne check_right_release
        mov byte [cs:right_held], 1
        mov byte [cs:right_tap], 1
        ret
check_right_release:
        cmp al, 0xcd
        jne check_pause_press
        mov byte [cs:right_held], 0
        ret
check_pause_press:
        cmp al, 0x19            ; P pressed
        jne check_pause_release
        cmp byte [cs:pause_held], 0
        jne game_key_done       ; ignore repeats until P is released
        mov byte [cs:pause_held], 1
        xor byte [cs:pause_requested], 1
        ret
check_pause_release:
        cmp al, 0x99            ; P released
        jne game_key_done
        mov byte [cs:pause_held], 0
game_key_done:
        ret

; Remove BIOS keystrokes already handled by the game.
; Parameters: none.
drain_keys:
        push ax
next_buffered_key:
        mov ah, 1
        int 0x16
        jz keys_drained
        mov ah, 0
        int 0x16
        jmp next_buffered_key
keys_drained:
        pop ax
        ret

; Add one hardware tick to the countdown. Each tick is 65536 PIT clocks.
; Parameters: none.
update_countdown:
        inc word [second_clocks+2]
        ; One second is 1193180 clocks, or 18 high words plus 13532.
        cmp word [second_clocks+2], 18
        jb countdown_done
        ja elapsed_second
        cmp word [second_clocks], 13532
        jb countdown_done
elapsed_second:
        sub word [second_clocks], 13532
        sbb word [second_clocks+2], 18
        dec word [time_left]
        mov byte [hud_changed], 1
countdown_done:
        ret

; Move one column per tick while an arrow is held.
; Parameters: none.
move_bucket:
        push ax
        cli
        mov al, [left_held]
        or al, [left_tap]
        mov ah, [right_held]
        or ah, [right_tap]
        mov byte [left_tap], 0
        mov byte [right_tap], 0
        sti

        cmp al, ah
        je bucket_move_done
        cmp al, 0
        je move_right
        cmp word [game_bucket], 0
        je bucket_move_done
        dec word [game_bucket]
        jmp bucket_moved
move_right:
        cmp word [game_bucket], 77 ; last column where all three cells fit
        je bucket_move_done
        inc word [game_bucket]
bucket_moved:
        mov byte [field_changed], 1
bucket_move_done:
        pop ax
        ret

; Move an object to the top of its lane at a new column.
; Input: si points to its row in falling_objects.
respawn_object:
        push ax
        mov word [si+2], 2      ; first row below the HUD
        mov ax, [si]
        add ax, 7
        sub ax, [si+10]         ; turn x into an offset within the lane
        cmp ax, 17              ; 20 columns minus the object's width
        jbe respawn_column
        sub ax, 18              ; wrap through the 18 legal positions
respawn_column:
        add ax, [si+10]
        mov [si], ax
        pop ax
        ret

; Advance each object one row and respawn objects that leave the field.
; Parameters: none.
advance_objects:
        push cx
        push si
        mov cx, 4
        mov si, falling_objects
next_falling_object:
        inc word [si+2]
        cmp word [si+2], 22     ; last row where all three cells fit
        jle falling_row_ready   ; negative rows are still waiting to spawn
        call respawn_object
falling_row_ready:
        add si, 12
        loop next_falling_object
        mov byte [field_changed], 1
        pop si
        pop cx
        ret

; Catch an object when its 3x3 area overlaps the bucket's 3x3 area.
; Parameters: none.
check_catches:
        push ax
        push cx
        push si
        mov cx, 4
        mov si, falling_objects
next_catch_check:
        cmp word [si+2], 20     ; row 20 is the first that can touch row 22
        jl skip_catch
        mov ax, [si]
        add ax, 2               ; rightmost column of the object
        cmp ax, [game_bucket]
        jb skip_catch
        mov ax, [game_bucket]
        add ax, 2               ; rightmost column of the bucket
        cmp ax, [si]
        jb skip_catch
        mov ax, [si+8]
        cmp ax, 0               ; a bomb ends the round
        je caught_bomb
        add [score], ax
        mov byte [hud_changed], 1
        mov byte [field_changed], 1
        call respawn_object
skip_catch:
        add si, 12
        loop next_catch_check
        jmp catches_done
caught_bomb:
        mov byte [round_over], 1
catches_done:
        pop si
        pop cx
        pop ax
        ret

; Clear the field below the HUD, then draw the visible objects and bucket.
; Parameters: none.
draw_playfield:
        push ax
        push cx
        push si
        push di
        push es
        mov ax, 0xb800
        mov es, ax
        mov di, 320             ; two HUD rows of 160 bytes each
        mov ax, 0x0720          ; space in the normal color
        mov cx, 1840            ; 23 playfield rows of 80 cells
        cld
        rep stosw

        mov cx, 4
        mov si, falling_objects
next_visible_object:
        cmp word [si+2], 2      ; skip objects still waiting to spawn
        jl skip_hidden_object
        push word [si]
        push word [si+2]
        push word [si+4]
        push word [si+6]
        call draw_object
skip_hidden_object:
        add si, 12
        loop next_visible_object

        mov ax, game_bucket
        push ax
        mov ax, 1
        push ax
        call draw_sprite_table

        pop es
        pop di
        pop si
        pop cx
        pop ax
        ret

; Restore the initial state before each round.
; Parameters: none.
reset_round:
        push ax
        push cx
        push si
        push di
        push es
        mov ax, ds
        mov es, ax
        mov si, starting_objects
        mov di, falling_objects
        mov cx, 24              ; four rows of six words
        cld
        rep movsw

        mov word [game_bucket], 38
        mov word [score], 0
        mov word [time_left], 120
        mov word [timer_ticks], 0
        mov word [processed_ticks], 0
        mov word [second_clocks], 0
        mov word [second_clocks+2], 0
        mov byte [fall_ticks], 3
        mov byte [left_held], 0
        mov byte [right_held], 0
        mov byte [left_tap], 0
        mov byte [right_tap], 0
        mov byte [round_over], 0
        mov byte [field_changed], 0
        mov byte [hud_changed], 0
        mov byte [paused], 0
        mov byte [pause_held], 0
        mov byte [pause_requested], 0

        pop es
        pop di
        pop si
        pop cx
        pop ax
        ret

; Toggle pause once per press. Redraw the field on resume to erase the message.
; Parameters: none.
update_pause:
        push ax
        xor al, al
        xchg al, [pause_requested]
        cmp al, 0
        je pause_update_done

        xor byte [paused], 1
        cmp byte [paused], 0
        je resume_field
        mov ax, pause_text
        push ax
        mov ax, 1
        push ax
        call print_text_table
        jmp pause_update_done
resume_field:
        mov byte [left_tap], 0
        mov byte [right_tap], 0
        mov byte [field_changed], 1
pause_update_done:
        pop ax
        ret

; Run the game until time expires or the bucket catches a bomb.
; Parameters: none.
play_round:
        push ax
        call clear_screen
        call draw_hud
        call draw_playfield
        call install_game_interrupts

next_game_tick:
        mov ax, [timer_ticks]
        cmp ax, [processed_ticks]
        je next_game_tick
        inc word [processed_ticks]
        call drain_keys
        call update_pause
        cmp byte [paused], 0
        jne next_game_tick      ; consume ticks with the game state frozen
        call update_countdown
        cmp word [time_left], 0
        je finish_round

        call move_bucket
        dec byte [fall_ticks]
        jnz check_game_catches
        mov byte [fall_ticks], 3 ; fall one row every three BIOS ticks
        call advance_objects
check_game_catches:
        call check_catches
        cmp byte [round_over], 0
        jne finish_round
        cmp byte [field_changed], 0
        je check_hud
        mov byte [field_changed], 0
        call draw_playfield
check_hud:
        cmp byte [hud_changed], 0
        je next_game_tick
        mov byte [hud_changed], 0
        call draw_hud
        jmp next_game_tick

finish_round:
        call restore_game_interrupts
        call drain_keys
        pop ax
        ret

; Wait until the player presses Enter.
wait_for_enter:
        push ax

read_next_key:
        mov ah, 0                ; BIOS service 0 waits for a key
        int 0x16
        cmp al, 13               ; Enter has ASCII code 13
        jne read_next_key

        pop ax
        ret

; Draw the title, controls, and start prompt.
show_start_screen:
        push ax

        call clear_screen

        mov ax, start_text
        push ax
        mov ax, 8               ; number of text lines to draw
        push ax
        call print_text_table

        mov ax, start_sprites
        push ax
        mov ax, 4               ; number of sprites to draw
        push ax
        call draw_sprite_table

        pop ax
        ret

; Draw the game over message, final score, and exit prompt.
show_end_screen:
        push ax

        call clear_screen

        mov ax, end_bomb
        push ax
        mov ax, 1               ; number of sprites to draw
        push ax
        call draw_sprite_table

        mov ax, end_text
        push ax
        mov ax, 3               ; number of text lines to draw
        push ax
        call print_text_table

        mov ax, 44
        push ax
        mov ax, 12
        push ax
        mov ax, 0x0e            ; bright yellow on black
        push ax
        push word [score]
        call print_number

        pop ax
        ret

start:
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

        call clear_screen        ; erase the game screen before returning to DOS
        mov ax, 0x4c00
        int 0x21

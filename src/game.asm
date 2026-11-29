;Group members:
;Muhammad Ibrahim       25L-0716
;Muhammad Hassaan Sajid 25L-2555




[org 0x0100]
        jmp start


game_title: db 'COIN CATCH'
score:      dw 0
time_left:  dw 120

time_label: db 'TIME'
score_label: db 'SCORE'
pause_hint: db 'P: PAUSE'
pause_message: db 'PAUSED - P TO RESUME'
movement_help: db 'ARROWS MOVE THE BUCKET'
points_help: db 'COINS SCORE 5 / 10 / 15'
bomb_help: db 'DODGE BOMBS     P TO PAUSE'
start_prompt: db 'PRESS ENT', 'ER TO START'
blank_prompt: times 20 db ' '
game_over_title: db 'GAME OVER'
final_score_label: db 'FINAL SCORE'
exit_prompt: db 'ENT', 'ER: PLAY AGAIN   ESC: EXIT'
art_filename: db 'COINART.DAT', 0
art_error: db 'Put COINART.DAT beside GAME.COM.', 13, 10, '$'

; Rows contain text column, row, colors, address, and length.
hud_text:
        dw 1, 0, 0x0f, time_label, 4
        dw 15, 0, 0x0e, game_title, 10
        dw 28, 0, 0x0f, score_label, 5
        dw 15, 1, 0x0a, pause_hint, 8
start_button:
        dw 10, 19, 0x0f, start_prompt, 20
resume_text:
        dw 10, 1, 0x0f, blank_prompt, 20
pause_text:
        dw 10, 1, 0x0e, pause_message, 20
start_text:
        dw 15, 5, 0xf0, game_title, 10
        dw 9, 13, 0x0f, movement_help, 22
        dw 9, 15, 0x0e, points_help, 23
        dw 8, 17, 0x0a, bomb_help, 26
end_text:
        dw 15, 5, 0xf0, game_over_title, 9
        dw 14, 12, 0x0f, final_score_label, 11
        dw 5, 18, 0x0e, exit_prompt, 29

; Sprite rows store x, y, attribute, and sprite address.
start_sprites:
        dw 17, 9, 0x06, coin_small
        dw 31, 9, 0x0e, coin_gold
        dw 45, 9, 0x0b, diamond
        dw 59, 9, 0x4f, bomb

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
        dw 38, 8, 0x4f, bomb


previous_objects: times 24 dw 0
previous_bucket: dw 38, 22, 0, bucket
field_drawn: db 0
erase_sprites: db 0
background_ptr: dw 0
sprite_limit: dw 0
print_buffer: times 5 db 0

; Match the order and sizes written by tools/build_art.py.
menu_background:  times 16000 db 0
field_background: times 16000 db 0
coin_small: times 288 db 0
coin_gold:  times 288 db 0
diamond:    times 288 db 0
bomb:       times 288 db 0
bucket:     times 288 db 0
art_font:   times 760 db 0


; Load converted title, field, sprites, and font from the DOS data file.
; Parameters: none. Carry is set if the file is missing or incomplete.
load_art:
        push ax
        push bx
        push cx
        push dx
        mov ax, 0x3d00          ; read-only open
        mov dx, art_filename
        int 0x21
        jc art_load_done
        mov bx, ax
        mov ah, 0x3f
        mov cx, 34200           ; size of the converted artwork
        mov dx, menu_background
        int 0x21
        jc art_read_failed
        cmp ax, cx
        jne art_read_failed
        mov ah, 0x3e
        int 0x21
        jmp art_load_done
art_read_failed:
        mov ah, 0x3e
        int 0x21
        stc
art_load_done:
        pop dx
        pop cx
        pop bx
        pop ax
        ret

; Draw the 160 by 100 background at twice its size in the 320 by 200 mode.
; Input: si points to the background.
paint_background:
        push ax
        push bx
        push cx
        push dx
        push si
        mov [background_ptr], si
        xor bx, bx              ; BIOS video page zero
        xor dx, dx
        cld
background_row:
        xor cx, cx
background_pixel:
        lodsb
        mov ah, 0x0c
        int 0x10
        inc cx
        int 0x10
        inc dx
        int 0x10
        dec cx
        int 0x10
        dec dx
        add cx, 2
        cmp cx, 320
        jb background_pixel
        add dx, 2
        cmp dx, 200
        jb background_row
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        ret

; Draw an 8 by 8 font glyph at pixel (cx, dx).
; Input: al is the character and bl contains foreground and background colors.
; Background 15 means draw only the foreground pixels.
draw_glyph:
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push bp
        xor bh, bh
        sub al, 32              ; font starts at ASCII space
        xor ah, ah
        shl ax, 1
        shl ax, 1
        shl ax, 1
        mov si, art_font
        add si, ax
        mov bp, 8
glyph_row:
        mov di, 8
        mov ah, [si]
glyph_pixel:
        shl ah, 1
        push ax
        mov al, bl
        jc glyph_ink
        shr al, 1
        shr al, 1
        shr al, 1
        shr al, 1
        cmp al, 15
        je glyph_skip
        jmp glyph_plot
glyph_ink:
        and al, 15
glyph_plot:
        mov ah, 0x0c
        int 0x10
glyph_skip:
        pop ax
        inc cx
        dec di
        jnz glyph_pixel
        sub cx, 8
        inc dx
        inc si
        dec bp
        jnz glyph_row
        pop bp
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        ret

; Draw a string on the 40-column graphics text grid.
; Push x, y, colors, string address, and length in that order.
print_string:
        push bp
        mov bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di

        mov cx, [bp+12]
        mov dx, [bp+10]
        shl cx, 1
        shl cx, 1
        shl cx, 1
        shl dx, 1
        shl dx, 1
        shl dx, 1
        mov bx, [bp+8]
        mov si, [bp+6]
        mov di, [bp+4]
        cld
next_string_character:
        cmp di, 0
        je print_string_done
        lodsb
        call draw_glyph
        add cx, 8
        dec di
        jmp next_string_character
print_string_done:
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        pop bp
        ret 10

; Convert an unsigned number to ASCII and print it.
; Push x, y, colors, and number in that order.
print_number:
        push bp
        mov bp, sp
        push ax
        push bx
        push cx
        push dx
        push si

        mov ax, [bp+4]
        mov bx, 10
        xor cx, cx
        mov si, print_buffer+5
number_digit:
        xor dx, dx
        div bx
        add dl, '0'
        dec si
        mov [si], dl
        inc cx
        cmp ax, 0
        jne number_digit

        push word [bp+10]
        push word [bp+8]
        push word [bp+6]
        push si
        push cx
        call print_string

        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        pop bp
        ret 8

; Convert seconds to mm:ss and print the five characters.
; Push x, y, colors, and seconds in that order.
print_time:
        push bp
        mov bp, sp
        push ax
        push bx
        push dx

        mov ax, [bp+4]
        xor dx, dx
        mov bx, 60
        div bx
        mov bl, 10
        div bl
        add ax, 0x3030          ; convert the two digit bytes to ASCII
        mov [print_buffer], ax
        mov byte [print_buffer+2], ':'
        mov ax, dx
        div bl
        add ax, 0x3030
        mov [print_buffer+3], ax

        push word [bp+10]
        push word [bp+8]
        push word [bp+6]
        mov ax, print_buffer
        push ax
        mov ax, 5
        push ax
        call print_string

        pop dx
        pop bx
        pop ax
        pop bp
        ret 8

; Draw a 12 by 24 sprite, or restore the background through its silhouette.
; Push x, y, attribute (unused in graphics mode), and sprite address.
draw_object:
        push bp
        mov bp, sp
        push ax
        push bx
        push cx
        push dx
        push si
        push di

        mov cx, [bp+10]         ; convert the collision grid to pixels
        shl cx, 1
        shl cx, 1
        mov dx, [bp+8]
        shl dx, 1
        shl dx, 1
        shl dx, 1
        mov si, [bp+4]
        mov ax, si
        add ax, 288             ; 12 pixels times 24 rows
        mov [sprite_limit], ax
        xor bx, bx
        cld
sprite_row:
        mov ax, dx
        shr ax, 1
        mov di, 160
        push dx
        mul di
        pop dx
        add ax, [background_ptr]
        mov di, ax              ; first background pixel in this row
        mov bp, 12
sprite_pixel:
        lodsb
        cmp al, 255             ; transparent sprite pixel
        je sprite_skip
        cmp byte [erase_sprites], 0
        je sprite_plot
        push cx
        shr cx, 1
        add di, cx
        mov al, [di]
        sub di, cx
        pop cx
sprite_plot:
        mov ah, 0x0c
        int 0x10
sprite_skip:
        inc cx
        dec bp
        jnz sprite_pixel
        sub cx, 12
        inc dx
        mov ax, si
        ; The sprite starts at a fixed address and occupies 288 bytes.
        cmp ax, [sprite_limit]
        jb sprite_row

        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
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
        mov ax, 4               ; number of text lines to draw
        push ax
        call print_text_table

        mov ax, 6
        push ax
        mov ax, 0
        push ax
        mov ax, 0x0f            ; bright white on black
        push ax
        push word [time_left]
        call print_time

        mov ax, 34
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


; Erase the old positions and draw the current objects and bucket.
; Parameters: none.
draw_playfield:
        push ax
        push cx
        push si
        push di
        push es

        cmp byte [field_drawn], 0
        je paint_current_field
        mov byte [erase_sprites], 1
        mov si, previous_objects
        call draw_falling_objects
        mov si, previous_bucket
        call draw_field_bucket

paint_current_field:
        mov byte [erase_sprites], 0
        mov si, falling_objects
        call draw_falling_objects
        mov si, game_bucket
        call draw_field_bucket

        ; Save positions so the next frame can restore the underlying art.
        mov ax, ds
        mov es, ax
        mov si, falling_objects
        mov di, previous_objects
        mov cx, 24
        cld
        rep movsw
        mov ax, [game_bucket]
        mov [previous_bucket], ax
        mov byte [field_drawn], 1

        pop es
        pop di
        pop si
        pop cx
        pop ax
        ret

; Draw the visible objects from the four records at si.
draw_falling_objects:
        push cx
        push si
        mov cx, 4
next_visible_object:
        cmp word [si+2], 2
        jl skip_hidden_object
        call draw_field_bucket
skip_hidden_object:
        add si, 12
        loop next_visible_object
        pop si
        pop cx
        ret

; Draw the sprite described by the first four words at si.
draw_field_bucket:
        push word [si]
        push word [si+2]
        push word [si+4]
        push word [si+6]
        call draw_object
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
        mov byte [field_drawn], 0
        mov byte [erase_sprites], 0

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
        mov ax, resume_text
        push ax
        mov ax, 1
        push ax
        call print_text_table
        call draw_hud
pause_update_done:
        pop ax
        ret

; Run the game until time expires or the bucket catches a bomb.
; Parameters: none.
play_round:
        push ax
        push si
        mov si, field_background
        call paint_background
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
        pop si
        pop ax
        ret


; Wait for Enter and blink the prompt using the game timer.
; Parameters: none.
wait_for_enter:
        push ax
        push bx
        call install_game_interrupts
        mov bh, 0              ; the prompt is visible when the menu opens
check_start_key:
        mov ah, 1
        int 0x16
        jz update_start_prompt
        mov ah, 0
        int 0x16
        cmp al, 13
        je start_key_ready
update_start_prompt:
        mov al, [timer_ticks]
        and al, 8              ; toggle approximately twice a second
        cmp al, bh
        je check_start_key
        mov bh, al
        mov ax, start_prompt
        cmp bh, 0
        je paint_start_prompt
        mov ax, blank_prompt
paint_start_prompt:
        mov [start_button+6], ax
        mov ax, start_button
        push ax
        mov ax, 1
        push ax
        call print_text_table
        jmp check_start_key
start_key_ready:
        call restore_game_interrupts
        pop bx
        pop ax
        ret

; Draw the title, controls, and start prompt.
show_start_screen:
        push ax
        push si
        mov si, menu_background
        call paint_background

        mov ax, start_text
        push ax
        mov ax, 4               ; number of text lines to draw
        push ax
        call print_text_table

        mov ax, start_sprites
        push ax
        mov ax, 4               ; number of sprites to draw
        push ax
        call draw_sprite_table

        mov ax, start_button
        push ax
        mov ax, 1
        push ax
        call print_text_table

        pop si
        pop ax
        ret

; Draw the game over message, final score, and exit prompt.
show_end_screen:
        push ax
        push si
        mov si, menu_background
        call paint_background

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

        mov ax, 19
        push ax
        mov ax, 14
        push ax
        mov ax, 0x0e            ; bright yellow on black
        push ax
        push word [score]
        call print_number

        pop si
        pop ax
        ret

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
        mov dx, art_error
        mov ah, 9
        int 0x21
        mov ax, 0x4c01
        int 0x21

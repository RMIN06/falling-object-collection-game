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
        cmp word [game_bucket], 74 ; last position that fits a 24-pixel sprite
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
        cmp ax, 14              ; 20 four-pixel columns minus the sprite width
        jbe respawn_column
        sub ax, 15              ; wrap through the 15 legal positions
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

; Catch a sprite when its 24 by 24 area overlaps the bucket.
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
        add ax, 5               ; rightmost column of the object
        cmp ax, [game_bucket]
        jb skip_catch
        mov ax, [game_bucket]
        add ax, 5               ; rightmost column of the bucket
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

        mov word [game_bucket], 37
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
        mov si, field_file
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

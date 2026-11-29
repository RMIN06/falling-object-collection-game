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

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

; Draw the title, controls, and start prompt.
show_start_screen:
        push ax
        push si
        mov si, menu_file
        call paint_background

        mov byte [title_scale], 1
        mov ax, title_text
        push ax
        mov ax, 1
        push ax
        call print_text_table
        mov byte [title_scale], 0

        mov ax, start_text
        push ax
        mov ax, 6               ; three controls and three credit lines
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
        mov si, menu_file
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

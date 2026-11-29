; Load the converted sprites and font.
; Parameters: none. Carry is set if the file is missing or incomplete.
load_art:
        push cx
        push dx
        push si
        mov si, art_filename
        mov dx, coin_small
        mov cx, 3640
        call read_art_file
        pop si
        pop dx
        pop cx
        ret

; Read an artwork file and check its expected size.
; Input: si points to the filename, dx to the buffer, cx to its size.
read_art_file:
        push ax
        push bx
        push cx
        push dx
        mov ax, 0x3d00          ; read-only open
        push dx
        mov dx, si
        int 0x21
        pop dx
        jc art_load_done
        mov bx, ax
        mov ah, 0x3f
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

; Draw the packed 320 by 200 background with two pixels per source byte.
; Input: si points to the background's DOS filename.
paint_background:
        push ax
        push bx
        push cx
        push dx
        push si
        mov cx, 32000
        mov dx, background_pixels
        call read_art_file
        jnc background_loaded
        jmp missing_art
background_loaded:
        mov si, background_pixels
        xor bx, bx              ; BIOS video page zero
        xor dx, dx
        cld
background_row:
        xor cx, cx
background_pixel_pair:
        lodsb
        mov bl, al
        shr al, 1
        shr al, 1
        shr al, 1
        shr al, 1
        mov ah, 0x0c
        int 0x10
        inc cx
        mov al, bl
        and al, 15
        int 0x10
        inc cx
        cmp cx, 320
        jb background_pixel_pair
        inc dx
        cmp dx, 200
        jb background_row
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        ret

; Draw an 8 by 8 font glyph, doubled when title_scale is set.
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
        cmp byte [title_scale], 0
        je glyph_skip
        inc cx
        int 0x10
        inc dx
        int 0x10
        dec cx
        int 0x10
        dec dx
glyph_skip:
        pop ax
        inc cx
        cmp byte [title_scale], 0
        je glyph_column_done
        inc cx
glyph_column_done:
        dec di
        jnz glyph_pixel
        sub cx, 8
        inc dx
        cmp byte [title_scale], 0
        je glyph_row_done
        sub cx, 8
        inc dx
glyph_row_done:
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
        cmp byte [title_scale], 0
        je string_character_done
        add cx, 8
string_character_done:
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

; Draw a 24 by 24 sprite, or restore the background through its silhouette.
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
        add ax, 576             ; 24 pixels times 24 rows
        mov [sprite_limit], ax
        xor bx, bx
        cld
sprite_row:
        mov ax, dx
        mov di, 160
        push dx
        mul di
        pop dx
        add ax, background_pixels
        mov di, ax              ; first background pixel in this row
        mov bp, 24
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
        test cx, 1
        jnz restore_low_pixel
        shr al, 1
        shr al, 1
        shr al, 1
        shr al, 1
restore_low_pixel:
        and al, 15
sprite_plot:
        mov ah, 0x0c
        int 0x10
sprite_skip:
        inc cx
        dec bp
        jnz sprite_pixel
        sub cx, 24
        inc dx
        mov ax, si
        ; The sprite starts at a fixed address and occupies 576 bytes.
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
        mov ax, [game_bucket]
        cmp ax, [previous_bucket]
        je paint_current_field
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
        push ax
        push bx
        push cx
        push si
        mov cx, 4
        mov bx, falling_objects
next_visible_object:
        cmp word [si+2], 2
        jl skip_hidden_object
        cmp byte [erase_sprites], 0
        je draw_visible_object
        ; Only erase positions that changed. Unchanged sprites can stay on screen.
        mov ax, [si]
        cmp ax, [bx]
        jne draw_visible_object
        mov ax, [si+2]
        cmp ax, [bx+2]
        je skip_hidden_object
draw_visible_object:
        call draw_field_bucket
skip_hidden_object:
        add si, 12
        add bx, 12
        loop next_visible_object
        pop si
        pop cx
        pop bx
        pop ax
        ret

; Draw the sprite described by the first four words at si.
draw_field_bucket:
        push word [si]
        push word [si+2]
        push word [si+4]
        push word [si+6]
        call draw_object
        ret

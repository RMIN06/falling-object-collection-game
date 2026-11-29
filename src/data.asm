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
credit_intro: db '   Made with Love and Passion by    '
credit_first: db '        Muhammad Ibrahim and        '
credit_second: db '       Muhammad Hassaan Sajid       '
title_scale: db 0
game_over_title: db 'GAME OVER'
final_score_label: db 'FINAL SCORE'
exit_prompt: db 'ENT', 'ER: PLAY AGAIN   ESC: EXIT'
art_filename: db 'COINART.DAT', 0
art_error: db 'Copy COINART.DAT, MENU.DAT and FIELD.DAT beside GAME.COM.', 13, 10, '$'
menu_file: db 'MENU.DAT', 0
field_file: db 'FIELD.DAT', 0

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
        dw 9, 13, 0x0f, movement_help, 22
        dw 9, 15, 0x0e, points_help, 23
        dw 8, 17, 0x0a, bomb_help, 26
        dw 2, 21, 0x07, credit_intro, 36
        dw 2, 22, 0x0f, credit_first, 36
        dw 2, 23, 0x0f, credit_second, 36
title_text:
        dw 10, 5, 0x0e, game_title, 10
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
        dw 37, 22, 0x0a, bucket

end_bomb:
        dw 37, 8, 0x4f, bomb


previous_objects: times 24 dw 0
previous_bucket: dw 37, 22, 0, bucket
field_drawn: db 0
erase_sprites: db 0
sprite_limit: dw 0
print_buffer: times 5 db 0

; Match the order and sizes written by tools/build_art.py.
background_pixels: times 32000 db 0
coin_small: times 576 db 0
coin_gold:  times 576 db 0
diamond:    times 576 db 0
bomb:       times 576 db 0
bucket:     times 576 db 0
art_font:   times 760 db 0

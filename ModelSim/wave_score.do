onerror {resume}
add wave -noupdate -label point_p -radix binary /tb_tennis_score/point_p
add wave -noupdate -label point_o -radix binary /tb_tennis_score/point_o
add wave -noupdate -divider score
add wave -noupdate -label pts_p -radix unsigned /tb_tennis_score/pts_p
add wave -noupdate -label pts_o -radix unsigned /tb_tennis_score/pts_o
add wave -noupdate -label games_p -radix unsigned /tb_tennis_score/games_p
add wave -noupdate -label games_o -radix unsigned /tb_tennis_score/games_o
add wave -noupdate -label sets_p -radix unsigned /tb_tennis_score/sets_p
add wave -noupdate -label sets_o -radix unsigned /tb_tennis_score/sets_o
add wave -noupdate -divider flags
add wave -noupdate -label deuce -radix binary /tb_tennis_score/deuce
add wave -noupdate -label adv_p -radix binary /tb_tennis_score/adv_p
add wave -noupdate -label adv_o -radix binary /tb_tennis_score/adv_o
add wave -noupdate -label tiebreak -radix binary /tb_tennis_score/tiebreak
add wave -noupdate -label server_p -radix binary /tb_tennis_score/server_p
add wave -noupdate -label match_over -radix binary /tb_tennis_score/match_over
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 160
configure wave -valuecolwidth 60
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -timelineunits ns
update

onerror {resume}
add wave -noupdate -divider inputs
add wave -noupdate -label start -radix binary /tb_game_fsm/start
add wave -noupdate -label pause_toggle -radix binary /tb_game_fsm/pause_toggle
add wave -noupdate -label stop -radix binary /tb_game_fsm/stop
add wave -noupdate -label swing -radix binary /tb_game_fsm/swing
add wave -noupdate -label miss_next -radix binary /tb_game_fsm/miss_next
add wave -noupdate -divider fsm
add wave -noupdate -label state -radix unsigned /tb_game_fsm/state
add wave -noupdate -label launch -radix binary /tb_game_fsm/launch
add wave -noupdate -label serve -radix binary /tb_game_fsm/serve
add wave -noupdate -label to_opp -radix binary /tb_game_fsm/to_opp
add wave -noupdate -label ball_dir -radix unsigned /tb_game_fsm/ball_dir
add wave -noupdate -label point_p -radix binary /tb_game_fsm/point_p
add wave -noupdate -label point_o -radix binary /tb_game_fsm/point_o
add wave -noupdate -label hit_snd -radix binary /tb_game_fsm/hit_snd
add wave -noupdate -label miss_snd -radix binary /tb_game_fsm/miss_snd
add wave -noupdate -divider ball
add wave -noupdate -label ball_x -radix unsigned /tb_game_fsm/ball_x
add wave -noupdate -label ball_y -radix unsigned /tb_game_fsm/ball_y
add wave -noupdate -label ball_at_player -radix binary /tb_game_fsm/ball_at_player
add wave -noupdate -label ball_at_opp -radix binary /tb_game_fsm/ball_at_opp
add wave -noupdate -label opp_hit -radix binary /tb_game_fsm/opp_hit
add wave -noupdate -label opp_miss -radix binary /tb_game_fsm/opp_miss
add wave -noupdate -divider hit_window
add wave -noupdate -label hw_start -radix binary /tb_game_fsm/hw_start
add wave -noupdate -label hw_active -radix binary /tb_game_fsm/hw_active
add wave -noupdate -label in_window -radix binary /tb_game_fsm/in_window
add wave -noupdate -label cnt -radix unsigned /tb_game_fsm/hw/cnt
add wave -noupdate -label hw_hit -radix binary /tb_game_fsm/hw_hit
add wave -noupdate -label hw_miss -radix binary /tb_game_fsm/hw_miss
add wave -noupdate -label zone -radix unsigned /tb_game_fsm/hw_zone
add wave -noupdate -divider score
add wave -noupdate -label pts_p -radix unsigned /tb_game_fsm/sc/pts_p
add wave -noupdate -label pts_o -radix unsigned /tb_game_fsm/sc/pts_o
add wave -noupdate -label server_p -radix binary /tb_game_fsm/server_p
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 160
configure wave -valuecolwidth 60
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -timelineunits ns
update

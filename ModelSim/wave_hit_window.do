onerror {resume}
add wave -noupdate -label tick -radix binary /tb_hit_window/tick
add wave -noupdate -label start -radix binary /tb_hit_window/start
add wave -noupdate -label swing -radix binary /tb_hit_window/swing
add wave -noupdate -divider hit_window
add wave -noupdate -label cnt -radix unsigned /tb_hit_window/dut/cnt
add wave -noupdate -label active -radix binary /tb_hit_window/active
add wave -noupdate -label in_window -radix binary /tb_hit_window/in_window
add wave -noupdate -label hit -radix binary /tb_hit_window/hit
add wave -noupdate -label miss -radix binary /tb_hit_window/miss
add wave -noupdate -label zone -radix unsigned /tb_hit_window/zone
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 160
configure wave -valuecolwidth 60
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -timelineunits ns
update

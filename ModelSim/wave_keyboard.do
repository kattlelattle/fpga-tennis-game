onerror {resume}
add wave -noupdate -label ps2_clk -radix binary /tb_keyboard/ps2_clk
add wave -noupdate -label ps2_dat -radix binary /tb_keyboard/ps2_dat
add wave -noupdate -divider receiver
add wave -noupdate -label data -radix hexadecimal /tb_keyboard/dut/data
add wave -noupdate -label key_valid -radix binary /tb_keyboard/key_valid
add wave -noupdate -divider decoder
add wave -noupdate -label swing -radix binary /tb_keyboard/swing
add wave -noupdate -label start -radix binary /tb_keyboard/start
add wave -noupdate -label pause_toggle -radix binary /tb_keyboard/pause_toggle
add wave -noupdate -label stop -radix binary /tb_keyboard/stop
add wave -noupdate -label n_swing -radix unsigned /tb_keyboard/n_swing
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 160
configure wave -valuecolwidth 60
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -timelineunits ns
update

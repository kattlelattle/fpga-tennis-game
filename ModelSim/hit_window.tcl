# stop any simulation that is currently running
quit -sim

# create the default "work" library
vlib work;

# compile the design files in the parent folder
vlog ../*.v
# compile the testbench
vlog tb_hit_window.v
# start the simulator, same libraries as the labs
vsim work.tb_hit_window -Lf 220model -Lf altera_mf_ver -Lf verilog
# show the waveforms from the wave file
do wave_hit_window.do
# run until the testbench stops itself
run -all
wave zoom full

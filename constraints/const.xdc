## Basys 3 constraints for topProcessor

## 100 MHz board clock
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## 1 MHz processor clock made by ClockDivider (100 MHz / 100)
create_generated_clock -name cpu_clk -source [get_ports clk] -divide_by 100 [get_pins clk_div_inst/clk_out_reg/Q]

## Reset = BTNC (center button)
set_property PACKAGE_PIN U18 [get_ports rst]
set_property IOSTANDARD LVCMOS33 [get_ports rst]

## BTNU = memory-mapped button, read with lw at 0x300 (Task 1 FSM reset)
set_property PACKAGE_PIN T18 [get_ports btnU]
set_property IOSTANDARD LVCMOS33 [get_ports btnU]

## Switches SW0-SW15
set_property PACKAGE_PIN V17 [get_ports {switches[0]}]
set_property PACKAGE_PIN V16 [get_ports {switches[1]}]
set_property PACKAGE_PIN W16 [get_ports {switches[2]}]
set_property PACKAGE_PIN W17 [get_ports {switches[3]}]
set_property PACKAGE_PIN W15 [get_ports {switches[4]}]
set_property PACKAGE_PIN V15 [get_ports {switches[5]}]
set_property PACKAGE_PIN W14 [get_ports {switches[6]}]
set_property PACKAGE_PIN W13 [get_ports {switches[7]}]
set_property PACKAGE_PIN V2  [get_ports {switches[8]}]
set_property PACKAGE_PIN T3  [get_ports {switches[9]}]
set_property PACKAGE_PIN T2  [get_ports {switches[10]}]
set_property PACKAGE_PIN R3  [get_ports {switches[11]}]
set_property PACKAGE_PIN W2  [get_ports {switches[12]}]
set_property PACKAGE_PIN U1  [get_ports {switches[13]}]
set_property PACKAGE_PIN T1  [get_ports {switches[14]}]
set_property PACKAGE_PIN R2  [get_ports {switches[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {switches[*]}]

## LEDs LD0-LD15
set_property PACKAGE_PIN U16 [get_ports {LEDs[0]}]
set_property PACKAGE_PIN E19 [get_ports {LEDs[1]}]
set_property PACKAGE_PIN U19 [get_ports {LEDs[2]}]
set_property PACKAGE_PIN V19 [get_ports {LEDs[3]}]
set_property PACKAGE_PIN W18 [get_ports {LEDs[4]}]
set_property PACKAGE_PIN U15 [get_ports {LEDs[5]}]
set_property PACKAGE_PIN U14 [get_ports {LEDs[6]}]
set_property PACKAGE_PIN V14 [get_ports {LEDs[7]}]
set_property PACKAGE_PIN V13 [get_ports {LEDs[8]}]
set_property PACKAGE_PIN V3  [get_ports {LEDs[9]}]
set_property PACKAGE_PIN W3  [get_ports {LEDs[10]}]
set_property PACKAGE_PIN U3  [get_ports {LEDs[11]}]
set_property PACKAGE_PIN P3  [get_ports {LEDs[12]}]
set_property PACKAGE_PIN N3  [get_ports {LEDs[13]}]
set_property PACKAGE_PIN P1  [get_ports {LEDs[14]}]
set_property PACKAGE_PIN L1  [get_ports {LEDs[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LEDs[*]}]

## Configuration bank voltage
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

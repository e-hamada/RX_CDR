## Nexys Video + FMC RX CDR test

## 100 MHz system clock
set_property -dict { PACKAGE_PIN R4 IOSTANDARD LVCMOS33 } [get_ports sysclk]
create_clock -period 10.000 -name sysclk [get_ports sysclk]

## CPU_RESET button (active low)
set_property -dict { PACKAGE_PIN G4 IOSTANDARD LVCMOS15 } [get_ports cpu_resetn]

## FMC GBTCLK0_M2C -> MGTREFCLK1_216 (105.6 MHz)
set_property PACKAGE_PIN F10 [get_ports refclk_p]
set_property PACKAGE_PIN E10 [get_ports refclk_n]
create_clock -period 9.470 -name gtrefclk [get_ports refclk_p]

## FMC DP0_M2C -> MGTPRX3_216 (GTPE2_CHANNEL_X0Y7)
set_property PACKAGE_PIN D9 [get_ports rxp]
set_property PACKAGE_PIN C9 [get_ports rxn]
set_property LOC GTPE2_CHANNEL_X0Y7 [get_cells -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i}]

## 10 MHz recovered clock output -> Pmod JA1
set_property -dict { PACKAGE_PIN AB22 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12 } [get_ports clk10_out]

## LEDs (bank 13, VCC2V5)
set_property -dict { PACKAGE_PIN T14 IOSTANDARD LVCMOS25 } [get_ports {led[0]}]
set_property -dict { PACKAGE_PIN T15 IOSTANDARD LVCMOS25 } [get_ports {led[1]}]
set_property -dict { PACKAGE_PIN T16 IOSTANDARD LVCMOS25 } [get_ports {led[2]}]
set_property -dict { PACKAGE_PIN U16 IOSTANDARD LVCMOS25 } [get_ports {led[3]}]
set_property -dict { PACKAGE_PIN V15 IOSTANDARD LVCMOS25 } [get_ports {led[4]}]
set_property -dict { PACKAGE_PIN W16 IOSTANDARD LVCMOS25 } [get_ports {led[5]}]
set_property -dict { PACKAGE_PIN W15 IOSTANDARD LVCMOS25 } [get_ports {led[6]}]
set_property -dict { PACKAGE_PIN Y13 IOSTANDARD LVCMOS25 } [get_ports {led[7]}]

## Clock domain crossings: all are synchronized or quasi-static
set_clock_groups -asynchronous \
    -group [get_clocks -include_generated_clocks sysclk] \
    -group [get_clocks -include_generated_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i/RXOUTCLK}]] \
    -group [get_clocks -include_generated_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i/TXOUTCLK}]] \
    -group [get_clocks -include_generated_clocks gtrefclk]

set_false_path -to [get_ports {led[*]}]
set_false_path -from [get_ports cpu_resetn]

## Bitstream
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

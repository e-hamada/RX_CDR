## Nexys Video + FMC RX CDR test

## 100 MHz system clock
set_property -dict {PACKAGE_PIN R4 IOSTANDARD LVCMOS33} [get_ports osc]
create_clock -period 10.000 -name osc [get_ports osc]

## CPU_RESET button (active low)
set_property -dict {PACKAGE_PIN G4 IOSTANDARD LVCMOS15} [get_ports cpu_resetn]

## FMC GBTCLK0_M2C -> MGTREFCLK1_216 (105.6 MHz)
set_property PACKAGE_PIN F10 [get_ports refclk_p]
set_property PACKAGE_PIN E10 [get_ports refclk_n]
create_clock -period 9.470 -name gtrefclk [get_ports refclk_p]

## FMC DP0_M2C -> MGTPRX3_216 (GTPE2_CHANNEL_X0Y7)
set_property PACKAGE_PIN C9 [get_ports rxn]
set_property PACKAGE_PIN D9 [get_ports rxp]
set_property LOC GTPE2_CHANNEL_X0Y7 [get_cells -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i}]

## 10 MHz recovered clock output -> Pmod JA1
set_property -dict {PACKAGE_PIN AB22 IOSTANDARD LVCMOS33 SLEW FAST DRIVE 12} [get_ports clk10_out]

## Trigger input <- Pmod JB1
set_property -dict {PACKAGE_PIN V9 IOSTANDARD LVCMOS33} [get_ports Trigger]

## LEDs (bank 13, VCC2V5)
set_property -dict {PACKAGE_PIN T14 IOSTANDARD LVCMOS25} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN T15 IOSTANDARD LVCMOS25} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN T16 IOSTANDARD LVCMOS25} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN U16 IOSTANDARD LVCMOS25} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN V15 IOSTANDARD LVCMOS25} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN W16 IOSTANDARD LVCMOS25} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN W15 IOSTANDARD LVCMOS25} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN Y13 IOSTANDARD LVCMOS25} [get_ports {led[7]}]

## Clock domain crossings: all are synchronized or quasi-static
set_clock_groups -asynchronous -group [get_clocks -include_generated_clocks osc] -group [get_clocks -include_generated_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i/RXOUTCLK}]] -group [get_clocks -include_generated_clocks -of_objects [get_pins -hierarchical -filter {NAME =~ *gt0_gtp_rx_i*gtpe2_i/TXOUTCLK}]] -group [get_clocks -include_generated_clocks gtrefclk]

set_false_path -to [get_ports {led[*]}]
set_false_path -from [get_ports cpu_resetn]
set_false_path -from [get_ports Trigger]

#SiTCP
set_property PACKAGE_PIN AB16 [get_ports {ETH_RXD[0]}]
set_property PACKAGE_PIN AA15 [get_ports {ETH_RXD[1]}]
set_property PACKAGE_PIN AB15 [get_ports {ETH_RXD[2]}]
set_property PACKAGE_PIN AB11 [get_ports {ETH_RXD[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_RXD[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_RXD[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_RXD[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_RXD[0]}]
set_property PACKAGE_PIN Y12 [get_ports {ETH_TXD[0]}]
set_property PACKAGE_PIN W12 [get_ports {ETH_TXD[1]}]
set_property PACKAGE_PIN W11 [get_ports {ETH_TXD[2]}]
set_property PACKAGE_PIN Y11 [get_ports {ETH_TXD[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_TXD[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_TXD[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_TXD[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {ETH_TXD[0]}]
set_property PACKAGE_PIN AA14 [get_ports ETH_GTXCLK]
set_property PACKAGE_PIN AA16 [get_ports ETH_MDC]
set_property PACKAGE_PIN Y16 [get_ports ETH_MDIO]
set_property PACKAGE_PIN U7 [get_ports ETH_RST]
set_property PACKAGE_PIN V13 [get_ports ETH_RXCLK]
set_property PACKAGE_PIN W10 [get_ports ETH_RXDV]
set_property PACKAGE_PIN V10 [get_ports ETH_TXEN]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_GTXCLK]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_MDC]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_MDIO]
set_property IOSTANDARD LVCMOS33 [get_ports ETH_RST]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_RXCLK]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_RXDV]
set_property IOSTANDARD LVCMOS25 [get_ports ETH_TXEN]

##SiTCP############################################################################################
create_clock -period 8.000 -name ETH_RXCLK -waveform {0.000 4.000} [get_ports ETH_RXCLK]
set_false_path -through [get_nets Network/SiTCP/SiTCP/SiTCP_INT/SiTCP_INT_REG/reg*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/BBT_SiTCP_RST/resetReq*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_TXBUF/memRdReq*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_TXBUF/orRdAct*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_TXBUF/dlyBank0LastWrAddr*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_TXBUF/dlyBank1LastWrAddr*]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_TXBUF/muxEndTgl]
set_false_path -through [get_nets Network/SiTCP/SiTCP/GMII/GMII_RXBUF/cmpWrAddr*]
set_false_path -from [get_cells * -hierarchical -filter {NAME =~ Network/SiTCP/SiTCP/SiTCP_INT/SiTCP_INT_REG/regX1*}]
set_false_path -from [get_cells * -hierarchical -filter {NAME =~ Network/SiTCP/SiTCP/BBT_SiTCP_RST/resetRe*}]
####################################################################################################



## Bitstream
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

set_false_path -from [get_clocks ETH_RXCLK] -to [get_clocks -of_objects [get_pins Network/Ethernet_TX_CLK/inst/mmcm_adv_inst/CLKOUT0]]
set_property C_CLK_INPUT_FREQ_HZ 100000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
connect_debug_port dbg_hub/clk [get_nets osc_bufg]

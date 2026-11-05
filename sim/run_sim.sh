#!/bin/bash
# Run RX CDR simulations with Vivado xsim.
#
#   sim/run_sim.sh            # all tests
#   sim/run_sim.sh gearbox    # gearbox unit test only
#   sim/run_sim.sh top [PPM] [SWAP_PN] [SCR_ORDER] [HDR_SEL]   # one system test, e.g. "top 200 0 0 2"
#
# Environment: VIVADO_BIN (default: /home/hamada/Vivado/2025.1/Vivado/bin)
set -e
VIVADO_BIN=${VIVADO_BIN:-/home/hamada/Vivado/2025.1/Vivado/bin}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$ROOT/sim/work
mkdir -p "$WORK"
cd "$WORK"

GLBL=$VIVADO_BIN/../data/verilog/src/glbl.v

run_gearbox() {
    echo "=== gearbox unit test ==="
    "$VIVADO_BIN/xvlog" -nolog "$ROOT/sim/tb_gearbox.v" "$ROOT/src/gearbox_20to66.v" > xvlog_gb.log
    "$VIVADO_BIN/xelab" -nolog tb_gearbox -s tb_gearbox > xelab_gb.log
    "$VIVADO_BIN/xsim" -nolog tb_gearbox -R | grep -E "outputs|TEST"
}

compile_top() {
    "$VIVADO_BIN/xvlog" -nolog \
        "$ROOT/src/gearbox_20to66.v" \
        "$ROOT/src/block_lock_66.v" \
        "$ROOT/src/descrambler_64.v" \
        "$ROOT/src/Counter.v" \
        "$ROOT/src/EventDataGenerator.v" \
        "$ROOT/src/rx_cdr_top.v" \
        "$ROOT/sim/network_stub.v" \
        "$ROOT/sim/gtp_rx_bfm.v" \
        "$ROOT/ip/vio_ctrl/sim/vio_ctrl.v" \
        "$ROOT/ip/ila_rx/sim/ila_rx.v" \
        "$ROOT/ip/clk_wiz_SYSCLK/clk_wiz_SYSCLK_clk_wiz.v" \
        "$ROOT/ip/clk_wiz_SYSCLK/clk_wiz_SYSCLK.v" \
        "$ROOT/ip/FIFO_rxclk_to_SYSCLK/FIFO_rxclk_to_SYSCLK_sim_netlist.v" \
        "$ROOT/ip/Data_FIFO/Data_FIFO_sim_netlist.v" \
        "$ROOT/ip/DATA_FIFO_SiTCP/DATA_FIFO_SiTCP_sim_netlist.v" \
        "$ROOT/sim/tb_rx_cdr_top.v" \
        "$GLBL" > xvlog_top.log
}

run_top() {
    local ppm=${1:-0.0} swap=${2:-0} order=${3:-0} hsel=${4:-0}
    local snap="tb_top_p${ppm//[.-]/_}_s${swap}_o${order}_h${hsel}"
    echo "=== system test: PPM=$ppm SWAP_PN=$swap SCR_ORDER=$order HDR_SEL=$hsel ==="
    "$VIVADO_BIN/xelab" -nolog -L unisims_ver --timescale 1ps/1fs \
        -generic_top "PPM=$ppm" -generic_top "SWAP_PN=$swap" -generic_top "SCR_ORDER=$order" \
        -generic_top "HDR_SEL=$hsel" \
        tb_rx_cdr_top glbl -s "$snap" > "xelab_$snap.log"
    "$VIVADO_BIN/xsim" -nolog "$snap" -R | grep -E "^\[|TEST|FAIL"
}

case "${1:-all}" in
    gearbox) run_gearbox ;;
    top)     compile_top; run_top "${2:-0.0}" "${3:-0}" "${4:-0}" "${5:-0}" ;;
    all)
        run_gearbox
        compile_top
        run_top 0.0   0 0
        run_top 200.0 0 0
        run_top 0.0   1 0
        run_top 0.0   0 1
        run_top 0.0   0 0 1
        run_top 0.0   0 0 2
        ;;
    *) echo "usage: $0 [all|gearbox|top [PPM] [SWAP_PN] [SCR_ORDER] [HDR_SEL]]"; exit 1 ;;
esac

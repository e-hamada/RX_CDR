#!/bin/bash
# Run RX CDR simulations with Vivado xsim.
#
#   sim/run_sim.sh            # all tests
#   sim/run_sim.sh gearbox    # gearbox unit test only
#   sim/run_sim.sh top [PPM] [SWAP_PN] [SCR_ORDER]   # one system test, e.g. "top 200 0 0"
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
        "$ROOT/src/rx_cdr_top.v" \
        "$ROOT/sim/gtp_rx_bfm.v" \
        "$ROOT/ip/vio_ctrl/sim/vio_ctrl.v" \
        "$ROOT/ip/ila_rx/sim/ila_rx.v" \
        "$ROOT/sim/tb_rx_cdr_top.v" \
        "$GLBL" > xvlog_top.log
}

run_top() {
    local ppm=${1:-0.0} swap=${2:-0} order=${3:-0}
    local snap="tb_top_p${ppm//[.-]/_}_s${swap}_o${order}"
    echo "=== system test: PPM=$ppm SWAP_PN=$swap SCR_ORDER=$order ==="
    "$VIVADO_BIN/xelab" -nolog -L unisims_ver --timescale 1ps/1fs \
        -generic_top "PPM=$ppm" -generic_top "SWAP_PN=$swap" -generic_top "SCR_ORDER=$order" \
        tb_rx_cdr_top glbl -s "$snap" > "xelab_$snap.log"
    "$VIVADO_BIN/xsim" -nolog "$snap" -R | grep -E "^\[|TEST|FAIL"
}

case "${1:-all}" in
    gearbox) run_gearbox ;;
    top)     compile_top; run_top "${2:-0.0}" "${3:-0}" "${4:-0}" ;;
    all)
        run_gearbox
        compile_top
        run_top 0.0   0 0
        run_top 200.0 0 0
        run_top 0.0   1 0
        run_top 0.0   0 1
        ;;
    *) echo "usage: $0 [all|gearbox|top [PPM] [SWAP_PN] [SCR_ORDER]]"; exit 1 ;;
esac

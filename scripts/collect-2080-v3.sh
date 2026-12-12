#!/bin/bash
# v3: portable BusyBox timeout and separated MATS arguments.
# Reads NVMT settings; MATS writes test patterns to two 10 MB VRAM windows.
# No firmware flash, timing/voltage changes, or forced training.
set -u
export LC_ALL=C
NVMT_DIR=/home/nvmt_2020aug
MATS_BIN=/home/455.204/mats
if [ "$(id -u)" != 0 ]; then echo 'Run as root on the diagnostic USB.'; exit 1; fi
for tool in timeout lspci awk tr mktemp tar; do
    if ! command -v "$tool" >/dev/null 2>&1; then echo "Missing tool: $tool"; exit 1; fi
done
if ! timeout -s TERM 2 sh -c 'exit 0'; then echo 'Unsupported timeout syntax; no tests run.'; exit 1; fi
if [ ! -x "$NVMT_DIR/nvmt" ] || [ ! -f "$NVMT_DIR/nvmt.fid" ]; then
    echo 'NVMT executable/config missing. No tests run.'; exit 1
fi
PCI_LIST=$(lspci -Dn)
if ! printf '%s\n' "$PCI_LIST" | awk '$1=="0000:02:00.0" && tolower($3)=="10de:1e87" {ok=1} END {exit !ok}'; then
    echo '2080 not found at 02:00.0. No tests run.'; lspci -nn; exit 1
fi
FID=$(tr -d ' \t\r\n' < "$NVMT_DIR/nvmt.fid")
case "$FID" in
    BUS=2DEV=0FUNC=0|BUS=2DEV=00FUNC=0) ;;
    *) echo 'nvmt.fid does not target 02:00.0. No tests run.'; cat "$NVMT_DIR/nvmt.fid"; exit 1 ;;
esac
OUT=$(mktemp -d "/home/2080-diag-v3-$(date +%Y%m%d-%H%M%S)-XXXXXX") || exit 1
printf 'Collector: v3\nStarted: %s\nTarget: 0000:02:00.0 / 10de:1e87\n' "$(date)" > "$OUT/session.txt"
printf 'Physical strap positions (S0/S1/S2): '
read -r NOTE
printf 'User strap note: %s\n' "$NOTE" >> "$OUT/session.txt"
lspci -nn > "$OUT/pci-devices.txt" 2>&1
cp "$NVMT_DIR/nvmt.fid" "$OUT/nvmt.fid"
run_nvmt() {
    local label=$1
    shift
    echo "Collecting NVMT $*"
    (cd "$NVMT_DIR" && timeout -s TERM 30 ./nvmt "$@") > "$OUT/$label.txt" 2>&1
    local rc=$?
    printf 'NVMT %s: exit %s (interpret output; nonzero alone is not a GPU failure)\n' "$label" "$rc" >> "$OUT/exit-status.txt"
}
run_nvmt vbios-info vbios
run_nvmt memory-settings mc
run_nvmt memory-timings ac
run_nvmt clock-before clk
run_nvmt training-before trainstatus
DISPLAY_COUNT=$(printf '%s\n' "$PCI_LIST" | awk '$2 ~ /^03[0-9a-fA-F][0-9a-fA-F]:$/ {n++} END {print n+0}')
run_mats() {
    local begin=$1 end=$2
    local dir="$OUT/mats-$begin-$end"
    mkdir "$dir"
    echo "MATS index 0: $begin to $end MB. Limit 180 seconds."
    (cd "$dir" && timeout -s TERM 180 "$MATS_BIN" -n 0 -b "$begin" -e "$end") > "$dir/console.txt" 2>&1
    local rc=$?
    printf 'MATS %s-%s MB: exit %s. Timeout/interruption is INCOMPLETE, not a memory verdict.\n' "$begin" "$end" "$rc" | tee -a "$OUT/exit-status.txt"
    return "$rc"
}
if [ "$DISPLAY_COUNT" = 1 ] && [ -x "$MATS_BIN" ]; then
    if run_mats 60 70; then
        run_mats 256 266
    else
        echo 'Second MATS window skipped: first did not return success.' | tee -a "$OUT/exit-status.txt"
    fi
else
    echo 'MATS skipped: multiple/no display GPUs or missing binary. Index not assumed.' | tee -a "$OUT/exit-status.txt"
fi
run_nvmt clock-after clk
run_nvmt training-after trainstatus
printf 'Finished: %s\n' "$(date)" >> "$OUT/session.txt"
dmesg | tail -n 250 > "$OUT/kernel-last250.txt" 2>&1
if tar -czf "$OUT.tar.gz" -C /home "${OUT##*/}"; then
    sync
    echo "Send this archive: $OUT.tar.gz"
else
    sync
    echo "Archive failed. Send the files in $OUT"
fi

#!/bin/bash
# RTX 2080 diagnostics: NVMT status reads and one short MATS VRAM read/write test.
# Does not flash firmware, force training, or alter timing/voltage registers.
set -u
export LC_ALL=C
NVMT_DIR=/home/nvmt_2020aug
MATS_BIN=/home/455.204/mats
EXPECTED_PCI=0000:02:00.0
if [ "$(id -u)" != 0 ]; then
    echo 'Run as root on the diagnostic USB.'; exit 1
fi
if [ ! -x "$NVMT_DIR/nvmt" ] || [ ! -f "$NVMT_DIR/nvmt.fid" ]; then
    echo "Missing executable $NVMT_DIR/nvmt or nvmt.fid. Stop and report this."; exit 1
fi
if ! command -v timeout >/dev/null || ! command -v lspci >/dev/null; then
    echo 'Required timeout or lspci utility missing. Stop and report this.'; exit 1
fi
# Validate the portable timeout form before collecting anything.
if ! timeout -s TERM 2 sh -c 'exit 0'; then
    echo 'timeout syntax check failed. No diagnostics run.'; exit 1
fi
PCI_LIST=$(lspci -Dn)
if ! printf '%s\n' "$PCI_LIST" | awk -v p="$EXPECTED_PCI" '$1==p && tolower($3)=="10de:1e87" {ok=1} END {exit !ok}'; then
    echo "RTX 2080 10de:1e87 not found at $EXPECTED_PCI. No tests run."
    lspci -nn; exit 1
fi
FID=$(tr -d ' \t\r\n' < "$NVMT_DIR/nvmt.fid")
case "$FID" in
    BUS=2DEV=0FUNC=0|BUS=2DEV=00FUNC=0) ;;
    *) echo 'nvmt.fid does not target 02:00.0. No tests run.'; cat "$NVMT_DIR/nvmt.fid"; exit 1 ;;
esac
STAMP=$(date +%Y%m%d-%H%M%S)
OUT=$(mktemp -d "/home/2080-diag-${STAMP}-XXXXXX") || exit 1
printf 'Collector: v2 (BusyBox-compatible)\nStarted: %s\nExpected GPU: %s\n' "$(date)" "$EXPECTED_PCI" > "$OUT/session.txt"
printf 'Physical strap setting (S0/S1/S2, or toward/away BIOS): '
read -r STRAP_NOTE
printf 'User strap note: %s\n' "$STRAP_NOTE" >> "$OUT/session.txt"
cp "$NVMT_DIR/nvmt.fid" "$OUT/nvmt.fid"
lspci -nn > "$OUT/pci-devices.txt" 2>&1
uname -a > "$OUT/linux-version.txt"
lsmod > "$OUT/loaded-modules.txt" 2>&1
run_nvmt() {
    LABEL=$1; shift
    echo "Reading NVMT $* ..."
    (
        cd "$NVMT_DIR" || exit 1
        timeout -s TERM 30 ./nvmt "$@"
    ) > "$OUT/$LABEL.txt" 2>&1
    STATUS=$?
    printf '%s: exit %s\n' "$LABEL" "$STATUS" | tee -a "$OUT/exit-status.txt"
}
run_nvmt vbios-info vbios
run_nvmt memory-settings mc
run_nvmt memory-timings ac
run_nvmt clock-before clk
run_nvmt training-before trainstatus
run_nvmt calibration calstatus
run_nvmt command-mapping cmdmap
DISPLAY_COUNT=$(printf '%s\n' "$PCI_LIST" | awk '$2 ~ /^03[0-9a-fA-F][0-9a-fA-F]:$/ {n++} END {print n+0}')
if [ "$DISPLAY_COUNT" = 1 ] && [ -x "$MATS_BIN" ]; then
    echo 'Running MATS on the sole display GPU: index 0, 60-70 MB (10 MB).'
    echo 'This writes test data to VRAM. Limit: 180 seconds; timeout is INCOMPLETE.'
    mkdir "$OUT/mats"
    (
        cd "$OUT/mats" || exit 1
        timeout -s TERM 180 "$MATS_BIN" -n 0 -b60 -e70
    ) > "$OUT/mats-console.txt" 2>&1
    STATUS=$?
    printf 'mats-60-70MB: exit %s (124/137/143 can indicate timeout/interruption; inspect console, not a memory-test verdict)\n' "$STATUS" | tee -a "$OUT/exit-status.txt"
else
    printf 'MATS skipped: display-device count=%s, or MATS binary unavailable. GPU index not assumed.\n' "$DISPLAY_COUNT" | tee -a "$OUT/exit-status.txt"
fi
run_nvmt clock-after clk
run_nvmt training-after trainstatus
printf 'Finished: %s\n' "$(date)" >> "$OUT/session.txt"
dmesg | tail -n 250 > "$OUT/kernel-last250.txt" 2>&1
ARCHIVE="$OUT.tar.gz"
if tar -czf "$ARCHIVE" -C /home "${OUT##*/}"; then
    sync
    echo "FINISHED. Send this archive: $ARCHIVE"
else
    sync
    echo "Archive failed; send the files in $OUT"
fi

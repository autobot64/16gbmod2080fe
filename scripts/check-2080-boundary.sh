#!/bin/bash
# Collect PCI aperture information and test small windows around 256 MB.
# MATS writes VRAM patterns; no PCI configuration/register/firmware writes.
set -u
export LC_ALL=C
if [ "$(id -u)" != 0 ]; then echo 'Run as root.'; exit 1; fi
if ! timeout -s TERM 2 sh -c 'exit 0'; then echo 'timeout check failed'; exit 1; fi
PCI_LIST=$(lspci -Dn)
if ! printf '%s\n' "$PCI_LIST" | awk '$1=="0000:02:00.0" && tolower($3)=="10de:1e87" {ok=1} END {exit !ok}'; then
 echo '2080 is not at expected 02:00.0; stopping.'; lspci -nn; exit 1
fi
COUNT=$(printf '%s\n' "$PCI_LIST" | awk '$2 ~ /^03[0-9a-fA-F][0-9a-fA-F]:$/ {n++} END {print n+0}')
if [ "$COUNT" != 1 ]; then echo 'Multiple/no display GPUs; MATS index not assumed. Stopping.'; exit 1; fi
if [ ! -x /home/455.204/mats ]; then echo 'MATS binary missing'; exit 1; fi
OUT=$(mktemp -d "/home/2080-boundary-$(date +%Y%m%d-%H%M%S)-XXXXXX") || exit 1
printf 'Started: %s\nKeep physical straps unchanged from preceding strap-6 run.\n' "$(date)" > "$OUT/session.txt"
lspci -nn > "$OUT/pci-devices.txt" 2>&1
lspci -vv -s 02:00.0 > "$OUT/pci-details.txt" 2>&1
cat /sys/bus/pci/devices/0000:02:00.0/resource > "$OUT/pci-resources.txt" 2>&1
for RANGE in '240 250' '250 256' '256 257'; do
 read -r START END <<< "$RANGE"
 DIR="$OUT/mats-$START-$END"
 mkdir "$DIR"
 echo "Testing $START to $END MB; time limit 120 seconds."
 (cd "$DIR" && timeout -s TERM 120 /home/455.204/mats -n 0 -b "$START" -e "$END") > "$DIR/console.txt" 2>&1
 RC=$?
 printf '%s-%s MB: exit %s; interpret report; timeout/interruption is incomplete.\n' "$START" "$END" "$RC" | tee -a "$OUT/exit-status.txt"
done
dmesg | tail -n 200 > "$OUT/kernel-tail.txt" 2>&1
printf 'Finished: %s\n' "$(date)" >> "$OUT/session.txt"
if tar -czf "$OUT.tar.gz" -C /home "${OUT##*/}"; then
 sync; echo "Send: $OUT.tar.gz"
else
 sync; echo "Send files in $OUT"
fi

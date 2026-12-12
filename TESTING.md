# Testing pitfalls (MODS / MATS / NVMT)

- **MATS access path:** MATS reaches VRAM through BAR1. A 256 MB aperture makes tests at >=256 MB fail with read errors on every subpartition (values like `bad0acNN`). Check `lspci -vv | grep Region` before trusting results above 256 MB. Start/end flags: `-b`/`-e` in MB (verify per build).
- **Console text in the framebuffer:** write errors expecting 0/ffffffff and reading 00aaaaaa/00ffffff in the low MB are fbcon text, not DRAM. Use `-no_scan_out` or test above the displayed region.
- **PCIe link:** `pcielanes` failure and "downstream port link speed 2500 MT/s" came from the host slot (x4/Gen1). Verify the card in another PC (GPU-Z) before blaming lanes. Lane training forms power-of-2 widths from lane 0.
- **Test 118:** configuration sanity test, not a stress test. Passed all but pcielanes on the bad slot.
- **Versions:** MODS 400.221 and 455 differ; if the stock/known-good card passes on one and fails on the other, the version is the problem. NWR ISOs: 367 (GTX10), 455 (RTX30), 520 (RTX40); 455 runs on TU104.
- **Reclock clues:** `-dramclk_percent` forces non-P0 clocks; PMU timeout `pmuQueueCmdWait` / error 539 means the clock change failed.
- **NVMT** (NWR): `nvmt ts`, `edccnt`, `g6ca`, `gddrinfo`. The one archive run at 405 MHz had uniform training values and was uninformative.

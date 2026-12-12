# Findings

## Hardware
RTX 2080 FE, 10DE:1E87, 256-bit, 8 memory ICs. Original strap 1 (Micron 8 Gb). Mod uses 8x Samsung 2 GB parts (PS5 donors), 3 strap pull resistors (S2/S1/S0) set to select the Samsung 16 Gb entry (config 6, per the schematic RAMCFG table: 00110/00111 = 16 Gb Samsung).

## Timeline (condensed)
1. First 16 GB attempt (BC chips): PMU halted, "Failed to obtain perf table header", BAR2 MMU region violation. Reverted to Micron after two reballs; 8 GB state healthy.
2. Second attempt: card reports 16384 MB Samsung, config 6; MODS trains P0 at 7000 MHz and passes SetPState, config/clock checks. Any other memory clock (`-dramclk_percent 50/60`) times out in the PMU (error 539).
3. Windows: NVIDIA driver black-screens; Microsoft Basic Display Adapter works.
4. **Swapped to all-BM (K4ZAF325BM) ICs: boots, driver loads, OCCT runs with 16 GB and no errors.**
5. Remaining fault: when the load ends the screen goes black (Adaptive power mode). With *Prefer maximum performance* it is stable.

## What was ruled out
- Memory pstate transitions in general: idle 405 -> 810 -> 7000 MHz and back worked on light load (opening the Store).
- Chip joints at P0/7000 MHz: OCCT 16 GB passes.
- The strap table: strap 6 timings are identical to Samsung 8 Gb strap 0 at every band; EVGA 2080 ROM has the same rows.
- Strap 7: no timing entry in any band (placeholder); not a fallback.
- Cross-flash another retail ROM: no table difference to exploit. VBIOS is signed; editing is not possible on Turing.

## Not ruled out
- A core clock/voltage drop on load release, a P2 -> idle transition (compute loads sit in P2, memory ~6800 MHz), thermal, power transient.
- `POWER_CTRL_UP9512 I2C device not found (0x4a)` appeared in a MODS I2C sanity test on the 16 GB state; it was never compared against the 8 GB state.
- An independent report (VIK-on's RTX 2070 8->16 GB, Micron to Samsung) describes the same pattern: works, then black-screens after any load ends. Cause not published as far as found.

## Test-method findings (reusable)
See TESTING.md. Short version: MATS errors at >=256 MB were the access path, not RAM; MATS write errors at 0x6E0000-0x6FE01C and 0x0848A0-0x6B6278 were console text in the framebuffer; PCIe x4/Gen1 on one host was the host slot (card showed x16 Gen3 elsewhere).

## Tools / flags
- `nvidia-smi -lmc` (memory clock lock): not supported on this GeForce Turing card.
- `nvidia-smi -lgc` core lock: supported.
- MODS 455 (NWR "RTX30" ISO) runs on TU104; 400.221 prints "unknown chip combination" and failed where 455 passed. `-pstate` prints a deprecation warning pointing at test specs.

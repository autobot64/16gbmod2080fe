# RTX 2080 Founders Edition: 8 GB to 16 GB GDDR6 mod

Working notes, analysis and evidence from converting an RTX 2080 FE (TU104-400 A1, PG180-A02, VBIOS 90.04.0B.00.55, original 8x 1 GB Micron) to 16 GB using 2 GB Samsung GDDR6 (K4ZAF325BC-SC14 first, later K4ZAF325BM), changing memory straps by resistor.

Status: **works at boot and under sustained load (OCCT, 16 GB, no errors) with BM chips. Driver blacks out when a heavy load stops, unless memory is held at max performance.** See [FINDINGS.md](FINDINGS.md).

Everything here is one person's bench log. Treat anything marked *hypothesis* or *tentative* as unverified. Nothing here is a guide to flash anything; the VBIOS is signed and was never modified.

## Contents
- [FINDINGS.md](FINDINGS.md): timeline, what was ruled in/out, evidence
- [TIMING_TABLES.md](TIMING_TABLES.md): memory strap and timing tables decoded from the stock ROM, vs 3070
- [TESTING.md](TESTING.md): MODS/MATS/NVMT pitfalls (BAR1, PCIe lanes, console text, version quirks)
- [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md)
- [PHOTOS.md](PHOTOS.md): bench photos
- `scripts/`: ROM parsing helpers and the Linux collection scripts used with MODS
- `data/decoded_timings.json`: decoded numeric timing rows only

## Not included
ROM dumps, NorthWestRepair schematics/boardviews, and NVIDIA's MODS/MATS/NVMT binaries are other parties' files and are not redistributed. Get them from their owners.

## License
Text and scripts: MIT. Use at your own risk; rework on a GPU can destroy it.

# Memory strap and timing tables (decoded, tentative)

Decoded from the stock 2080 FE ROM and compared to an EVGA 2080 ROM and three 3070 ROMs. Units are controller cycles; field decode (CL/tWR especially) is tentative. Raw tables are not published here, only numbers: see `data/decoded_timings.json`.

## Strap -> memory config
| Strap | 2080 FE / schematic | 3070 ROM |
|---|---|---|
| 0 | Samsung 8 Gb | Samsung |
| 1 | Micron 8 Gb (stock) | Micron |
| 2 | Hynix | Hynix |
| 3, 9 | not in schematics | Samsung |
| 6 | Samsung 16 Gb (1024Mx16) | Samsung 16 Gb, 8 GHz class |
| 7 | Samsung 1024Mx16, **no timing entry** | - |

## 2080 strap 6 (== strap 0, all bands)
| Band (MHz) | CL / tRAS / tRC / tRFC / tRP / tWR |
|---|---|
| 0-540 | 9/4/6/13/2/4 |
| 541-1249 | 9/7/11/25/4/4 |
| 2005-5500 | 20/38/57/150/19/19 |
| 5501-6300 | 22/45/68/180/23/23 |
| 6301-6700 | 23/49/74/195/25/25 |
| 6701-9000 | 24/52/78/210/26/27 |

The FE has no band for 1250-2004 MHz.

## 3070 differences
3070 strap 6 matches below ~6.3 GHz; its top band is CL26 tRAS60 tRC90 tRFC240 tRP30 tWR30. *Hypothesis:* 16 Gb parts need a longer tRFC than 8 Gb; the 2080 strap-6 value (210) equals the 8 Gb one. The mod works at 7000 MHz with the stock row, so this is not needed there.

# F30 + NBT Evo ID6 + factory HUD: notes measured in the car (2026-12-01)

Car: BMW F30 with an F80 M3 6WA cluster, NBT Evo ID6 (NBTevo_V20153I), factory HUD. HUDTerminal 82/00 at device
0x0101 (the cluster), vehicle 05.00 at 0x5000. The registry has no 82/02 on this car.

## Surface sizes (ImageGetSize 0xC04, 82/00)

The sizes depend on where the cluster shows the navigation picture. Two scans the same day:

| Handle | HUD layout (evening) | Cluster-screen layout (afternoon) | Notes |
|---|---|---|---|
| 1 | 250 × 89 | 226 × 160 | the frame (SetVisibility shows the whole area) |
| 2 | 250 × 27 | 391 × 33 | text: the big line above the km/h (~15–20 characters) |
| 3 | 68 × 25 | 80 × 30 | text: the line below (a few characters) |
| 4 | 31 × 22 | 42 × 28 | text: 2 characters |
| 5, 6 | **120 × 72** | **176 × 126** | **the picture that shows** (two buffers, switched) |
| 7, 8, 11, 14, 15 | 120 × 72 | 176 × 126 | accept calls |
| 9, 10 | 184 × 17 | 226 × 32 | lanes; not seen |
| 12 | 68 × 25 | 65 × 29 | |
| 13 | 32 × 22 | 33 × 33 | |
| 16, 19, 20 | 250 × 116 | 0 × 0 | a second layout: accept calls, not seen on the HUD (16 = its frame?) |
| 17 / 18 | 68 × 25 / 31 × 22 | 0 × 0 | that layout's texts? |
| 22 | 14 × 54 | 14 × 82 | |
| 23 | 39 × 39 | 39 × 39 | |

- Seen in the car: with the HUD in **M View**, the rev picture drawn into 5/6 moved down to the cluster's own screen.
  The 176 × 126 layout is taken to be that state; the app re-measures handle 5 every 3 s and redraws to fit.
- Opening the music list does not change any surface's size (watched for 40 s, 19 rounds).
- After the cluster had slept, every ImageGetSize got ErrorAck `05 00 00 00` (the surfaces were gone) until iDrive set
  them up again; the app now retries every 10 s instead of ending.

## The visible part of the HUD

A photo of picture 5 filled solid: a trapezoid, the left edge slanting in (~x 16 at the top → ~2 at the bottom), the
right edge ~90 → ~100. Every screen in this repository is drawn inside it (`k_photo_*` and `sp_tyres` in
`src/sporthud.c`).

## Colours

Day: 6 white, 8 orange, 7 black. Night: white turns orange; colour 7 sometimes shows light → no black masks on a gear
change. hud-tool item 7 shows each colour with its number in text surface 2.

## The cluster on MOST

The cluster (0x0101) holds 82.00 (HUDTerminal), E0.00 and 06.60. In a 90 s trace it sent:

- E0.00 status: 515 = date and time, 518 = a value counting down (432, then 431: perhaps the range), 512 and 510 periodic.
- 52.00 CFF SetGet (op 2) to the head unit about 24 times a second (`01005e00b803`, `0100a000e202`): the cluster
  asking the head unit for something; not decoded yet.

The trace sees what reaches the head unit's clients, not what the head unit sends to the cluster.

## Tyre data (05.00, Get op 1, answer op C)

- `C02`: 8 bytes = 4 × u16 (FL FR RL RR), assumed pressure (bar × 100). In the garage: `FFFE` × 4.
- `C09`: 8 bytes = 4 × u16, tyre temperature, raw − 40 = °C (as on the Supra A90, iDriveDeck #130). In the garage:
  `FFFE` × 4.
- `C10`: `00 00 03 03 03 03` (state per tyre?).
- CDS: no tyre pressure names found (12 guessed names all `{"error":400}`).

## Revs, gear, mode

- Revs: 05.00 CD0 (u16 rpm × 4, every ~100 ms).
- Gear: CDS `driving.gear` (1 N, 2 R, 3 P, 4 D, 5+ = gear + 4). Mode: `driving.mode` (3 COMFORT, 4 SPORT, 5 SPORT+,
  7 ECO PRO).

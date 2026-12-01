# Sport HUD + tyre pressures for the BMW F30 (NBT Evo ID6, factory HUD)

Draws on the **factory head-up display** of a BMW F30 with an NBT Evo head unit (iDrive 6):

- **Rev screen:** a BMW-style rev curve (0 → 6, the last part orange) and a big gear digit in the middle.
- **Tyre screen:** pressure (big) and temperature of all four tyres; a low tyre turns orange.
- **Screen choice in iDrive:** My Vehicle → Shift Light → `HUD: Vong tua` (revs) or `HUD: Ap suat lop` (tyres).
  Without a choice the tyre screen shows by itself after the car has stood still for 5 s.
- **Cluster screen:** while the HUD shows BMW's own M View, the cluster moves the picture down to its own screen
  (176 × 126); the app notices within 3 s and redraws the screens to fit it (not yet confirmed in the car).

![HUD on the F30 (simulation; red outline = the part of the HUD that really shows)](docs/images/hud-f30.png)

A fork of [jdog-35/nbtevo-hud-shiftlight](https://github.com/jdog-35/nbtevo-hud-shiftlight), built on the research of
st1ng (nbtevo-carplay-advanced), NBT-AAD and ID6 Apps (see `NOTICE`). A personal, non-commercial project.

> ⚠️ Test while **parked**. Always keep SSH access and `uninstall-app.bat` at hand to remove it.

## How it works

The head unit does not send video to the HUD. The instrument cluster (KOMBI) draws the HUD picture and sends it to the
HUD over LVDS; the head unit tells the cluster what to draw over MOST, through the cluster's **HUDTerminal**
(FBlock 0x82, instance 0, at device 0x0101), the same way the BMW navigation draws its turn arrows. The app's worker
runs on the head unit (QNX), opens its own client of the head unit's MOST service (DSI) and draws with vector calls:
fill colour (0x21B), polygons (0x21D), text (0x210), clear (0x220), visibility (0x204) and double-buffer switching
(0x20E). It steps aside while the BMW navigation or a CarPlay route uses the HUD.

## Install (Windows)

You need: an ENET cable, SSH enabled on the head unit (root password `ts&SK412`), and Windows with `ssh`.

1. Download the repository and open the **`kit/`** folder (the built files are already in `kit/files/`).
2. Run **`install.bat`**: copies the files to the car (`/var/opt/hudsport`).
3. Run **`install-app.bat`**: installs (or updates) the app in iDrive (My Vehicle → Shift Light), keeping your settings.
   Every update needs this step too: `install.bat` alone does not replace the running app.
4. **Restart iDrive** (hold the volume knob's power button for about 25 s).

Remove: `uninstall-app.bat`, then restart iDrive.

## The `hud-tool.bat` tool

| Item | What it does |
|---|---|
| 1 | Measure the size of every HUD surface (draws nothing) |
| 2 / 3 | Show the picture surfaces in turn / one of them (outline + numbered bars) |
| 4 | Show text in text surface 2, 3 or 4 |
| 5 / 6 | Clear the HUD / turn the sport HUD back on |
| 7 | Try 16 colours (find white / transparent by day and night) |
| 8 | Watch the surface sizes while the music list is opened |
| 9 / 10 | Search for CDS data names / show the data the app receives |
| 11 | Ask the car for every 05.00 function C00..C3F (read-only) |
| 12 | Quick read of tyre pressure + temperature (05.00 C02 / C09) |
| 13 | Preview the tyre screen with made-up numbers (30 s) |
| 14 | Record the cluster's MOST messages for 90 s (read-only) |
| 15 | Get the cluster log the app keeps by itself (`kombi-log.txt`) |
| 16 / 17 | Draw the rev / tyre screen into the second set of surfaces (19/20 + frame 16, 250 × 116) |
| 18 | Restart iDrive and turn the sport HUD on |

Results are appended to `hud-tool-result.txt` next to the bat file.

## Measured on the F30 (see `docs/F30-NOTES.md`)

- Only the **120 × 72 picture** (HUDTerminal 82/00, handles 5/6) shows on the windscreen, and the visible part is a
  **trapezoid** (about x 16..90 at the top, 2..100 at the bottom). There is no 82/02 instance on this car.
- The same picture measures **176 × 126** while the HUD shows M View: the cluster then shows it on its own screen.
- A second set of surfaces (frame 16, texts 17/18, pictures 19/20, 250 × 116) exists at times; where it shows is not
  known yet.
- Cluster text surfaces: 2 (big line above the km/h, ~15–20 characters), 3 (a few characters), 4 (2 characters);
  ASCII only.
- Research notes on the cluster, its coding and MOST: `docs/RESEARCH-KOMBI.md`.
- Tyres: `05.00 C02` and `05.00 C09` answer 4 × u16 (FL FR RL RR), `FFFE` = no value yet. C09 = temperature
  (raw − 40 °C, as on the A90). C02 is assumed to be pressure in bar × 100 – **still to be confirmed against the
  iDrive tyre screen right after a drive** (scale set with `sport.sh set tyrescale <div> <warn>`).
- Colours: at night the palette changes (white 6 → orange, "black" 7 may show light), so the app redraws the whole
  picture on a gear change instead of masking with black.

## Build from source (Linux/Mac)

```
./build.sh          # clang + ld.lld, no QNX SDK needed; also runs the tests on the computer
cp out/libshiftlight.so kit/files/hudsport-worker.so
cp out/plugin/* kit/files/ ; cp headunit/sport.sh kit/files/
```

## Licence

MIT, except `src/slplugin.cpp` (PolyForm Noncommercial 1.0.0) – details in `NOTICE`.

## Simulator (no car needed)

`sim/` runs the real worker on a computer against a model of the F30's cluster (sizes and answers as measured in the
car): the HUD picture (120 × 72), M View (the picture moves to the cluster's screen, 176 × 126), the cluster losing its
surfaces (Error 05), night, the BMW navigation taking the HUD, the HUD switched off, the second layout
(16/19/20) and a bigger HUD picture (208 × 149, `HUD_AUFLOESUNG` aufloesung_1: shown whole, cut or shrunk). With
`SIM_CAR=1` it also plays the car (revs, gear, mode) for `SL_MODE=service`, the app as it runs in iDrive.

```
sim/build.sh
SIM_ROOT=/tmp/simroot SIM_OUT=/tmp/sim.txt SIM_SCRIPT="0:hud,10:mview,20:gone,24:hud,32:big" \
  SL_MODE=sport SL_DEMO=1 SL_SECONDS=42 out/hudsim < /dev/null
python3 sim/render_sim.py /tmp/sim.txt sim.gif [photo-of-the-cluster.jpg]
```

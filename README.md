# Sport HUD cho BMW F80 M3 (NBT Evo ID6, cụm đồng hồ 6WA, HUD gốc)

Ứng dụng chạy trên đầu NBT Evo (QNX). Nó vẽ HUD kiểu BMW M (dải vòng tua, số đang chạy cạnh km/h, chế độ lái, màn áp
suất lốp) lên HUD gốc bằng lệnh HUDTerminal của cụm đồng hồ (FBlock 0x82). Xe thử: F80 M3 2015, cụm đồng hồ 6WA
(Continental/Jade), đầu NBT EVO N18092I.

![Mẫu HUD kiểu M (ảnh mô phỏng)](docs/images/hud-m-mau.png)

## Trạng thái (04/12/2026)

### Đã làm được (đã thấy trên xe)

- **Giải được định dạng ảnh của cụm 6WA**: kiểu ảnh 0x83 là NBT_RLE16, đã port đúng từ firmware NBT
  (`src/bitmap.c`, `bmp_rle16nbt`). Ảnh lên HUD rõ nét, hết sọc. Cắt ảnh nhỏ và đặt đúng chỗ (X,Y trong header) cũng
  chạy.
- **HUD sạch, không còn mảng đen**: mảng đen là hình thang của tấm khung (panel 1) vẽ đè lên lớp 19. Đã tắt tấm này.
- **Giao diện kiểu M bằng bitmap** (`src/mhud.c`): dải vòng tua, vạch 2/4/6/8, vạch vàng/đỏ, số to cạnh km/h, chế độ
  lái (COMFORT/SPORT/SPORT+...).
- **Số và chế độ lái đổi theo xe**. Lỗi "lên số 6 mà HUD vẫn số 2" đã hết: trước đây ảnh bị dồn hàng trong cụm đồng
  hồ, nay mỗi ảnh đợi cụm vẽ xong mới gửi ảnh sau (lệnh ImageGetSize C04). Log ngày 04/12: không ảnh nào kẹt.
- **Tự nhường HUD** khi dẫn đường BMW hoặc CarPlay hiện mũi tên, xong thì vẽ lại.
- **Giả lập** (`sim/`): mô phỏng cụm 6WA gồm giải mã ảnh, hàng đợi vẽ (~720 ms/ảnh), lỗi 2 lớp ảnh khi nổ máy, tua
  máy khi đạp ga và màn áp suất lốp. Ảnh trên xe khớp với giả lập.
- **Đọc được ảnh icon trong firmware cụm đồng hồ** (395–470 icon giải mã bằng NBT_RLE16).

### Chưa làm được

- **Dải vòng tua chưa mượt.** Đo trên xe: cụm 6WA cần **715–750 ms để vẽ một ảnh bitmap**, cắt nhỏ hay để nguyên
  đều vậy. Dải vòng tua bằng bitmap chỉ cập nhật được ~1,3 lần/giây nên chậm hơn kim đồng hồ. Đây là giới hạn của cụm
  đồng hồ, tối ưu code không vượt được.
- **Dải vòng tua bằng đa giác (lớp 20) không hiện.** Code đã xong (`mh_band_poly`, `sport-band` = `p`). Lần thử
  04/12 14:56: cụm nhận hết lệnh (~250 ms/lệnh) nhưng HUD không hiện gì. Đang chờ kết quả `kit-f80/thu-da-giac.bat`
  để biết đa giác hiện ở lớp nào (20, 19, 5/6, có hay không bật tấm khung).
- **Thanh có sẵn của cụm (lệnh 0x227/0x229 trên lớp 21/22)**: chưa có kết quả, lần thử bị dừng giữa chừng.
- **Hai ảnh bitmap cùng lúc (19 + 20) bị vỡ khi nổ máy**, nên hiện chỉ dùng một ảnh trên lớp 19.
- **Màu đỏ cho đa giác**: chưa biết số màu đỏ trong bảng màu HUD, tạm dùng cam (8 ban ngày, 4 ban đêm).
- **Màn áp suất lốp (bitmap)**: đã làm và chạy trên giả lập. Giao diện mới nhất chưa được xác nhận lại trên xe.
- **Biển báo từ CarPlay/VietMap lên HUD**: chưa làm, mới bàn khả năng (cần ghi log route guidance qua iAP2).

### Nghiên cứu các repo khác (10/12/2026)

[`docs/research-2026-12-10.md`](docs/research-2026-12-10.md): tốc độ vẽ ảnh có thể do kênh truyền (tx 1 nhanh gấp 2–3 lần trên 6WB), ghép ảnh nhỏ, thanh có sẵn 0x227, nguồn dữ liệu số/lốp.

### Kiểm tra lại toàn bộ ngày 08/12/2026

Tiếp theo: [`docs/audit-2026-12-08b.md`](docs/audit-2026-12-08b.md) (thứ tự thử trên xe, đo thật, khóa bản nhanh).


Xem [`docs/audit-2026-12-08.md`](docs/audit-2026-12-08.md): nguồn dữ liệu RPM, số và lốp, các thay đổi, bài test và
cách thử trên xe. Tóm tắt:

- **RPM** lấy từ bản tin CD0 (~10 lần/giây, đã kiểm trên xe). Nếu quá 0,5 giây không có bản tin mới thì không vẽ
  vòng tua (trước đây là 1 giây).
- **Số** lấy từ `driving.gear` của iDrive. Mã lạ hiện "-" chứ không đoán. Chỉ đoán số khi hoàn toàn không có dữ liệu
  xe (có thể tắt bằng `sport-gear-est 0`).
- **Áp suất lốp: chưa có nguồn dữ liệu thật trên xe này.** C02/C09 trả FFFE (không có số), tên CDS báo lỗi 400. Màn
  lốp không hiện khi không có số thật, giá trị cũ hơn 30 giây bị bỏ. Có thêm đơn vị bar/psi/kPa
  (`sport-tyre-unit`). Thử bằng `thu-ap-suat-lop.bat` sau khi chạy xe.
- **Đa giác:** `thu-da-giac.bat` nay có 7 phần. Phần 7 là đúng cách vẽ cũ đã từng hiện trên xe, dùng để đối chứng.
- **Test mới:** `tests/test_f80.c` (2119 kiểm tra) và `sim/scenarios.py` (29 kiểm tra trên giả lập). Test đã tìm ra
  một lỗi làm tròn trong hình đa giác, đã sửa.

## Cài đặt và thử (Windows, thư mục `kit-f80/`)

Cần cáp ENET, SSH vào đầu NBT, Windows có `ssh`. Mỗi file .bat hỏi **mật khẩu root**, bạn tự gõ (không lưu trong
repo). Trước đó phải cài app ShiftLight như trong phần "Install" bên dưới.

| File | Việc |
|---|---|
| `cai-hud-bitmap.bat` | Cài HUD bitmap làm mặc định (bản đang dùng tốt nhất) |
| `bo-hud-bitmap.bat` | Gỡ, trả lại bản cũ |
| `thu-hud-bitmap.bat` | Chạy thử bitmap một lần, không cài |
| `thu-toc-do.bat` | Đo thời gian cụm vẽ ảnh (log `drawn X ms`) |
| `thu-da-giac.bat` | 7 phần, trả lời c/k. Kết quả 08/12: đa giác **chỉ hiện ở vùng 5/6** khi bật panel 1 |
| `thu-vung-56.bat` | (bỏ, theo quyết định 08/12) |
| `thu-tx1.bat` | Thử kênh tx 1 trên 1 lớp (19): xe đo vẽ ~335 ms/ảnh thay vì ~850 ms (3 câu c/k) |
| `cai-hud-tx1.bat` | Cài HUD bitmap 1 lớp qua tx 1. **Chỉ cài khi thu-tx1 trả lời c ở B và C** |
| `thu-di-chuyen.bat` | Cách của M View zin: ảnh gửi 1 lần, chỉ dịch chuyển bằng lệnh nhỏ C06 (3 câu hỏi c/k) |
| `thu-delta.bat` | HUD kiểu M zin: vòng đứng yên, chỉ gửi mảnh nhỏ phần vòng tua đổi (tx 0 rồi tx 1). Chỉ chạy sau khi ghép ảnh được |
| `thu-kich-thuoc-anh.bat` | Đo tốc độ vẽ ảnh theo số byte, kênh tx 0 / tx 1, và thử ghép ảnh nhỏ lên ảnh lớn (1 câu hỏi c/k) |
| `thu-ap-suat-lop.bat` | Chỉ đọc dữ liệu 05.00 C00..C3F, tìm áp suất lốp (chạy sau khi lái xe ≥ 2 phút) |
| `thu-vong-tua-nhanh.bat` | Thử dải vòng tua đa giác (A) và thanh 0x227 (B) |
| `cai-hud-nhanh.bat` | **Đang khóa**: chỉ mở khi đa giác đã được xác nhận hiện trên xe |
| `do-hieu-nang.bat` | Chỉ đọc: CPU/RAM của HUD và iDrive khi HUD chạy và khi tắt |
| `lay-log-so-lop.bat` | Chỉ đọc: lấy mã số từ hộp số và dữ liệu lốp thô sau khi lái xe |
| `status.bat` | Xem trạng thái |

`files/hudsport-worker-bitmap.so` và `files/bmptest.so` là cùng một bản build (mã băm trong `files/SHA256SUMS.txt`).
Kết quả ghi vào `hud-tool-result.txt`.

Build: `./build.sh` (clang cho QNX ARM), giả lập: `sim/build.sh` rồi `out/hudsim` (biến `SIM_*`, xem `sim/sim_dsi.c`).
Mọi kết quả đo trên xe nằm trong [`docs/findings.md`](docs/findings.md).

---

## Bản cũ (vẽ bằng lệnh vector, F30)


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

You need: an ENET cable, SSH enabled on the head unit, and Windows with `ssh`.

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

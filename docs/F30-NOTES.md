# F30 + NBT Evo ID6 + HUD gốc: ghi chép đo trên xe (01/12/2026)

Xe: BMW F30, NBT Evo ID6 (NBTevo_V20153I), HUD gốc. HUDTerminal 82/00 ở device 0x0101, vehicle 05.00 ở 0x5000.

## Kích thước vùng (ImageGetSize 0xC04, 82/00)

| Handle | Kích thước | Ghi chú |
|---|---|---|
| 1 | 250 × 89 | khung chung (SetVisibility bật cả khu) |
| 2 | 250 × 27 | vùng chữ: dòng to trên km/h (~15–20 ký tự) |
| 3 | 68 × 25 | vùng chữ: dòng dưới (vài ký tự) |
| 4 | 31 × 22 | vùng chữ: 2 ký tự |
| 5, 6 | 120 × 72 | **khung hình hiện được** (2 bộ đệm luân phiên) |
| 7, 8, 11, 14, 15 | 120 × 72 | nhận lệnh |
| 9, 10 | 184 × 17 | làn đường; không thấy hiện |
| 12, 17 | 68 × 25 | |
| 13, 18 | 32 × 22 | |
| 16, 19, 20 | 250 × 116 | nhận lệnh, **không hiện** |
| 21, 22 | 14 × 54 | |
| 23 | 39 × 39 | |

Một lần quét (buổi chiều) báo handle 5 = 176 × 126; các lần sau và lúc chạy đều 120 × 72. Mở danh sách bài hát
không làm đổi kích thước vùng nào (theo dõi 40 giây, 19 vòng).

## Vùng hiện được

Ảnh chụp khung 5 tô kín: hình thang, cạnh trái xiên vào (~x 16 ở trên → ~2 ở dưới), cạnh phải ~90 → ~100.
Mọi giao diện trong repo được vẽ trong hình thang này (`k_photo_*` và `sp_tyres` trong `src/sporthud.c`).

## Màu

Ngày: 6 trắng, 8 cam, 7 đen. Đêm: trắng ngả cam; ô màu 7 có lúc hiện sáng → không che bằng ô đen khi đổi số.
Mục 7 của hud-tool cho thấy từng màu kèm tên ở vùng chữ 2 để dò lại.

## Dữ liệu lốp (05.00, Get op 1, trả op C)

- `C02`: 8 byte = 4 × u16 (FL FR RL RR) — giả định áp suất (bar × 100). Trong gara: `FFFE` × 4.
- `C09`: 8 byte = 4 × u16 — nhiệt độ lốp, raw − 40 = °C (theo Supra A90, iDriveDeck #130). Trong gara: `FFFE` × 4.
- `C10`: `00 00 03 03 03 03` (trạng thái từng bánh?).
- CDS: không có tên nào về áp suất lốp (12 tên đoán đều `{"error":400}`).

## Vòng tua, số, chế độ

- Vòng tua: 05.00 CD0 (u16 rpm × 4, ~100 ms).
- Số: CDS `driving.gear` (1 N, 2 R, 3 P, 4 D, 5+ = số + 4). Chế độ: `driving.mode` (3 COMFORT, 4 SPORT, 5 SPORT+, 7 ECO PRO).

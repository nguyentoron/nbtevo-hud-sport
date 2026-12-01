# Sport HUD + áp suất lốp cho BMW F30 (NBT Evo ID6, HUD gốc)

Vẽ lên **HUD gốc** của BMW F30 có màn hình NBT Evo (iDrive 6):

- **Màn hình vòng tua:** đường cong vòng tua kiểu BMW (0 → 6, đoạn cuối màu cam) và chữ số to ở giữa.
- **Màn hình lốp:** áp suất (to) và nhiệt độ của 4 bánh, bánh non hơi chuyển màu cam.
- **Chọn màn hình trong iDrive:** My Vehicle → Shift Light → `HUD: Vong tua` hoặc `HUD: Ap suat lop`.
  Nếu chưa chọn, chương trình tự hiện màn hình lốp khi xe dừng trên 5 giây.

![HUD trên F30 (mô phỏng, viền đỏ = vùng HUD thật sự hiện)](docs/images/hud-f30.png)

Fork của [jdog-35/nbtevo-hud-shiftlight](https://github.com/jdog-35/nbtevo-hud-shiftlight); dựa trên nghiên cứu của
st1ng (nbtevo-carplay-advanced), NBT-AAD và ID6 Apps (xem `NOTICE`). Dự án cá nhân, phi thương mại.

> ⚠️ Thử khi **đỗ xe**. Luôn giữ được SSH và `uninstall-app.bat` để gỡ.

## Cài đặt (Windows)

Cần: cáp ENET, SSH đã bật trên head unit (mật khẩu root `ts&SK412`), máy Windows có `ssh`.

1. Tải repo, mở thư mục **`kit/`** (đã có sẵn file build trong `kit/files/`).
2. Chạy **`install.bat`** – chép file lên xe (`/var/opt/hudsport`).
3. Chạy **`install-app.bat`** – cài app vào iDrive (My Vehicle → Shift Light).
4. **Khởi động lại iDrive** (giữ nút nguồn ở núm âm lượng ~25 giây).

Gỡ: `uninstall-app.bat` rồi khởi động lại iDrive.

## Công cụ `hud-tool.bat`

| Mục | Việc |
|---|---|
| 1 | Đo kích thước mọi vùng HUD (không vẽ) |
| 2 / 3 | Hiện lần lượt / một vùng hình (khung viền + số vạch) |
| 4 | Hiện chữ vào vùng chữ 2, 3, 4 |
| 5 / 6 | Xóa HUD / bật lại HUD thể thao |
| 7 | Thử 16 màu (tìm màu trắng / trong suốt ngày, đêm) |
| 8 | Theo dõi kích thước vùng khi mở danh sách bài hát |
| 9 / 10 | Tìm tên dữ liệu CDS / xem dữ liệu app nhận |
| 11 | Hỏi xe tất cả chức năng 05.00 C00..C3F (chỉ đọc) |
| 12 | Đọc nhanh áp suất + nhiệt độ lốp (05.00 C02 / C09) |
| 13 | Xem thử màn hình lốp với số giả (30 giây) |

Kết quả lưu vào `hud-tool-result.txt` cạnh file bat.

## Những gì đã đo được trên F30 (xem `docs/F30-NOTES.md`)

- Chỉ **khung hình 120 × 72** (HUDTerminal 82/00, handle 5/6) hiện lên kính; phần hiện được là **hình thang**
  (~x 16..90 ở trên, 2..100 ở dưới). Các vùng 250 × 116 nhận lệnh nhưng không hiện.
- Vùng chữ của đồng hồ: 2 (dòng to trên km/h, ~15–20 ký tự), 3 (vài ký tự), 4 (2 ký tự); chỉ ASCII.
- Lốp: `05.00 C02` và `05.00 C09` trả 4 × u16 (FL FR RL RR), `FFFE` = chưa có số. C09 = nhiệt độ (raw − 40 °C,
  theo A90). C02 được giả định là áp suất bar × 100 – **cần xác nhận với màn hình iDrive khi xe vừa chạy**
  (tỉ lệ chỉnh bằng `sport.sh set tyrescale <div> <warn>`).
- Màu: ban đêm palette đổi (trắng 6 → cam, "đen" 7 có thể hiện sáng) – chương trình vẽ lại toàn khung khi đổi số
  thay vì che bằng ô đen.

## Build từ mã nguồn (Linux/Mac)

```
./build.sh          # clang + ld.lld, không cần QNX SDK; chạy cả test trên máy
cp out/libshiftlight.so kit/files/hudsport-worker.so
cp out/plugin/* kit/files/ ; cp headunit/sport.sh kit/files/
```

## Giấy phép

MIT, trừ `src/slplugin.cpp` (PolyForm Noncommercial 1.0.0) – chi tiết trong `NOTICE`.

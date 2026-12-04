@echo off
rem HUD TOOL: shows every zone of the HUD so you can see where each one is. Root password: type it when asked
rem Results are added to hud-tool-result.txt in this folder.
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set OUT=%~dp0hud-tool-result.txt
:menu
cls
echo ============================================================
echo   CONG CU KIEM TRA CAC VUNG HIEN THI TREN HUD
echo ============================================================
echo   1. Do kich thuoc tat ca cac vung (khong ve gi, ~15 giay)
echo   2. Hien LAN LUOT 9 vung hinh: 16,19,20 (250x116), 5, 9, 13, 22, 23, 12 - moi vung 8 giay
echo        moi vung = khung vien + o vuong + so vach = thu tu vung
echo   3. Hien MOT vung theo so (vd 16, 19, 20, 5, 9, 13, 22, 23) trong 20 giay
echo   4. Hien CHU vao vung chu 2, 3 hoac 4 trong 20 giay
echo   5. Xoa sach HUD
echo   6. Bat lai HUD the thao (sau khi kiem tra xong)
echo  18. KHOI DONG LAI iDrive + bat HUD (khi HUD mat, so 6 khong an; man hinh tat ~1 phut)
echo   7. Thu 16 mau (dong chu ghi MAU so; ghi lai so nao KHONG hien khoi nao, so nao trang)
echo   8. Theo doi 40 giay: trong luc do MO DANH SACH BAI HAT tren HUD vai lan (nut cuon vo lang)
echo   9. Tim ten du lieu AP SUAT LOP trong iDrive (vai phut, khong ve gi)
echo  10. Xem du lieu ap suat lop iDrive dang gui (sau khi cai app va khoi dong lai iDrive)
echo  11. Doc du lieu lop tu xe (MOST 05.00, chi doc, ~30 giay)
echo  12. Doc nhanh AP SUAT + NHIET DO LOP (5 giay; chay sau khi xe vua di)
echo  13. Xem thu MAN HINH AP SUAT LOP tren HUD (so gia, 30 giay)
echo  14. Ghi tin MOST cua DONG HO trong 90 giay (chi doc). Trong luc do: doi HUD
echo        Tieu chuan / M View vai lan, doi Comfort/Sport/Sport+, roi gui file ket qua
echo  15. Lay LOG DONG HO tu ghi (khong can lam gi them, chi doc)
echo  16. Ve VONG TUA (so gia) vao vung lon 250x116 - NHIN MAN HINH DONG HO va HUD, 40 giay
echo  17. Ve AP SUAT LOP (so gia) vao vung lon 250x116 - NHIN MAN HINH DONG HO va HUD, 40 giay
echo  19. THU ANH MAU (bitmap) vao tung vung, 8 giay moi vung: NHIN HUD va DONG HO,
echo        ghi lai SO tren the mau nao hien, o dau (tot nhat lam them 1 lan khi dang dan duong BMW)
echo  20. Ve VONG TUA bang ANH vao vung 19 (vung lon 250x116, so gia chay), 30 giay
echo  21. TIM MA ANH dung cho dong ho nay (xe tu thu 256 ma, ~2 phut; NHIN HUD: the mau hien = thanh cong)
echo  22. THU ANH MAU voi ma 03 (dong ho da nhan) vao TAT CA cac vung, 8 giay/vung (~3 phut): NHIN HUD va DONG HO
echo  23. THU 10 KIEU MAU ANH vao vung 19, moi kieu 6 giay (~1 phut): GHI LAI SO nao hien RO (vien trang, 6 vach mau, so to)
echo  24. THU TIEP 10 KIEU (so 16-19 la O TRANG/DO DAC, so 10-15 kieu khong nen), moi kieu 6 giay (~2 phut)
echo  25. 4 HINH MAU, moi hinh 10 giay, nghi 3 giay giua: 1 do dac, 2 do dac, 3 nua do nua xanh, 4 nua do nua xanh - CHUP ANH TUNG HINH
echo  26. CHEP FILE MA HOA ANH cua iDrive ve may (vai phut, phai go mat khau 2 lan, khong ve gi)
echo   0. Thoat
echo ============================================================
set C=
set /p C=Chon so: 
if "%C%"=="1" set CMD=scan& goto go
if "%C%"=="2" set CMD=zones& goto go
if "%C%"=="3" goto one
if "%C%"=="4" goto text
if "%C%"=="5" set CMD=clear& goto go
if "%C%"=="6" set CMD=on& goto go
if "%C%"=="7" set CMD=colours 4& goto go
if "%C%"=="8" set CMD=watch 40& goto go
if "%C%"=="9" set CMD=props& goto go2
if "%C%"=="10" set CMD=extra& goto go2
if "%C%"=="11" set CMD=rdc& goto go
if "%C%"=="12" set CMD=tyre& goto go
if "%C%"=="13" set CMD=tyredemo 30& goto go
if "%C%"=="14" set CMD=trace 90& goto go
if "%C%"=="15" set CMD=kombilog& goto go2
if "%C%"=="18" set CMD=restart& goto go2
if "%C%"=="19" set CMD=bmp& goto go
if "%C%"=="20" goto bs
if "%C%"=="21" set CMD=bmpscan 5 10& goto go
if "%C%"=="22" set CMD=bmp3 8& goto go
if "%C%"=="23" set CMD=bmpvar 19 6 0-9& goto go
if "%C%"=="24" set CMD=bmpvar 19 6 16-19,10-15& goto go
if "%C%"=="26" goto grab
if "%C%"=="25" set CMD=bmpvar 19 10 18-21 3& goto go
if "%C%"=="16" goto kv
if "%C%"=="17" goto kt
if "%C%"=="0" goto :eof
goto menu
:grab
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: grabrle >> "%OUT%"
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh grabrle ;; *) /bin/ksh /var/opt/hudsport/sport.sh grabrle ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo Dang chep file ve (go mat khau lan nua)...
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh grabrlepack ;; *) /bin/ksh /var/opt/hudsport/sport.sh grabrlepack ;; esac" > "%~dp0rle-files.tar"
for %%A in ("%~dp0rle-files.tar") do echo rle-files.tar: %%~zA bytes>> "%OUT%"
for %%A in ("%~dp0rle-files.tar") do echo rle-files.tar: %%~zA bytes
pause
goto menu
:bs
set Z=
set /p Z=So vung hien anh (Enter = 19): 
if "%Z%"=="" set Z=19
set CMD=bmpsport %Z% 30
goto go
:kv
set Z=
set /p Z=Cap vung (Enter = 19,20 + khung 16): 
if "%Z%"=="" set Z=19,20,16
set CMD=kombidemo %Z% 40
goto go
:kt
set Z=
set /p Z=Cap vung (Enter = 19,20 + khung 16): 
if "%Z%"=="" set Z=19,20,16
set CMD=kombityre %Z% 40
goto go
:one
set Z=
set /p Z=So vung (vd 13): 
if "%Z%"=="" goto menu
set CMD=zone %Z% 20
goto go
:text
set Z=
set /p Z=Vung chu (2, 3 hoac 4): 
set T=
set /p T=Chu can hien (khong dau, dung _ thay dau cach, vd SPORT+_6500): 
if "%T%"=="" set T=SPORT+_6500
set CMD=say %Z% %T% 20
goto go
:go2
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: %CMD% >> "%OUT%"
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh %CMD% ;; *) /bin/ksh /var/opt/hudsport/sport.sh %CMD% ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. Ket qua da luu vao hud-tool-result.txt
pause
goto menu
:go
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: %CMD% >> "%OUT%"
echo Dang chay: %CMD%   (nhin len HUD)
if "%CMD%"=="on" (
  ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh on ;; *) /bin/ksh /var/opt/hudsport/sport.sh on ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
) else (
  ssh %SSHO% %HU% "S=/var/opt/hudsport/sport.sh; case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh $S stop; sleep 2; on -f hu-omap /bin/ksh $S %CMD% ;; *) /bin/ksh $S stop; sleep 2; /bin/ksh $S %CMD% ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
)
echo.
echo Xong. Ket qua da luu vao hud-tool-result.txt
pause
goto menu

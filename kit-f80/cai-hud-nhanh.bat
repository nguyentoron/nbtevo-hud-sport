@echo off
rem KHOA: chua duoc dung. Chi mo khoa khi thu-da-giac.bat da chung minh tren xe rang da giac hien len HUD
rem (xem docs/audit-2026-12-08b.md). Ban bitmap (cai-hud-bitmap.bat) la ban dung that.
echo.
echo   CAI-HUD-NHANH DANG BI KHOA: vong tua da giac CHUA duoc xac nhan tren xe.
echo   Hay chay thu-da-giac.bat truoc va gui ket qua. Khong co gi duoc cai.
echo.
pause
goto :eof
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem CAI HUD BITMAP + VONG TUA DA GIAC (nhanh). Ve lai kieu cu: cai-hud-bitmap.bat. Ban cu duoc luu lai, go bo bang bo-hud-bitmap.bat. Go mat khau root 2 lan.
echo.
echo [1/2] Chep worker bitmap len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/hudsport-worker-bitmap.so'" < files\hudsport-worker-bitmap.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] Thay worker, dat kieu bitmap, bat lai HUD. Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: cai-hud-nhanh >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; D=/var/opt/hudsport; [ -d $P ] || { echo chua cai app ShiftLight; exit 1; }; rm -f $P/on; sleep 3; [ -f $D/worker-truoc-bitmap.so ] || cp $P/shiftlight-worker.so $D/worker-truoc-bitmap.so; [ -f $D/layout-truoc-bitmap ] || { cat $P/sport-layout > $D/layout-truoc-bitmap 2>/dev/null || echo > $D/layout-truoc-bitmap; }; cp $D/hudsport-worker-bitmap.so $P/shiftlight-worker.so && chmod 755 $P/shiftlight-worker.so && cp $D/hudsport-worker-bitmap.so $D/hudsport-worker.so && echo b > $P/sport-layout && echo p > $P/sport-band && echo > $P/on && echo DA CAI HUD BITMAP + VONG TUA DA GIAC; ls -l $P'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Neu HUD chua len: vao My Vehicle - Shift Light, bo tick roi tick lai Shift light.
pause

@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem THU AP SUAT LOP: chi DOC (gui lenh Get, khong ghi gi), doc cac gia tri 05.00 C00..C3F. CHAY SAU KHI DA LAI XE IT NHAT 2 PHUT, dung xe, no may. Go mat khau root 2 lan.
echo.
echo [1/2] Chep file thu nghiem len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/bmptest.so'" < files\bmptest.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] Doc du lieu xe (chi doc). Cung luc mo man hinh ap suat lop trong iDrive, CHUP ANH 4 so ap suat.
echo Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: thu-ap-suat-lop v1 (SP_RDC, chi doc) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; rm -f $P/on; sleep 3; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_RDC=1 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 1; /bin/ksh /var/opt/hudsport/sport.sh on'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. HUD dang cai da duoc bat lai. Ket qua trong hud-tool-result.txt
pause

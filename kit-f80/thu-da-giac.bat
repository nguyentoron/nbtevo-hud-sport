@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem THU DA GIAC v4 (KHONG CAN QUAY VIDEO): 7 phan. Moi phan ve 1..7 vach trang, roi HOI: ban nhin HUD va go c (co thay) hoac k (khong thay) + Enter. Sau moi cau tra loi co 15 lan do toc do (de no chay). Khong can no may. Go mat khau root 3 lan.
echo.
echo [1/3] Chep file thu nghiem len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/bmptest.so'" < files\bmptest.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/3] Go mat khau root lan nua. Sau do:
echo       - Moi phan, man hinh nay hien:  ^>^>^> PHAN n: tren HUD co thay n VACH TRANG khong?
echo       - NHIN HUD, go  c  neu THAY vach trang,  k  neu KHONG thay, roi nhan Enter.
echo       - Doi phan do toc do chay xong (vai giay den ~20 giay) se sang phan tiep theo.
echo       - Toan bo khoang 4-6 phut.
echo.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; rm -f $P/on /dev/shmem/polyprobe.txt; sleep 3; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_POLYPROBE=1 SP_ASK=1 SL_TEE=/dev/shmem/polyprobe.txt LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat; sleep 1; /bin/ksh /var/opt/hudsport/sport.sh on'"
echo.
echo [3/3] Lay ket qua ve may. Go mat khau root lan cuoi.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: thu-da-giac v4 (tra loi bang tay, khong video) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat /dev/shmem/polyprobe.txt'" >> "%OUT%" 2>&1
echo.
echo Xong. HUD dang cai da duoc bat lai. Ket qua trong hud-tool-result.txt - nhan "kiem tra log".
pause

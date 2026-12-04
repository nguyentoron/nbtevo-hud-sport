@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem THU VONG TUA NHANH: A = vong tua ve bang da giac (40 giay), B = thanh co san cua dong ho 0x227 (khoang 20 giay, chi xem). PHAI NO MAY, dap ga, quay video HUD va kim kombi. Go mat khau root 2 lan.
echo.
echo [1/2] Chep file thu nghiem len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/bmptest.so'" < files\bmptest.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] A: 40 giay vong tua da giac - NO MAY, dap ga nhieu lan, quay video HUD + kim kombi.
echo       B: khoang 20 giay - nhin HUD xem co THANH nao tu chay len xuong khong, o dau.
echo Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: thu-vong-tua-nhanh v1 (A da giac, B thanh 0x227) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; rm -f $P/on; sleep 3; echo === A vong tua da giac; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_LAYOUT=b SP_BANDPOLY=1 SL_SECONDS=40 SP_LOG=2 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 2; echo === B thanh 0x227; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_BARPROBE=1 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 1; /bin/ksh /var/opt/hudsport/sport.sh on'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. HUD dang cai da duoc bat lai. Ket qua trong hud-tool-result.txt
pause

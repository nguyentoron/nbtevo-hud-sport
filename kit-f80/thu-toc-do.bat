@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem DO TOC DO v5: 2 lan x 30 giay: A cho dong ho ve xong tung hinh, B nhu A voi hinh day du. PHAI NO MAY, dap ga lien tuc, quay video CA HUD VA KIM KOMBI. Go mat khau root 2 lan.
echo.
echo [1/2] Chep file thu nghiem len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/bmptest.so'" < files\bmptest.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] A, B moi lan 30 giay. Chay xe, doi so 1-2-3 neu duoc,. PHAI NO MAY, dap ga lien tuc, quay video HUD va kim kombi cung luc. Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: thu-toc-do v7 (A cho ve xong, B hinh day du) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; rm -f $P/on; sleep 3; echo === A cho ve xong; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_LAYOUT=b SL_SECONDS=30 SP_LOG=1 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 3; echo === B cho ve xong, hinh day du; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_LAYOUT=b SL_SECONDS=30 SP_LOG=1 SP_NOCROP=1 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 1; /bin/ksh /var/opt/hudsport/sport.sh on'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. HUD dang cai da duoc bat lai. Ket qua trong hud-tool-result.txt
pause

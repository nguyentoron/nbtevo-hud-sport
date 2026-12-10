@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem THU HUD DELTA (giong M zin: vong ngoai dung yen, chi gui manh nho phan vong tua thay doi). CHI CHAY SAU KHI thu-kich-thuoc-anh.bat tra loi "c" (anh ghep duoc). A = kenh tx 0 (40 giay), B = kenh tx 1 (40 giay). PHAI NO MAY, dap ga nhieu lan, so sanh voi kim kombi. Go mat khau root 2 lan.
echo.
echo [1/2] Chep file thu nghiem len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/bmptest.so'" < files\bmptest.so
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] NO MAY. A: 40 giay (tx 0), nghi 3 giay, B: 40 giay (tx 1). Dap ga nhieu lan, nhin vong tua HUD so voi kim kombi.
echo       Nho: phan nao (A hay B) nhanh hon, co bi loi hinh (vet, vach sai, nhay) khong. Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: thu-delta v1 (A tx 0, B tx 1) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; rm -f $P/on; sleep 3; echo === A delta tx 0; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_LAYOUT=b SP_DELTA=1 SP_TX=0 SL_SECONDS=40 SP_LOG=5 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 3; echo === B delta tx 1; LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction SL_MODE=sport SL_DIR=$P SP_LAYOUT=b SP_DELTA=1 SP_TX=1 SL_SECONDS=40 SP_LOG=5 LD_PRELOAD=/var/opt/hudsport/bmptest.so /bin/cat < /dev/null; sleep 1; /bin/ksh /var/opt/hudsport/sport.sh on'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. HUD dang cai da duoc bat lai. Nhan "kiem tra log" va noi phan A hay B nhanh hon, co loi hinh khong.
pause

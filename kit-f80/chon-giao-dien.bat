@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem CHON GIAO DIEN HUD (can worker moi tu cai-hud-tx1.bat 12/12): 1 = M (thanh ngang), 2 = Duong cong.
rem HUD doi trong ~1 giay, khong can khoi dong lai. Cung chon duoc trong iDrive sau khi chay cai-menu-giao-dien.bat.
echo.
echo   1 = M (thanh ngang, nhu truoc)
echo   2 = Duong cong (moi)
set /p K=Chon 1 hoac 2: 
set S=m
if "%K%"=="2" set S=curve
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: chon-giao-dien %S% >> "%OUT%"
echo Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; [ -d $P ] || { echo chua cai app ShiftLight; exit 1; }; echo %S% > $P/sport-style && echo DA CHON GIAO DIEN: $(cat $P/sport-style)'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Neu HUD khong doi sau vai giay: worker tren xe la ban cu, chay cai-hud-tx1.bat truoc.
pause

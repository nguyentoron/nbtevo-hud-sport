@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem GO MENU GIAO DIEN: tra lai libShiftLight.so va ShiftLight.xml cu (luu khi cai-menu-giao-dien.bat). Go mat khau root 1 lan.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: bo-menu-giao-dien >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; D=/var/opt/hudsport; [ -f $D/menu-truoc/libShiftLight.so ] || { echo khong co ban cu da luu; exit 1; }; cp $D/menu-truoc/libShiftLight.so $P/libShiftLight.so.cu && cp $D/menu-truoc/ShiftLight.xml $P/ShiftLight.xml.cu && mv -f $P/libShiftLight.so.cu $P/libShiftLight.so && mv -f $P/ShiftLight.xml.cu $P/ShiftLight.xml && rm -rf $D/menu-truoc && echo DA TRA LAI MENU CU'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo Khoi dong lai iDrive: giu nut volume den khi man hinh tat.
pause

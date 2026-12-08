@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem LAY LOG SO VA LOP: sau khi LAI XE voi HUD bitmap da cai (cai-hud-bitmap.bat ban moi), lay cac dong "gear code" (ma so tu hop so) va "tyres raw" (du lieu lop tho) tu log cua HUD. Chi doc. Go mat khau root 1 lan.
echo.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: lay-log-so-lop v1 (chi doc) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; for f in $P/events.old.log $P/events.log /dev/shmem/shiftlight.log; do echo == $f; [ -f $f ] && grep -e \"gear code\" -e \"tyres raw\" -e \"bitmap HUD: rpm\" $f; done; cat /dev/shmem/shiftlight-car'" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. Ket qua trong hud-tool-result.txt
pause

@echo off
rem Double-click: music-list test - big cluster text lines, then the list's icon/bar surfaces. Root password: type it when asked
rem The answers go to list-result.txt in this folder (Claude reads it from there).
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
echo Test like song list (about 90 s) - watch the HUD, note what you see at each step. Type the root password when asked.
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh list ;; *) /bin/ksh /var/opt/hudsport/sport.sh list ;; esac" > "%~dp0list-result.txt"
echo.
type "%~dp0list-result.txt"
echo.
echo Saved: list-result.txt
pause

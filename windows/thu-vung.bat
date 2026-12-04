@echo off
rem Double-click: shows 6 HUD surfaces in turn (7, 11, 14, 15, 13, 22), 7 s each, numbered by 1..6 black stripes
rem The answers go to zones-result.txt in this folder (Claude reads it from there).
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
echo Thu 6 vung (45 giay): khoi trang co 1..6 vach den. Chup anh moi khoi. Type the root password when asked.
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh zones ;; *) /bin/ksh /var/opt/hudsport/sport.sh zones ;; esac" > "%~dp0zones-result.txt"
echo.
type "%~dp0zones-result.txt"
echo.
echo Saved: zones-result.txt
pause

@echo off
rem Double-click: asks the cluster the size of every HUD surface (read-only, nothing is drawn). Root password: type it when asked
rem The answers go to scan-result.txt in this folder (Claude reads it from there).
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
echo Scanning the HUD surfaces (about 15 s). Type the root password when asked.
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh scan ;; *) /bin/ksh /var/opt/hudsport/sport.sh scan ;; esac" > "%~dp0scan-result.txt"
echo.
type "%~dp0scan-result.txt"
echo.
echo Saved: scan-result.txt
pause

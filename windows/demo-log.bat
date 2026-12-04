@echo off
rem Double-click: the demo for 30 s, its output saved to demo-result.txt (for Claude to read). Root password: type it when asked
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
echo Demo for 30 s, output to demo-result.txt. Type the root password when asked.
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh demo 30 ;; *) /bin/ksh /var/opt/hudsport/sport.sh demo 30 ;; esac" > "%~dp0demo-result.txt"
type "%~dp0demo-result.txt"
echo.
echo Saved: demo-result.txt
pause

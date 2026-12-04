@echo off
rem Double-click: records every MOST message for 60 s into trace-result.txt (read-only, nothing is drawn).
rem While it runs: roll the steering-wheel thumb wheel so the music list shows on the HUD, change track, scroll the list.
rem Root password: type it when asked
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
echo Recording the MOST bus for 60 s. Type the root password when asked.
echo After the password: roll the thumb wheel on the steering wheel so the music list shows on the HUD,
echo scroll it up and down, change the track a few times, until the window says it is done.
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh trace 60 ;; *) /bin/ksh /var/opt/hudsport/sport.sh trace 60 ;; esac" > "%~dp0trace-result.txt"
echo.
echo Done: trace-result.txt saved in this folder.
pause

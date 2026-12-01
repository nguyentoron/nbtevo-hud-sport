@echo off
rem Runs sport.sh on the head unit:  run.bat demo | live | text 3 | clear | status | savelog | install | uninstall | ...
rem Double-click helpers: demo.bat, live.bat, clear.bat, status.bat, savelog.bat. Password: ts&SK412
rem Ctrl-C (or Enter) ends a demo / live run and clears the HUD.
rem Fixed values / layout: set GEAR=3, set MODE=4, set BOX=4,0,126,77, set SOFT=40, set HARD=80 (then run.bat ...).
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set E=
if defined GEAR set E=%E% GEAR=%GEAR%
if defined MODE set E=%E% MODE=%MODE%
if defined BOX set E=%E% BOX=%BOX%
if defined SOFT set E=%E% SOFT=%SOFT%
if defined HARD set E=%E% HARD=%HARD%
if defined GAP set E=%E% GAP=%GAP%
if defined LAYOUT set E=%E% LAYOUT=%LAYOUT%
if defined WHITE set E=%E% WHITE=%WHITE%
set ARGS=%*
if "%ARGS%"=="" set ARGS=help
echo sport.sh %ARGS%  on %HU%   (password: ts^&SK412)
echo.
ssh -t %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh %E% %ARGS% ;; *) /bin/ksh /var/opt/hudsport/sport.sh %E% %ARGS% ;; esac"
echo.
echo (ssh ended, code %errorlevel%)
if not defined NOPAUSE pause

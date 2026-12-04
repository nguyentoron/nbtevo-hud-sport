@echo off
rem Copies the sport HUD test kit to the head unit (/var/opt/hudsport on hu-omap). Windows 10/11 (built-in OpenSSH).
rem Two password prompts only: 1) upload one bundle of the 5 files, 2) split it on the head unit and list the result.
rem Usage:  install.bat   (head unit at root@169.254.199.99)   or   install.bat root@169.254.199.119
setlocal enabledelayedexpansion
set HU=root@169.254.199.99
if not "%~1"=="" set HU=%~1
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
cd /d "%~dp0"
set LOG="%~dp0install-log.txt"
echo === install.bat %DATE% %TIME%, head unit %HU% > %LOG%
for /f "tokens=2 delims=@" %%A in ("%HU%") do set IP=%%A
ping -n 3 -w 1500 %IP% >> %LOG% 2>&1
if errorlevel 1 (
  echo The head unit %IP% does not answer a ping: ignition on ^(wait ~1 min after start^), ENET cable in?
  echo NO PING ANSWER >> %LOG%
  goto end
)
rem the bundle: the 5 files back to back; the head unit cuts them apart by size
set CMD=cd /var/opt/hudsport
set OFF=0
set PARTS=
for %%F in (files\sport.sh files\hudsport-worker.so files\libShiftLight.so files\ShiftLight.manifest files\ShiftLight.xml) do (
  set N=%%~zF
  set CMD=!CMD! ^&^& dd if=bundle.bin of=%%~nxF.new bs=1 skip=!OFF! count=!N! ^&^& [ $^(wc -c ^< %%~nxF.new^) -eq !N! ] ^&^& mv %%~nxF.new %%~nxF
  set /a OFF=!OFF!+!N!
  if defined PARTS (set PARTS=!PARTS!+%%F) else (set PARTS=%%F)
  echo %%~nxF %%~zF bytes >> %LOG%
)
copy /b /y !PARTS! bundle.bin > nul
echo bundle %OFF% bytes >> %LOG%
echo.
echo [1/2] Uploading (%OFF% bytes). Type the root password when asked.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'mkdir -p /var/opt/hudsport; cat > /var/opt/hudsport/bundle.bin'" < bundle.bin
if errorlevel 1 (
  echo upload FAILED >> %LOG%
  echo Upload failed: wrong password? Run install.bat again.
  goto end
)
echo upload ok >> %LOG%
echo.
echo [2/2] Unpacking on the head unit. Type the root password again.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c '!CMD! && rm -f bundle.bin && echo UNPACK-OK; ls -l /var/opt/hudsport'" > "%~dp0install-remote.txt"
type "%~dp0install-remote.txt"
type "%~dp0install-remote.txt" >> %LOG%
findstr /c:"UNPACK-OK" "%~dp0install-remote.txt" > nul
if errorlevel 1 (
  echo Unpacking FAILED ^(see above^). >> %LOG%
  echo Unpacking FAILED ^(see above^).
  goto end
)
del bundle.bin
echo DONE >> %LOG%
echo.
echo Done: the kit is on the head unit. Next:  run.bat demo
:end
echo.
pause

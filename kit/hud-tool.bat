@echo off
rem HUD TOOL: shows every zone of the HUD so you can see where each one is. Password: ts&SK412
rem Results are added to hud-tool-result.txt in this folder.
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set OUT=%~dp0hud-tool-result.txt
:menu
cls
echo ============================================================
echo   HUD TOOL: CHECK THE HUD / CLUSTER SURFACES  (password: ts^&SK412)
echo ============================================================
echo   1. Measure the size of every surface (draws nothing, ~15 s)
echo   2. Show 9 picture surfaces IN TURN: 16,19,20 (250x116), 5, 9, 13, 22, 23, 12 - 8 s each
echo        each = outline + square + bars, the number of bars = its place in the list
echo   3. Show ONE surface by number (e.g. 16, 19, 20, 5, 9, 13, 22, 23) for 20 s
echo   4. Show TEXT in text surface 2, 3 or 4 for 20 s
echo   5. Clear the HUD
echo   6. Turn the sport HUD back on (after testing)
echo  18. RESTART iDrive + sport HUD on (if the HUD is gone and 6 does not help; screen dark ~1 min)
echo   7. Try 16 colours (the text line says MAU n = colour n; note which show nothing, which are white)
echo   8. Watch sizes for 40 s: meanwhile OPEN THE MUSIC LIST on the HUD a few times (steering wheel roller)
echo   9. Search iDrive for TYRE PRESSURE data names (a few minutes, draws nothing)
echo  10. Show the extra car data the app receives (after installing the app and restarting iDrive)
echo  11. Read the tyre data from the car (MOST 05.00, read-only, ~30 s)
echo  12. Quick read of TYRE PRESSURE + TEMPERATURE (5 s; run right after driving)
echo  13. Preview the TYRE SCREEN on the HUD (made-up numbers, 30 s)
echo  14. Record the CLUSTER's MOST messages for 90 s (read-only). Meanwhile: switch the HUD
echo        Standard / M View a few times, change Comfort/Sport/Sport+, then send the result file
echo  15. Get the CLUSTER LOG the app keeps by itself (read-only)
echo  16. Draw the REV screen (made-up revs) into the big 250x116 surfaces - WATCH THE CLUSTER and HUD, 40 s
echo  17. Draw the TYRE screen (made-up numbers) into the big 250x116 surfaces - WATCH THE CLUSTER and HUD, 40 s
echo  19. Try COLOUR PICTURES (bitmaps) on each surface, 8 s each: WATCH THE HUD and CLUSTER,
echo        note which numbered card shows and where (best done once more while the BMW navigation guides)
echo  20. Draw the REV screen as a PICTURE on one surface (after 19), 30 s
echo   0. Exit
echo ============================================================
set C=
set /p C=Choose a number: 
if "%C%"=="1" set CMD=scan& goto go
if "%C%"=="2" set CMD=zones& goto go
if "%C%"=="3" goto one
if "%C%"=="4" goto text
if "%C%"=="5" set CMD=clear& goto go
if "%C%"=="6" set CMD=on& goto go
if "%C%"=="7" set CMD=colours 4& goto go
if "%C%"=="8" set CMD=watch 40& goto go
if "%C%"=="9" set CMD=props& goto go2
if "%C%"=="10" set CMD=extra& goto go2
if "%C%"=="11" set CMD=rdc& goto go
if "%C%"=="12" set CMD=tyre& goto go
if "%C%"=="13" set CMD=tyredemo 30& goto go
if "%C%"=="14" set CMD=trace 90& goto go
if "%C%"=="15" set CMD=kombilog& goto go2
if "%C%"=="18" set CMD=restart& goto go2
if "%C%"=="19" set CMD=bmp& goto go
if "%C%"=="20" goto bs
if "%C%"=="16" goto kv
if "%C%"=="17" goto kt
if "%C%"=="0" goto :eof
goto menu
:bs
set Z=
set /p Z=Surface that showed a picture in 19 (e.g. 5): 
if "%Z%"=="" goto menu
set CMD=bmpsport %Z% 30
goto go
:kv
set Z=
set /p Z=Surfaces (Enter = 19,20 + frame 16): 
if "%Z%"=="" set Z=19,20,16
set CMD=kombidemo %Z% 40
goto go
:kt
set Z=
set /p Z=Surfaces (Enter = 19,20 + frame 16): 
if "%Z%"=="" set Z=19,20,16
set CMD=kombityre %Z% 40
goto go
:one
set Z=
set /p Z=Surface number (e.g. 13): 
if "%Z%"=="" goto menu
set CMD=zone %Z% 20
goto go
:text
set Z=
set /p Z=Text surface (2, 3 or 4): 
set T=
set /p T=Text to show (ASCII, _ for a space, e.g. SPORT+_6500): 
if "%T%"=="" set T=SPORT+_6500
set CMD=say %Z% %T% 20
goto go
:go2
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: %CMD% >> "%OUT%"
ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh %CMD% ;; *) /bin/ksh /var/opt/hudsport/sport.sh %CMD% ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Done. The result was added to hud-tool-result.txt
pause
goto menu
:go
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: %CMD% >> "%OUT%"
echo Running: %CMD%   (watch the HUD)
if "%CMD%"=="on" (
  ssh %SSHO% %HU% "case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh on ;; *) /bin/ksh /var/opt/hudsport/sport.sh on ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
) else (
  ssh %SSHO% %HU% "S=/var/opt/hudsport/sport.sh; case $(uname -n) in hu-jacinto*) on -f hu-omap /bin/ksh $S stop; sleep 2; on -f hu-omap /bin/ksh $S %CMD% ;; *) /bin/ksh $S stop; sleep 2; /bin/ksh $S %CMD% ;; esac" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
)
echo.
echo Done. The result was added to hud-tool-result.txt
pause
goto menu

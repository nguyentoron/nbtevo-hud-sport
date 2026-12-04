@echo off
rem Double-click: sets the colour number used for "white" (from colours.bat), by day and at night.
setlocal
set /p WD=Mau trang ban ngay (so, vd 6): 
set /p WN=Mau trang ban dem (so, Enter = giong ban ngay): 
if "%WN%"=="" set WN=%WD%
set NOPAUSE=1
call "%~dp0run.bat" set white %WD% %WN%
echo Da luu. Khoi dong lai iDrive hoac chay demo-seg.bat de xem.
pause

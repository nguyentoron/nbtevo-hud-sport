@echo off
rem Double-click: sets the length of the rev bar (characters, 8..44; default 32)
setlocal
set /p BL=Do dai dai vong tua (so ky tu 8..44, mac dinh 32): 
set NOPAUSE=1
call "%~dp0run.bat" set bar %BL%
echo Da luu. Khoi dong lai iDrive hoac chay demo.bat de xem.
pause

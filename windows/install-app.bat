@echo off
rem Double-click: installs the sport HUD as an iDrive app (My Vehicle - Shift Light). Then restart iDrive.
echo This installs the sport HUD into iDrive. Afterwards restart iDrive: hold the volume knob until the screen goes dark.
echo Close this window now to cancel.
pause
call "%~dp0run.bat" install

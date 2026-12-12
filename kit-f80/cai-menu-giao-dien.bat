@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem THEM "Giao dien: M / Duong cong" VA "HUD: Nhiet do dau/nuoc" VAO MENU iDrive (My Vehicle - Shift Light). Thay libShiftLight.so va ShiftLight.xml,
rem ban cu luu o /var/opt/hudsport/menu-truoc/ (go lai: bo-menu-giao-dien.bat). Sau do khoi dong lai iDrive.
for %%A in (files\libShiftLight.so) do set NL=%%~zA
for %%A in (files\ShiftLight.xml) do set NX=%%~zA
echo.
echo [1/2] Chep ShiftLight.xml len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'mkdir -p /var/opt/hudsport; cat > /var/opt/hudsport/ShiftLight.xml.moi'" < files\ShiftLight.xml
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] Chep libShiftLight.so va cai vao menu. Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: cai-menu-giao-dien >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'P=/var/opt/hmi/data/ID5/Plugins/ShiftLight; D=/var/opt/hudsport; cat > $D/libShiftLight.so.moi; [ -d $P ] || { echo chua cai app ShiftLight; exit 1; }; [ $(wc -c < $D/libShiftLight.so.moi) -eq %NL% ] && [ $(wc -c < $D/ShiftLight.xml.moi) -eq %NX% ] || { echo file chep thieu, chay lai; exit 1; }; [ -f $D/menu-truoc/libShiftLight.so ] || { mkdir -p $D/menu-truoc && cp $P/libShiftLight.so $P/ShiftLight.xml $D/menu-truoc/; }; cp $D/libShiftLight.so.moi $P/libShiftLight.so.moi && cp $D/ShiftLight.xml.moi $P/ShiftLight.xml.moi && chmod 755 $P/libShiftLight.so.moi && mv -f $P/libShiftLight.so.moi $P/libShiftLight.so && mv -f $P/ShiftLight.xml.moi $P/ShiftLight.xml && echo DA CAI MENU GIAO DIEN; ls -l $P/libShiftLight.so $P/ShiftLight.xml'" < files\libShiftLight.so 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Bay gio khoi dong lai iDrive (xe dung yen): giu nut volume den khi man hinh tat. Khoang 1 phut sau,
echo vao My Vehicle - Shift Light se thay "Giao dien: M", "Giao dien: Duong cong" va "HUD: Nhiet do dau/nuoc".
pause

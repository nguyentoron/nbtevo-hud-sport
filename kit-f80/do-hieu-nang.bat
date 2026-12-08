@echo off
setlocal
if "%HU%"=="" set HU=root@169.254.199.99
set SSHO=-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o MACs=hmac-sha1,hmac-md5,hmac-sha2-256,hmac-sha2-512 -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 -o Ciphers=+aes128-cbc,aes256-cbc,3des-cbc
set PICK=case $(uname -n) in hu-jacinto*) O='on -f hu-omap' ;; *) O= ;; esac;
set OUT=%~dp0hud-tool-result.txt
cd /d "%~dp0"
rem DO HIEU NANG NBT (CHI DOC): CPU va RAM cua HUD va cua iDrive khi HUD chay (A) va khi tat (B). Khoang 3 phut. NO MAY, de HUD hien vong tua. Go mat khau root 2 lan.
echo.
echo [1/2] Chep script len xe. Go mat khau root.
ssh %SSHO% %HU% "%PICK% $O /bin/ksh -c 'cat > /var/opt/hudsport/hieu-nang.sh'" < files\hieu-nang.sh
if errorlevel 1 (
  echo Chep that bai: sai mat khau? Chay lai.
  pause
  goto :eof
)
echo.
echo [2/2] Khoang 3 phut: 1.5 phut HUD chay (dap ga nhe vai lan), 1.5 phut HUD tat. Go mat khau root lan nua.
echo.>> "%OUT%"
echo ===== %date% %time%  lenh: do-hieu-nang v1 (chi doc) >> "%OUT%"
ssh %SSHO% %HU% "%PICK% $O /bin/ksh /var/opt/hudsport/hieu-nang.sh" 2>&1 | powershell -NoProfile -Command "$input | Tee-Object -Append -FilePath '%OUT%'"
echo.
echo Xong. Ket qua trong hud-tool-result.txt
pause

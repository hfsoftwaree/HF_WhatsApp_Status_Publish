@echo off
setlocal EnableExtensions

:: --------------------------------------------------
:: Roda a partir de uma copia em %TEMP% para conseguir
:: apagar a propria pasta de instalacao (inclusive este arquivo)
:: --------------------------------------------------

if /i not "%~1"=="/run" (
    copy /y "%~f0" "%TEMP%\HF_Uninstall_Run.bat" >nul
    start "" "%TEMP%\HF_Uninstall_Run.bat" /run
    exit /b
)

cd /d "%TEMP%"

title HF WhatsApp Status Publisher - Desinstalacao

set "DEST=C:\HF_WhatsApp"

echo ==================================================
echo       HF WHATSAPP STATUS PUBLISHER
echo       Desinstalador
echo ==================================================
echo.
echo Sera removido:
echo   - A pasta %DEST%
echo     (inclui Status, Publicados, Erros, Logs, Config
echo      e a sessao do WhatsApp em Perfil_WhatsApp)
echo   - O atalho da area de trabalho
echo.
echo ATENCAO: imagens e videos dentro de %DEST% serao apagados.
echo.

choice /c SN /n /m "Deseja continuar com a desinstalacao? (S/N): "
if errorlevel 2 goto CANCELAR

:: --------------------------------------------------
:: 1. ENCERRAR PROCESSOS
:: --------------------------------------------------

echo.
echo [1/5] Encerrando processos em execucao...

powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*HF_WhatsApp*' -and $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

timeout /t 2 /nobreak >nul

:: --------------------------------------------------
:: 2. REMOVER ATALHO
:: --------------------------------------------------

echo.
echo [2/5] Removendo atalho da area de trabalho...

powershell -NoProfile -ExecutionPolicy Bypass -Command "$l = Join-Path ([Environment]::GetFolderPath('Desktop')) 'HF WhatsApp Status.lnk'; if (Test-Path $l) { Remove-Item $l -Force; Write-Host 'Atalho removido.' } else { Write-Host 'Atalho nao encontrado.' }"

:: --------------------------------------------------
:: 3. REMOVER PLAYWRIGHT E CHROMIUM (OPCIONAL)
:: --------------------------------------------------

echo.
echo [3/5] Playwright e Chromium
echo.
echo O Chromium do Playwright fica em %LOCALAPPDATA%\ms-playwright.
echo Se voce usa Playwright em outros projetos, responda N.
echo.

choice /c SN /n /m "Remover Playwright e Chromium? (S/N): "
if errorlevel 2 goto PULAR_PLAYWRIGHT

python -m pip uninstall -y playwright >nul 2>&1

if exist "%LOCALAPPDATA%\ms-playwright" (
    rd /s /q "%LOCALAPPDATA%\ms-playwright"
    echo Chromium do Playwright removido.
) else (
    echo Pasta do Chromium nao encontrada.
)

:PULAR_PLAYWRIGHT

:: --------------------------------------------------
:: 4. REMOVER PYTHON (OPCIONAL)
:: --------------------------------------------------

echo.
echo [4/5] Python
echo.
echo O instalador instalou a ultima versao estavel do Python
echo para o usuario atual. Se outros programas usam Python
echo neste computador, responda N.
echo.

choice /c SN /n /m "Remover o Python mais recente instalado? (S/N): "
if errorlevel 2 goto PULAR_PYTHON

powershell -NoProfile -ExecutionPolicy Bypass -Command "$k = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match '^Python \d+\.\d+\.\d+' -and $_.Publisher -eq 'Python Software Foundation' } | Sort-Object { [version]$_.DisplayVersion } -Descending | Select-Object -First 1; if (-not $k) { Write-Host 'Python nao encontrado.'; exit 0 }; Write-Host ('Desinstalando ' + $k.DisplayName + '...'); if ($k.QuietUninstallString) { $u = $k.QuietUninstallString } else { $u = $k.UninstallString + ' /quiet' }; cmd /c $u; Write-Host 'Python removido.'"

:PULAR_PYTHON

:: --------------------------------------------------
:: 5. REMOVER PASTA DE INSTALACAO E TEMPORARIOS
:: --------------------------------------------------

echo.
echo [5/5] Removendo pasta de instalacao...

if exist "%TEMP%\HF_Python_Path.txt" del /q "%TEMP%\HF_Python_Path.txt"
del /q "%TEMP%\python-*-amd64.exe" >nul 2>&1
del /q "%TEMP%\python-*-arm64.exe" >nul 2>&1

if exist "%DEST%" rd /s /q "%DEST%"

if exist "%DEST%" (
    timeout /t 3 /nobreak >nul
    rd /s /q "%DEST%"
)

if exist "%DEST%" (
    echo.
    echo ERRO: nao foi possivel apagar %DEST%.
    echo Feche o WhatsApp/Chromium e programas que usem a pasta
    echo e execute o desinstalador novamente.
    echo.
    pause
    exit /b 1
)

echo Pasta removida.

echo.
echo ==================================================
echo          DESINSTALACAO CONCLUIDA!
echo ==================================================
echo.
pause
(goto) 2>nul & del "%~f0" & exit /b 0

:CANCELAR
echo.
echo Desinstalacao cancelada. Nada foi removido.
echo.
pause
exit /b 0

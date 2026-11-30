@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
cd /d "%~dp0"
title Dami TV - http-версия на surge.sh
echo ============================================================
echo  Dami TV: публикую копию приложения, открываемую по http
echo ============================================================
if not exist index.html (echo [ОШИБКА] Запускайте из папки приложения. & pause & exit /b 1)
where node >nul 2>nul
if errorlevel 1 (
  where winget >nul 2>nul || (echo [ОШИБКА] Нет winget. Установите Node.js с nodejs.org и запустите файл снова. & pause & exit /b 1)
  echo Устанавливаю Node.js...
  winget install --id OpenJS.NodeJS.LTS -e --silent --accept-package-agreements --accept-source-agreements
  echo Готово. Закройте это окно и запустите файл ещё раз.
  pause & exit /b 0
)
set "KD=%APPDATA%\DamiTV"
if not exist "%KD%" mkdir "%KD%"
set "NAME="
if exist "%KD%\surge-name.txt" set /p NAME=<"%KD%\surge-name.txt"
if "!NAME!"=="" (
  set "NAME=dami-tv-%RANDOM%%RANDOM%.surge.sh"
  >"%KD%\surge-name.txt" echo !NAME!
)
set "DIR=%TEMP%\dami-http"
if exist "%DIR%" rmdir /s /q "%DIR%"
mkdir "%DIR%"
for %%f in (index.html manifest.webmanifest logo.svg icon-192.png icon-512.png icon-maskable-512.png apple-touch-icon.png sw.js) do copy /y "%%f" "%DIR%\" >nul
echo.
echo Сейчас surge попросит email и пароль: это бесплатная регистрация на surge.sh.
call npx --yes surge "%DIR%" !NAME!
echo.
echo ============================================================
echo  Откройте ИМЕННО http-адрес, не https:
echo      http://!NAME!
echo  Если браузер сам переходит на https, этот хостинг для вашей цели не подходит.
echo  iPhone: Safari - Поделиться - На экран «Домой».
echo  Потом: Настройки - Перенос данных, перенесите источники со старого адреса.
echo ============================================================
echo http://!NAME!| clip
pause

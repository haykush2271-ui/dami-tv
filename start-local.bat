@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Dami TV - локальный сервер
set PORT=8080
where node >nul 2>nul
if errorlevel 1 (
  where winget >nul 2>nul || (echo [ОШИБКА] Нет winget. Установите Node.js с nodejs.org и запустите файл снова. & pause & exit /b 1)
  echo Устанавливаю Node.js...
  winget install --id OpenJS.NodeJS.LTS -e --silent --accept-package-agreements --accept-source-agreements
  echo Готово. Закройте это окно и запустите файл ещё раз.
  pause & exit /b 0
)
echo ============================================================
echo  Dami TV с локальным прокси: потоки запрашиваются с вашего IP, как на ТВ.
echo  На этом компьютере откройте в браузере: http://localhost:8080
echo  На iPhone в той же Wi-Fi сети откройте в Safari один из адресов:
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /C:"IPv4"') do (
  for /f "tokens=*" %%b in ("%%a") do echo       http://%%b:%PORT%
)
echo  Затем Поделиться - На экран «Домой».
echo  Если Windows спросит про брандмауэр, разрешите доступ для частных сетей.
echo  Не закрывайте это окно, пока пользуетесь приложением.
echo ============================================================
node local-server.js
pause

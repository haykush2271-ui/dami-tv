@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
cd /d "%~dp0"
title Dami TV - http-адрес приложения
echo ============================================================
echo  Dami TV: делаю адрес, который открывается по http
echo ============================================================

set "NEED=0"
where gh >nul 2>nul || set "NEED=1"
where git >nul 2>nul || set "NEED=1"
if "!NEED!"=="0" gh auth status >nul 2>nul || set "NEED=1"
if not exist .git set "NEED=1"
if "!NEED!"=="1" (
  echo [ОШИБКА] Сначала запустите install-dami-tv.bat: он ставит нужные программы,
  echo входит в GitHub и публикует сайт. Потом запустите этот файл снова.
  pause & exit /b 1
)

for /f %%i in ('gh api user --jq .login') do set "GHUSER=%%i"
set "REPO=dami-tv"
set "KD=%APPDATA%\DamiTV"
if not exist "%KD%" mkdir "%KD%"

set "DOM="
if exist "%KD%\http-domain.txt" set /p DOM=<"%KD%\http-domain.txt"
if "!DOM!"=="" (
  set "DOM=dami-%RANDOM%%RANDOM%.185.199.108.153.nip.io"
  >"%KD%\http-domain.txt" echo !DOM!
)
echo Адрес: http://!DOM!

>CNAME echo !DOM!
git add -A
git -c user.name=%GHUSER% -c user.email=%GHUSER%@users.noreply.github.com commit -m "http domain" >nul 2>nul
git push origin main --force
if errorlevel 1 (echo [ОШИБКА] Не удалось отправить файлы на GitHub. & pause & exit /b 1)

echo.
echo Привязываю адрес к сайту и отключаю принудительный https...
gh api -X PUT repos/%GHUSER%/%REPO%/pages -f "cname=!DOM!" -f "source[branch]=main" -f "source[path]=/"
timeout /t 15 /nobreak >nul
gh api -X PUT repos/%GHUSER%/%REPO%/pages -f "cname=!DOM!" -F https_enforced=false

echo.
echo Жду, пока адрес заработает. Это занимает от 1 до 10 минут...
set "CODE=0"
for /l %%n in (1,1,30) do (
  for /f %%c in ('powershell -NoProfile -Command "try{[int](Invoke-WebRequest -UseBasicParsing -MaximumRedirection 0 -Uri 'http://!DOM!/').StatusCode}catch{if($_.Exception.Response){[int]$_.Exception.Response.StatusCode}else{0}}"') do set "CODE=%%c"
  echo   проверка %%n: ответ !CODE!
  if "!CODE!"=="200" goto :ok
  timeout /t 20 /nobreak >nul
)
echo.
echo ============================================================
echo  Адрес пока не открылся по http ^(последний ответ: !CODE!^).
echo  301 или 302 значит, что GitHub перенаправляет на https.
echo  Откройте на GitHub: репозиторий dami-tv - Settings - Pages и снимите
echo  галочку Enforce HTTPS, если она есть. Адрес: http://!DOM!
echo  Если не получится, запустите start-local.bat: он работает дома без интернета.
echo ============================================================
pause
exit /b 1

:ok
echo http://!DOM!| clip
echo.
echo ============================================================
echo  ГОТОВО. Откройте именно этот адрес, с http, не https:
echo      http://!DOM!
echo  Адрес скопирован в буфер обмена.
echo  iPhone: Safari - Поделиться - На экран «Домой».
echo  Источники и избранное перенесите так: в старом приложении
echo  Настройки - Перенос данных - Скопировать, в новом вставьте и импортируйте.
echo ============================================================
pause

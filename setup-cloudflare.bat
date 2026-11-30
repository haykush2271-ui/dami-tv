@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
cd /d "%~dp0"
title Dami TV - прокси на Cloudflare
echo ============================================================
echo  Dami TV: создаю бесплатный прокси для потоков на Cloudflare
echo ============================================================
if not exist proxy-worker.js (
  echo [ОШИБКА] Рядом нет файла proxy-worker.js. Запускайте из папки приложения.
  pause & exit /b 1
)

where node >nul 2>nul
if errorlevel 1 (
  where winget >nul 2>nul || (echo [ОШИБКА] Нет winget. Установите Node.js с nodejs.org и запустите файл снова. & pause & exit /b 1)
  echo Устанавливаю Node.js...
  winget install --id OpenJS.NodeJS.LTS -e --silent --accept-package-agreements --accept-source-agreements
  echo.
  echo Node.js установлен. ЗАКРОЙТЕ это окно и запустите файл ещё раз.
  pause & exit /b 0
)

set "WD=%TEMP%\dami-worker"
if not exist "%WD%" mkdir "%WD%"
set "KD=%APPDATA%\DamiTV"
if not exist "%KD%" mkdir "%KD%"

set "KEY="
if exist "%KD%\proxy-key.txt" set /p KEY=<"%KD%\proxy-key.txt"
if "!KEY!"=="" (
  for /f %%i in ('powershell -NoProfile -Command "[guid]::NewGuid().ToString('N')"') do set "KEY=%%i"
  >"%KD%\proxy-key.txt" echo !KEY!
)

powershell -NoProfile -Command "$t=[IO.File]::ReadAllText('proxy-worker.js'); $t=$t.Replace('REPLACE_WITH_YOUR_KEY','!KEY!'); [IO.File]::WriteAllText('%WD%\worker.js',$t,(New-Object Text.UTF8Encoding $false))"
>"%WD%\wrangler.toml" (
  echo name = "dami-proxy"
  echo main = "worker.js"
  echo compatibility_date = "2024-11-01"
)

cd /d "%WD%"
call npx --yes wrangler whoami > who.txt 2>&1
findstr /I /C:"not authenticated" who.txt >nul
if not errorlevel 1 (
  echo.
  echo Сейчас откроется браузер: войдите в Cloudflare или зарегистрируйтесь бесплатно, затем нажмите Allow.
  call npx --yes wrangler login
)

echo.
echo Публикую прокси. Если спросит имя поддомена workers.dev, введите любое, латиницей.
powershell -NoProfile -Command "npx --yes wrangler deploy 2>&1 | Tee-Object -FilePath deploy.txt"

set "URL="
for /f %%u in ('powershell -NoProfile -Command "$m=Select-String -Path deploy.txt -Pattern 'https://\S+workers\.dev'; if($m){$m[0].Matches[0].Value}"') do set "URL=%%u"
if "!URL!"=="" (
  echo.
  echo [ОШИБКА] Не удалось получить адрес Worker. Прочитайте сообщения выше.
  pause & exit /b 1
)

timeout /t 5 /nobreak >nul
for /f %%c in ('powershell -NoProfile -Command "try{[int](Invoke-WebRequest -UseBasicParsing -Uri '!URL!/?k=!KEY!&url=https://example.com').StatusCode}catch{0}"') do set "CODE=%%c"

set "PROXY=!URL!/?k=!KEY!&url="
echo|set /p="!PROXY!"|clip
>"%USERPROFILE%\Desktop\dami-proxy.txt" echo !PROXY!

echo.
echo ============================================================
echo  ГОТОВО. Проверка прокси: код !CODE! ^(200 - работает^)
echo.
echo  Адрес прокси скопирован в буфер обмена и сохранён на рабочем
echo  столе в файле dami-proxy.txt:
echo  !PROXY!
echo.
echo  На iPhone, в приложении Dami TV:
echo   Источники - Настройки - Адрес CORS-прокси - вставьте адрес.
echo  Отправьте адрес себе на телефон, например, через Заметки или мессенджер.
echo  Больше ничего включать не нужно: для http-потоков прокси включится сам.
echo ============================================================
pause

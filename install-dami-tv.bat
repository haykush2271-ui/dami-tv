@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
cd /d "%~dp0"
title Установка Dami TV
set REPO=dami-tv

if not exist index.html (
  echo [ОШИБКА] Положите этот файл в папку, где лежит index.html, и запустите снова.
  pause & exit /b 1
)

where winget >nul 2>nul || (echo [ОШИБКА] Не найден winget. Обновите "Установщик приложений" в Microsoft Store. & pause & exit /b 1)

where git >nul 2>nul
if errorlevel 1 (
  echo Устанавливаю Git...
  winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
  set NEED_RESTART=1
)
where gh >nul 2>nul
if errorlevel 1 (
  echo Устанавливаю GitHub CLI...
  winget install --id GitHub.cli -e --silent --accept-package-agreements --accept-source-agreements
  set NEED_RESTART=1
)
if defined NEED_RESTART (
  echo.
  echo Программы установлены. ЗАКРОЙТЕ это окно и запустите файл ещё раз.
  pause & exit /b 0
)

gh auth status >nul 2>nul
if errorlevel 1 (
  echo.
  echo Сейчас откроется браузер: войдите в GitHub ^(или зарегистрируйтесь^) и подтвердите код.
  gh auth login -h github.com -p https -w
  if errorlevel 1 (echo [ОШИБКА] Вход не выполнен. & pause & exit /b 1)
)

for /f %%i in ('gh api user --jq .login') do set GHUSER=%%i
if "%GHUSER%"=="" (echo [ОШИБКА] Не удалось получить имя пользователя. & pause & exit /b 1)
echo Аккаунт GitHub: %GHUSER%

if not exist .git git init -b main >nul
git add -A
git -c user.name=%GHUSER% -c user.email=%GHUSER%@users.noreply.github.com commit -m "Dami TV" >nul 2>nul

gh repo view %GHUSER%/%REPO% >nul 2>nul
if errorlevel 1 (
  echo Создаю репозиторий %REPO%...
  gh repo create %REPO% --public --source=. --remote=origin --push
) else (
  echo Репозиторий уже есть, обновляю...
  git remote remove origin >nul 2>nul
  git remote add origin https://github.com/%GHUSER%/%REPO%.git
  git push -u origin main --force
)
if errorlevel 1 (echo [ОШИБКА] Не удалось отправить файлы. & pause & exit /b 1)

echo Включаю GitHub Pages...
gh api -X POST repos/%GHUSER%/%REPO%/pages -f "source[branch]=main" -f "source[path]=/" >nul 2>nul

set URL=https://%GHUSER%.github.io/%REPO%/
echo.
echo ============================================================
echo  ГОТОВО. Адрес приложения ^(заработает через 1-2 минуты^):
echo  %URL%
echo ============================================================
echo  Телефон: откройте адрес и установите ^(iPhone: Safari - Поделиться - На экран Домой;
echo  Android: Chrome - меню - Установить приложение^).
echo  Компьютер: значок установки в адресной строке Chrome/Edge.
echo %URL%| clip
echo  Адрес скопирован в буфер обмена.
timeout /t 60 /nobreak >nul
start "" "%URL%"
pause

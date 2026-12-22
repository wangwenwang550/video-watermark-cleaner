@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"

set "REPO_NAME=video-watermark-cleaner"

echo === GitHub auto publish + cloud APK build ===
echo.
echo Before running, create a GitHub Personal Access Token (classic):
echo   GitHub -^> Settings -^> Developer settings -^> Personal access tokens
echo   -^> Tokens (classic) -^> Generate new token -^> check scopes: repo, workflow
echo.

set "GIT_EXE="
where git >nul 2>nul
if not errorlevel 1 set "GIT_EXE=git"
if not defined GIT_EXE if exist "%USERPROFILE%\.workbuddy\binaries\PortableGit\versions\1.3.0\cmd\git.exe" set "GIT_EXE=%USERPROFILE%\.workbuddy\binaries\PortableGit\versions\1.3.0\cmd\git.exe"
if not defined GIT_EXE if exist "C:\Program Files\Git\cmd\git.exe" set "GIT_EXE=C:\Program Files\Git\cmd\git.exe"
if not defined GIT_EXE if exist "C:\Program Files (x86)\Git\cmd\git.exe" set "GIT_EXE=C:\Program Files (x86)\Git\cmd\git.exe"
if not defined GIT_EXE (
  echo [ERROR] git.exe not found. Install Git for Windows, then re-run.
  pause
  exit /b 1
)
echo [INFO] Using git: %GIT_EXE%
"%GIT_EXE%" config --local http.schannelCheckRevoke false

set /p "GH_USER=GitHub username: "
echo.
for /f "usebackq delims=" %%T in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0read_token.ps1"`) do set "GH_TOKEN=%%T"
if not defined GH_TOKEN (
  echo [ERROR] Token is empty.
  pause
  exit /b 1
)

echo.
echo [1/3] Checking repository %REPO_NAME% ...
curl -s --ssl-no-revoke -o "%TEMP%\gh_repo_check.json" -w "%%{http_code}" ^
  -u "%GH_USER%:%GH_TOKEN%" -H "Accept: application/vnd.github+json" ^
  "https://api.github.com/repos/%GH_USER%/%REPO_NAME%" > "%TEMP%\gh_code.txt"
set /p "HTTP_CODE=" < "%TEMP%\gh_code.txt"

if "%HTTP_CODE%"=="200" (
  echo [OK] Repository already exists, will push to it.
) else (
  echo Creating repository ...
  > "%TEMP%\gh_repo.json" echo {"name":"%REPO_NAME%","public":true}
  curl -s --ssl-no-revoke -X POST -u "%GH_USER%:%GH_TOKEN%" ^
    -H "Accept: application/vnd.github+json" ^
    -d @"%TEMP%\gh_repo.json" ^
    https://api.github.com/user/repos -o "%TEMP%\gh_create_resp.json"
  findstr /C:"full_name" "%TEMP%\gh_create_resp.json" >nul
  if errorlevel 1 (
    echo [ERROR] Could not create repository. GitHub response:
    type "%TEMP%\gh_create_resp.json"
    echo.
    pause
    exit /b 1
  )
  echo [OK] Repository created.
)

echo [2/3] Pushing code to GitHub ...
"%GIT_EXE%" remote remove origin 2>nul
"%GIT_EXE%" remote add origin "https://%GH_USER%:%GH_TOKEN%@github.com/%GH_USER%/%REPO_NAME%.git"
echo [INFO] Local network cannot check cert revocation; skipping TLS verify for this push only.
"%GIT_EXE%" -c http.sslVerify=false push -u origin main
if errorlevel 1 goto fail
"%GIT_EXE%" remote set-url origin "https://github.com/%GH_USER%/%REPO_NAME%.git"

echo [3/3] Triggering cloud APK build ...
> "%TEMP%\gh_dispatch.json" echo {"ref":"main"}
curl -s --ssl-no-revoke -X POST -u "%GH_USER%:%GH_TOKEN%" ^
  -H "Accept: application/vnd.github+json" ^
  -d @"%TEMP%\gh_dispatch.json" ^
  "https://api.github.com/repos/%GH_USER%/%REPO_NAME%/actions/workflows/build-apk.yml/dispatches" ^
  -o "%TEMP%\gh_dispatch_resp.txt"

del "%TEMP%\gh_repo.json" "%TEMP%\gh_dispatch.json" "%TEMP%\gh_repo_check.json" "%TEMP%\gh_code.txt" 2>nul

echo.
echo [OK] Watch the build and download the APK here:
echo   https://github.com/%GH_USER%/%REPO_NAME%/actions
echo.
echo Wait about 3-8 minutes, then click the run -^> Artifacts -^> app-release-apk
echo If the auto trigger did not start, click Build Android APK -^> Run workflow on that page.
pause
exit /b 0

:fail
echo.
echo [FAILED] Check the error above and send it for help.
pause
exit /b 1

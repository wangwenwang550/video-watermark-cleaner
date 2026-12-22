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

set /p "GH_USER=GitHub username: "
set /p "GH_TOKEN=Personal access token: "

echo.
echo [1/3] Creating repository %REPO_NAME% ...
> "%TEMP%\gh_repo.json" echo {"name":"%REPO_NAME%","public":true}
curl -s --ssl-no-revoke -X POST -u "%GH_USER%:%GH_TOKEN%" ^
  -H "Accept: application/vnd.github+json" ^
  -d @"%TEMP%\gh_repo.json" ^
  https://api.github.com/user/repos -o "%TEMP%\gh_create_resp.json"

findstr /C:"full_name" "%TEMP%\gh_create_resp.json" >nul
if errorlevel 1 (
  echo [NOTE] Repo may already exist, or token / scopes are invalid.
  echo Response from GitHub:
  type "%TEMP%\gh_create_resp.json"
  echo.
)

echo [2/3] Pushing code to GitHub ...
git remote remove origin 2>nul
git remote add origin "https://%GH_USER%:%GH_TOKEN%@github.com/%GH_USER%/%REPO_NAME%.git"
git push -u origin main
if errorlevel 1 goto fail
git remote set-url origin "https://github.com/%GH_USER%/%REPO_NAME%.git"

echo [3/3] Triggering cloud APK build ...
> "%TEMP%\gh_dispatch.json" echo {"ref":"main"}
curl -s --ssl-no-revoke -X POST -u "%GH_USER%:%GH_TOKEN%" ^
  -H "Accept: application/vnd.github+json" ^
  -d @"%TEMP%\gh_dispatch.json" ^
  "https://api.github.com/repos/%GH_USER%/%REPO_NAME%/actions/workflows/build-apk.yml/dispatches" ^
  -o "%TEMP%\gh_dispatch_resp.txt"

del "%TEMP%\gh_repo.json" "%TEMP%\gh_dispatch.json" 2>nul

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

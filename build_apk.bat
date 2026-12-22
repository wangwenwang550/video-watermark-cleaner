@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"

where flutter >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Flutter not found in PATH.
  echo Install Flutter SDK, extract to C:\flutter, add C:\flutter\bin to PATH, then re-run.
  pause
  exit /b 1
)

if not exist "android\gradlew.bat" (
  echo [1/4] Generating Android scaffold...
  if not exist "_delivered" mkdir "_delivered"
  copy /Y "android\app\src\main\AndroidManifest.xml" "_delivered\AndroidManifest.xml" >nul
  copy /Y "android\app\build.gradle" "_delivered\build.gradle" >nul
  copy /Y "android\app\src\main\kotlin\com\example\douyin_watermark_cleaner\MainActivity.kt" "_delivered\MainActivity.kt" >nul

  call flutter create --org com.example --project-name douyin_watermark_cleaner _scaffold
  if errorlevel 1 goto fail

  xcopy /E /I /Y "_scaffold\android" "android" >nul
  if errorlevel 1 goto fail

  copy /Y "_delivered\AndroidManifest.xml" "android\app\src\main\AndroidManifest.xml" >nul
  copy /Y "_delivered\build.gradle" "android\app\build.gradle" >nul
  copy /Y "_delivered\MainActivity.kt" "android\app\src\main\kotlin\com\example\douyin_watermark_cleaner\MainActivity.kt" >nul
  rmdir /S /Q "_delivered"
  rmdir /S /Q "_scaffold"
)

echo [2/4] Running flutter pub get...
call flutter pub get
if errorlevel 1 goto fail

echo [3/4] Building release APK...
call flutter build apk --release
if errorlevel 1 goto fail

echo.
echo [OK] APK saved to: build\app\outputs\flutter-apk\app-release.apk
echo Copy it to your phone and install, or run: adb install -r build\app\outputs\flutter-apk\app-release.apk
pause
exit /b 0

:fail
echo.
echo [FAILED] Check the error message above and send it for help.
pause
exit /b 1

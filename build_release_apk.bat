@echo off
echo ===================================================
echo BIRIKIM ZAMANI - Otomatik Test ve Release APK Araci
echo ===================================================
call flutter create --org com.birikimzamani --project-name birikim_zamani .
call flutter pub get
call flutter test
call flutter build apk --release
copy /Y build\app\outputs\flutter-apk\app-release.apk ..\BirikimZamani.apk
echo.
echo Basariyla tamamlandi: BirikimZamani.apk hazir!
pause

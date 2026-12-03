#!/usr/bin/env bash
set -e
echo "==================================================="
echo "BİRİKİM ZAMANI - Otomatik Test ve Release APK Aracı"
echo "==================================================="
flutter create --org com.birikimzamani --project-name birikim_zamani .
flutter pub get
flutter test
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk ../BirikimZamani.apk
echo "Başarıyla tamamlandı: BirikimZamani.apk hazır!"

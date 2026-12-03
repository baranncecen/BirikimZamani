# BUILD_GUIDE.md – BİRİKİM ZAMANI APK Derleme ve İmzalama Rehberi

Bu rehber, `BirikimZamani_Source.zip` kaynak kodlarından doğrudan Android telefonlara kurulabilen imzalı **`BirikimZamani.apk`** dosyasını oluşturmak için gereken tüm adımları içerir.

---

## 1. Bulut Ortamında (Hiçbir Program Kurmadan) Otomatik `BirikimZamani.apk` Üretimi

Proje içerisinde `.github/workflows/build_apk.yml` dosyası hazır olarak yapılandırılmıştır:

1. Yeni bir GitHub deposu (repository) oluşturun ve `BirikimZamani_Source.zip` içindeki dosyaları bu depoya yükleyin.
2. GitHub deponuzda üst menüden **Actions** sekmesine tıklayın.
3. **"Birikim Zamani Release APK Derleme"** iş akışı otomatik olarak çalışacak, önce `flutter test` ile finansal kuralları doğrulayacak ve ardından Release APK derleyecektir.
4. İşlem tamamlandığında sayfanın altındaki **Artifacts** bölümünden **`BirikimZamani-Release-APK`** paketini indirip içindeki **`BirikimZamani.apk`** dosyasını doğrudan Android telefonunuza kurabilirsiniz.

---

## 2. Kendi Bilgisayarınızda (Windows / macOS / Linux) APK Derleme

### Gerekli Yazılımlar
- **Flutter SDK:** 3.24.0 veya üzeri (`flutter --version`)
- **Java JDK:** 17 (`java -version`)
- **Android SDK:** API 34 (Android Studio veya Command-line tools üzerinden)

### Adım Adım Derleme Komutları

1. Kaynak kod klasörünü çıkartın ve terminalde proje dizinine girin:
   ```bash
   cd birikim_zamani_proj
   ```

2. Eksik platform sarmalayıcılarını doğrulayın ve paket bağımlılıklarını indirin:
   ```bash
   flutter create --org com.birikimzamani --project-name birikim_zamani .
   flutter pub get
   ```

3. Finansal hesaplama kurallarını ve SQLite birim testlerini çalıştırın:
   ```bash
   flutter test
   ```

4. **(İsteğe Bağlı) Özel Release Keystore ile İmzalama:**
   Üretim imzası oluşturmak için:
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias birikimzamani
   ```
   Ardından `android/key.properties` dosyasını oluşturun:
   ```properties
   storePassword=SIFRENIZ
   keyPassword=SIFRENIZ
   keyAlias=birikimzamani
   storeFile=upload-keystore.jks
   ```
   *(Not: `key.properties` oluşturulmasa bile `android/app/build.gradle` otomatik olarak kurulabilir imzalı paket üretecek şekilde ayarlanmıştır.)*

5. **Release APK Derleme:**
   ```bash
   flutter build apk --release
   ```

6. Oluşan kurulabilir APK dosyası şu konumdadır:
   ```text
   build/app/outputs/flutter-apk/app-release.apk
   ```
   Bu dosyayı `BirikimZamani.apk` olarak adlandırıp Android telefonunuza aktararak kurabilirsiniz.

# BİRİKİM ZAMANI – Akıllı Kişisel Finans ve Bütçe Yönetimi Uygulaması

**Slogan:** *Paranı yönet, geleceğini planla.*

BİRİKİM ZAMANI; gelirlerinizi, giderlerinizi, kredi ve taksit borçlarınızı, birikim hedeflerinizi ve maaş gününüze kadar olan günlük güvenli harcama limitinizi kuruş hassasiyetinde takip eden, %100 çevrimdışı (offline) çalışabilen Android ve iOS uyumlu kişisel finans asistanıdır.

---

## Öne Çıkan Özellikler

1. **Finansal Kontrol Paneli (Ana Ekran):**
   - Toplam kullanılabilir likit bakiye, nakit toplamı, banka hesapları toplamı, kredi kartı borçları, aylık gelir/gider, maaşa kalan gün, günlük güvenli harcama limiti, ay sonu tahmini bakiye, birikim hedefi ilerlemesi ve yaklaşan zorunlu ödemeler tek ekranda yer alır.
   - **Tek Dokunuşla Hızlı İşlem:** Gelir, gider, hesaplar arası transfer / kredi kartı borç ödemesi, borç ve birikim hedefi aktarımı.

2. **Kuruş Hassasiyetinde Finansal Kurallar (Bölüm 17):**
   - Tüm tutarlar veritabanında `INTEGER` kuruş (Örn: `150,75 ₺ -> 15075`) olarak saklanır; kayan nokta hatası oluşmaz.
   - Hesaplar arası transferler ve birikim aktarımları gelir veya gider olarak **sayılmaz**.
   - Kredi kartı harcaması harcama anında gider yazılır; daha sonra yapılan kredi kartı borç ödemesi banka bakiyesini ve kart borcunu düşürür ancak **çift gider sayılmaz**.
   - Kredi kartı borcu ve kart limiti hiçbir zaman varlık (`totalAssets`) olarak gösterilmez.
   - Silinen veya düzenlenen işlemler ilgili tüm hesap, borç ve birikim hedefi bakiyelerini atomik olarak geri alır.
   - `idempotency_key` kontrolü ile aynı işlemin yanlışlıkla iki kez kaydedilmesi engellenir.

3. **Maaşa Kalan Gün & Günlük Güvenli Harcama Limiti:**
   - Mevcut kullanılabilir paradan maaş gününe kadar olan zorunlu ödemeleri ve birikim hedefleri için bu ay korunması gereken tutarı düşerek günlük harcama tavanınızı otomatik hesaplar ve her harcamada günceller.

4. **Akıllı Bütçe Yönetimi & Harcama Alarmları:**
   - Kategori bazlı aylık harcama limitleri ve `%50 Bilgilendirme`, `%75 Uyarı`, `%90 Ciddi Uyarı`, `%100 Bütçe Aşıldı` görsel barları + yerel bildirim uyarıları.

5. **Ay Sonu Finansal Simülasyon (4 Senaryo):**
   - Mevcut harcama alışkanlığıyla devam, %10 tasarruf, %20 tasarruf ve günlük limitte kalma senaryoları.

6. **Akıllı Finans Asistanı (Hibrit AI + Yerel Çevrimdışı Motor):**
   - İnternet bağlantısı olmasa dahi uygulamadaki gerçek SQLite verilerini analiz ederek *"Bu ay ne kadar harcadım?"*, *"Maaşıma kadar ne kadar harcayabilirim?"*, *"Bütün borçlarımı ödersem ne kadar param kalır?"* gibi soruları yanıtlar. İsteğe bağlı olarak `FlutterSecureStorage` üzerinden Gemini API anahtarı tanımlanabilir.

7. **Raporlama, PDF/Excel Çıktısı ve JSON Yedekleme:**
   - Günlük, haftalık, aylık, yıllık grafikler (`fl_chart`), PDF ve `.xlsx` dışa aktarma, otomatik yerel yedekleme ve tek tıkla JSON yedek geri yükleme.

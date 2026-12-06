# Atölye Günlük

Teknik ekiplerin günlük arızalarını, tamamlanan ve bekleyen işlerini ve kişisel notlarını
takip ettiği, **internet gerektirmeyen** Android uygulaması (Flutter + SQLite).

## Özellikler

- **Arızalar:** ekipman adı/numarası, açıklama, konum/park alanı, kayıt tarihi, isteğe bağlı fotoğraf.
  Ekipman adı boş veya 3 karakterden kısaysa büyük kırmızı uyarı çıkar. Kayda basılı tutunca
  *Düzenle / Tamamla / Sil*. Açık arızalar tamamlanana kadar her günün arşivinde ve raporunda görünür.
- **Tamamlanan İşler** ve **Bekleyen İşler:** ekleme, düzenleme, silme (onaylı), tamamlama ve
  sürükleyerek / yukarı-aşağı taşıyarak sıralama. Sıralama veritabanında saklanır.
- **Kişisel Notlar:** başlık, açıklama, isteğe bağlı fotoğraf. Fotoğraf uygulamanın kendi klasörüne
  kopyalanır. Notlar günlük JPG raporuna **hiçbir zaman** eklenmez; tamamlanan notlar yalnızca
  tamamlandığı günün arşivinde görünür.
- **Arşiv:** geçmiş günler ve her günün açık arızaları, tamamlanan/bekleyen işleri, o gün tamamlanan notları.
  Geçmiş günler sonradan yapılan değişikliklerle bozulmaz.
- **Paylaş:** günlük raporu yüksek çözünürlüklü JPG olarak üretir ve Android paylaşım menüsünü açar
  (WhatsApp, e-posta vb.). Çok uzun raporlar birden fazla sayfaya bölünür.
- **Diğer:** işlem geçmişi, silinen kayıtları geri yükleme, kısa kullanım bilgisi.

## GitHub'a yükleme ve APK üretme

1. GitHub'da yeni bir depo (repository) oluşturun.
2. Bu ZIP'in içeriğini **olduğu gibi depoun ana dizinine** yükleyin (`.github` klasörü dahil;
   bazı bilgisayarlarda nokta ile başlayan klasörler gizli görünür, "gizli dosyaları göster" açın).
3. Varsayılan dalın adı `main` veya `master` olmalıdır. Yükleme (push) yapınca derleme kendiliğinden başlar.
   Elle başlatmak için: **Actions → Build Release APK → Run workflow**.
4. Derleme bitince çalıştırmanın sayfasında **Artifacts → AtolyeGunluk-release-apk** dosyasını indirin,
   içindeki `app-release.apk` dosyasını telefona gönderip kurun
   (bilinmeyen kaynaklardan kuruluma izin vermeniz gerekebilir).

APK, kişisel kullanım için debug anahtarıyla imzalanır. Play Store yayını için kendi anahtarınızı
`android/app/build.gradle.kts` içinde tanımlayın.

## Yerelde çalıştırma

```bash
flutter pub get
flutter test
flutter run
flutter build apk --release
```

Gerekli sürümler: Flutter 3.50.x (Dart 3.13+), JDK 17.

## Proje yapısı

```
lib/
  core/      tarih ve doğrulama yardımcıları
  models/    Record, RecordEvent, günlük arşiv modelleri
  data/      SQLite şeması, RecordsRepository, günlük arşiv (SnapshotStore), PhotoStore
  report/    JPG rapor verisi, sayfalama, çizim, kodlama, paylaşım
  screens/   ana ekran ve bölüm ekranları
  widgets/   ortak bileşenler
  theme/     renkler ve tema
test/        veri katmanı ve sayfalama testleri
android/     Android proje dosyaları ve ikonlar
.github/workflows/build-apk.yml   GitHub Actions
```

## Veritabanı

`records` (arıza, iş, not), `events` (işlem geçmişi), `daily_snapshots` (günlük arşiv), `meta`.
Silme yumuşaktır (`deleted_at`); kayıt silinse de geçmiş günlerin arşivi korunur.
Şemayı değiştirirken `AppDatabase.version` artırılmalı ve `_upgrade` içine veri silmeyen bir geçiş eklenmelidir.

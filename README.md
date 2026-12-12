# Ahto – Büyük Okyanus Macerası

3–4 yaş grubu için geliştirilen, yatay Android tablet hedefli Flutter + Flame okyanus macerası.

## Geliştirme ortamı

- Flutter: 3.50.3 stable
- Dart: 3.14.3
- Android SDK: 36.1.0
- Oyun motoru: Flame 1.38.2
- Kayıt: Shared Preferences 2.5.6
- Material arayüz: Flutter'ın resmi `material_ui` 1.13.0 paketi
- Android derleme: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20
- Yön: yalnızca yatay

SDK klasörünün adında eski `3.44.0` metni bulunsa da bu klasörde kurulu ve Flutter aracının raporladığı gerçek sürüm 3.50.3'tür:

```text
C:\flutter_windows_3.44.0-stable\flutter\flutter
```

`android/local.properties` ve terminaldeki `where.exe flutter` aynı SDK'yı gösterir. Projede farklı bir VS Code SDK ayarı yoktur.

## Çalıştırma

```powershell
flutter pub get
flutter analyze
flutter test --no-test-assets
flutter devices
flutter run -d emulator-5554
```

`--no-test-assets`, mevcut bilgisayarda Smart App Control tarafından engellenen Flutter shader derleyicisini widget testlerinde çağırmamak için Flutter 3.50'nin sunduğu resmi test seçeneğidir. Testlerde Ahto görseli için yalnızca hata yedeği kullanılır; uygulama paketinde özgün görsel kullanılır.

## Oyun içeriği

- Animasyonlu, katmanlı okyanus ana menüsü
- Animasyonlu su altı kasabası ana menüsü: Oyun Dünyası, Ahto Market, Ahto'nun Evi, Giyinme Odası
- 5 dünya × 10 oyunluk katalog (7'si oynanabilir, diğerleri "Yakında"), oyun altını ekonomisi ve kalıcı kilitler
- 67 eşyalı Ahto Market, envanter, 7 odalı ev ve kıyafetler
- Flame oyun döngülü, beş baloncuk gücü ve üç dalgalı Baloncuk Savaşı
- Hareket/temas hesabıyla balina diş fırçalama
- Yosun çekme, süngerle ovalama ve durulamalı kaplumbağa temizliği
- Kum eşeleme, taş taşıma, fener ve anahtar aşamalı hazine avı
- Saklanan yavru balıkları bulup renklerine göre eşleştirme
- Malzeme sürükleme, karıştırma ve servisli okyanus mutfağı
- Ahto'yu sürükleyerek halkalardan geçirilen cezasız yunus yarışı
- Sürüklenebilir ve konumları kalıcı kaydedilen ev dekorasyonları

## Varlıklar ve ses

Özgün Ahto karakter görseli `assets/characters/ahto.png` içindedir ve `pubspec.yaml` üzerinden uygulamaya eklenir. Ana menü, yarış ve ev ekranlarında kullanılır. Özgün resif sahnesi `assets/backgrounds/coral_reef.jpg` oyun dünyası ve koleksiyon ekranlarının bulanıklaştırılmış arka planıdır. Market eşyaları, kasaba binaları ve deniz canlıları kodla çizilir (`lib/widgets/shop_item_art.dart`, `town_art.dart`, `sea_art.dart`); üretilecek sprite'lar `ASSET_PLAN.md` içindedir. Üretilmesi gereken diğer görseller ve promptları `ASSETS.md` içindedir.

Türkçe seslendirme, müzik ve efekt dosyaları henüz mevcut değildir. İlgili klasörler hazırlanmıştır; uygulama bu dosyaları varmış gibi raporlamaz veya olmayan dosyaları oynatmaya çalışmaz.

## Bilinen ortam engeli

Bu Windows kurulumunda Smart App Control şu Flutter aracını çalıştırmayı engelliyor:

```text
C:\flutter_windows_3.44.0-stable\flutter\flutter\bin\cache\artifacts\engine\windows-x64\impellerc.exe
```

Bu nedenle normal `flutter test`, `flutter build apk --debug` ve Android emülatöründe `flutter run` shader paketleme aşamasında durur. Proje bu güvenlik politikasını değiştirmez ve atlatmaz. Kod analizi ile `flutter test --no-test-assets` başarıyla çalışır. APK üretmek için kurum/cihaz yöneticisinin imzalı Flutter aracı kullanımını onaylaması veya Flutter'ın desteklediği başka, güvenilir bir geliştirme makinesinde derleme yapılması gerekir.

## GitHub Actions ile Android APK oluşturma

Linux tabanlı derleme `.github/workflows/android-build.yml` içinde tanımlıdır. İş akışı Ubuntu 24.04, Flutter 3.50.3 stable, Java 21 ve Android SDK 36 kullanır. Sırasıyla biçim denetimi, `flutter analyze`, normal `flutter test` ve `flutter build apk --debug` çalıştırılır. Bütün adımlar başarılı olursa `app-debug.apk`, `ahto-ocean-debug-apk` adlı artifact olarak 14 gün saklanır.

İş akışını elle başlatmak için:

1. GitHub'da özel deponun **Actions** sekmesini aç.
2. Soldan **Android Debug APK** iş akışını seç.
3. **Run workflow** düğmesine basıp `main` dalını seç.
4. Çalışma tamamlanmadan APK'nın başarılı üretildiğini varsayma; bütün adımların yeşil olduğunu kontrol et.
5. Çalışma özetinin **Artifacts** bölümünden `ahto-ocean-debug-apk` dosyasını indir.
6. İndirilen ZIP arşivini aç; kurulabilir dosya `app-debug.apk` olacaktır.

### Android tablete yükleme

USB hata ayıklaması açık bir tablette Android SDK `adb` aracıyla:

```powershell
adb devices
adb install -r .\app-debug.apk
```

Tablet ekranda bağlantı izni sorarsa yalnızca kendi geliştirme bilgisayarın için onay ver. Alternatif olarak APK'yı tablete kopyalayıp dosya yöneticisinden açabilirsin; Android'in istediği “bu kaynaktan uygulama yükleme” iznini yalnızca kullandığın dosya yöneticisi için geçici olarak etkinleştir. Bu debug APK Google Play yayını için imzalanmış bir release paketi değildir.

## Google Play yayını

Yayın hazırlığı ve kalan adımlar `PLAY_STORE_CHECKLIST.md` içindedir. Paket adı `io.github.beyzakzndg.ahtoocean`, hedef API 36'dır. İmzalı AAB, yükleme anahtarı GitHub secret'larına eklendikten sonra **Android Release AAB** iş akışıyla elle üretilir. Mağaza metinleri `store/STORE_LISTING.md`, görseller `store/graphics/`, gizlilik politikası `PRIVACY_POLICY.md` içindedir.

## Özel GitHub deposu hazırlama

Bu çalışma alanı henüz bir Git deposu değildir. Depo oluşturma ve kaynak kodunu gönderme işlemleri kullanıcı onayı verilmeden yapılmaz. Onaydan sonra önerilen akış:

1. GitHub'da **New repository** ile yeni bir depo oluştur ve görünürlüğü **Private** seç.
2. README, `.gitignore` veya lisansı GitHub tarafında otomatik oluşturma; bu dosyalar projede zaten mevcut.
3. Yerel projede Git'i başlat, dosyaları gözden geçir ve yalnızca gerekli proje dosyalarını ekle.
4. Özellikle `android/local.properties`, `.env*`, `key.properties`, `*.jks`, `*.keystore`, servis hesabı ve kimlik bilgisi dosyalarının eklenmediğini `git status` ile doğrula.
5. Ana dalı `main` yap, özel deponun uzak adresini ekle ve ilk push'u gerçekleştir.
6. Özel depodaki Actions artifact'larını yalnızca depoya erişimi olan kullanıcılar indirebilir. GitHub hesabının özel depo Actions dakika/kullanım sınırlarını ayrıca kontrol et.

Debug APK için GitHub Secrets gerekmez. İleride release imzalama eklenirse keystore dosyası ve parolalar depoya yazılmamalı; GitHub'ın şifreli Actions secrets sistemi kullanılmalıdır.

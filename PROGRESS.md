# Geliştirme Durumu

Son güncelleme: 12 Aralık 2026

## Tamamlanan onarımlar

- Gerçek SDK sürümü Flutter 3.50.3 / Dart 3.14.3 stable olarak doğrulandı.
- Terminal, Android projesi ve VS Code proje ayarının aynı Flutter SDK yolunu kullandığı doğrulandı.
- Flutter 3.50'nin resmi `material_ui` paketine geçildi; eski `material.dart` uyarılarının tamamı giderildi.
- `HSVColor` tanımı düzeltildi.
- `onGameResize` override parametresi `size` olarak düzeltildi.
- Eksik `AhtoHomePage` ve `DolphinRacePage` dosyaları gerçek etkileşimli oyunlarla oluşturuldu.
- `OceanKitchenPage` malzeme sürükleme, karıştırma ve servis akışıyla tamamlandı.
- Üç sayfanın constructor'ları `MiniGameScreen` yönlendirmesiyle eşleştirildi.
- Eski `MyApp` testi gerçek `AhtoOceanApp` ve kalıcı ilerleme sistemiyle yeniden yazıldı.
- 800×600 yatay tablet testinde bulunan macera kartı taşması düzeltildi.
- Android yatay yön kilidi ve uygulama adı tanımlandı.
- Gradle 9.5.0, AGP 9.3.1 ve Kotlin 2.4.20 yapılandırıldı.
- Özgün `assets/characters/ahto.png` karakteri projeye ve ilgili ekranlara bağlandı.

## Doğrulama sonuçları

| Kontrol | Sonuç |
|---|---|
| `dart format lib test` | Başarılı, 24 dosya biçimlendirildi |
| `flutter pub get` | Başarılı |
| `flutter analyze` | Başarılı, 0 hata / 0 uyarı / 0 bilgi |
| `flutter test --no-test-assets` | Başarılı, 2/2 test geçti |
| `flutter devices` | Pixel Tablet `emulator-5554` bulundu |
| `flutter build apk --debug` | Smart App Control `impellerc.exe` engeli |
| `flutter run -d emulator-5554 --no-enable-impeller` | Aynı derleme-zamanı `impellerc.exe` engeli |

## Kalan ortam engeli

APK ve emülatör çalıştırması kod/Gradle hatası nedeniyle değil, Windows Application Control politikasının Flutter shader derleyicisini çalıştırmayı reddetmesi nedeniyle tamamlanamıyor. Defender, Smart App Control veya grup politikası değiştirilmedi. Güvenli seçenekler README'de listelendi.

## Oturum 2 – Claude Code devralma (12 Aralık 2026)

### Yapılanlar

- README, PROGRESS ve 23 kaynak dosyası incelendi; Codex çalışması korundu.
- `flutter devices`: Pixel Tablet `emulator-5554` (Android 16, API 36) bulundu.
- `flutter run -d emulator-5554 --no-pub` bir kez denendi. Gradle 17 saniyede `compileFlutterBuildDebug` adımına geldi ve `material_ui` paketinin `ink_sparkle.frag` shader'ı için `impellerc.exe` çağrısı Windows Uygulama Denetimi tarafından yine engellendi. Kod veya Gradle hatası görülmedi.
- Kök neden incelendi: Flutter 3.50.3 `flutter_tools/lib/src/asset.dart` içinde `ink_sparkle.frag` ve `stretch_effect.frag` shader'larını **her uygulamaya koşulsuz** ekliyor; ayrıca `material_ui` paketi kendi `pubspec.yaml` dosyasında shader tanımlıyor. Bu nedenle proje ayarıyla (`uses-material-design: false` vb.) `impellerc.exe` çağrısından kaçınmak mümkün değil. Yerel APK, emülatör ve web çalıştırması bu bilgisayarda güvenlik politikası değişmeden yapılamaz. Bu yüzden ekran görüntüsü alınamadı ve mini oyunlar emülatörde test **edilemedi**.
- `assets/characters/ahto.png` kenarındaki kırmızı/sarı/camgöbeği arka plan silme kalıntısı temizlendi; orijinal `art_source/ahto_original.png` olarak saklandı.
- `aseest/` klasöründeki özgün resif görseli `assets/backgrounds/coral_reef.jpg` olarak optimize edildi ve `OceanBackdrop(backgroundImage: ...)` ile macera haritası ve koleksiyon ekranına bağlandı. Görselin üzerinde ışık huzmeleri ve baloncuk animasyonu sürer; görsel yüklenemezse eski çizim zemini değil düz okyanus rengi gösterilir.
- `test/assets_test.dart` eklendi: kullanılan görsellerin diskte ve `pubspec.yaml` içinde olduğunu doğrular.
- `ASSETS.md` eklendi: eksik karakter, araç, nesne ve arka planların listesi ile özgün üretim promptları.
- GitHub Actions iş akışı incelendi: biçim denetimi yerelde temiz (`dart format --set-exit-if-changed` 0 değişiklik), `.gitignore` `local.properties`, anahtar ve keystore dosyalarını dışlıyor. `gh` CLI kurulu değil; Git 2.53 kurulu. Depo henüz oluşturulmadı, hiçbir şey gönderilmedi.

### Doğrulama (oturum 2)

| Kontrol | Sonuç |
|---|---|
| `dart format lib test` | 25 dosya, 0 değişiklik |
| `flutter analyze` | 0 sorun |
| `flutter test --no-test-assets` | 3/3 geçti |
| `flutter run -d emulator-5554` | `impellerc.exe` Uygulama Denetimi engeli (değişmedi) |
| Emülatörde görsel doğrulama | Yapılamadı – derleme engeli |

### GitHub

- Kullanıcı onayıyla depo: https://github.com/Beyzakzndg/ahto-ocean (görünürlük: **public**).
- `git init -b main`, ilk commit `3b6f066`, `main` dalı push edildi. `android/build/` `.gitignore`'a eklendi; gizli dosya (local.properties, anahtar, keystore) eklenmedi.
- Push, `Android Debug APK` iş akışını tetikledi: https://github.com/Beyzakzndg/ahto-ocean/actions/runs/49005204925

## Oturum 3 – Bulut APK ve emülatör testi (12 Aralık 2026)

### Derleme ve kurulum

- GitHub Actions çalışması #1 (commit `3b6f066`) **başarılı**: biçim, `flutter analyze`, `flutter test` ve `flutter build apk --debug` Linux'ta geçti.
- `ahto-ocean-debug-apk.zip` kullanıcı tarafından indirildi; SHA-256 GitHub özetiyle eşleşti (`48e64f11…5f24`).
- `adb -s emulator-5554 install -r app-debug.apk` → `Success`. Uygulama Pixel Tablet emülatöründe (2560×1600, Android 16) Impeller/OpenGLES ile açıldı.
- Ekran görüntüleri yerelde `screenshots/` içinde (25 MB, `.gitignore` ile depo dışı).

### Test sonuçları (hepsi emülatörde oynandı)

| Ekran | Akış | Sonuç |
|---|---|---|
| Ana menü | Açılış, Ahto animasyonu | Çalışıyor; temizlenmiş Ahto halesiz |
| Macera haritası | Kilitler, sıralı açılma, yatay kaydırma | Çalışıyor |
| 1 Baloncuk Mercanları | 3 dalga, atış, güç sırası | Tamamlandı |
| 2 Balina Körfezi | Macun → fırçalama → durulama | Tamamlandı |
| 3 Kaplumbağa Adası | Yosun çekme → sabun → ovma → durulama | Tamamlandı |
| 4 Batık Korsan Gemisi | Kazma → taş + kabuk → fener → anahtar | Tamamlandı |
| 5 Kayıp Balıklar | 3 saklanma yeri → renk eşleştirme | Tamamlandı |
| 6 Okyanus Mutfağı | 3 malzeme → karıştırma → servis | Tamamlandı |
| 7 Yunus Yarışı | 5 halka | Tamamlandı |
| 8 Ahto'nun Evi | 3 eşya yerleştirme | Tamamlandı |
| Kayıt | Uygulamayı kapatıp açma | 8/8 macera, 24 hazine korundu |
| Koleksiyon | 8 hazine | Açılıyor |

Çökme veya Flutter hata kaydı görülmedi.

### Bulunan görsel sorunlar

1. **Harita ve koleksiyon arka planı (oturum 2'de eklendi):** resif görseli çok kalabalık; yarı saydam kilitli kartlar okunmuyor, görseldeki mavi gözlü ahtapot Ahto ile karışıyor.
2. **Baloncuk Savaşı:** Ahto özgün görsel değil, turuncu tırtıklı bir daire.
3. **Yanlış ikonlar:** "Yunus oyuncak" araba (`Icons.toys_rounded`), "Kaptan şapkası" elbise askısı, "Sünger" süpürge, kabuk/taş/mercan sırasıyla dalga/dağ/çiçek ikonu; "Işıltılı inci" beyaz zeminde neredeyse görünmüyor.
4. **Basit çizimler:** orka (yüzgeç ve beyaz lekesiz koyu oval, dikdörtgen dişler), kaplumbağa (yüzsüz yuvarlaklar), yunuslar (açık mavi balık), mutfaktaki aç arkadaş (gülen yüz ikonu), anne balıkların yavrulardan küçük görünmesi.
5. **Mutfak:** kaseye konan malzemeler kasede görünmüyor.

### Bulunan oynanış sorunları

1. **Balina ve kaplumbağa:** fırçalama/ovma bittiğinde aynı parmak hareketi durulamayı da bitiriyor; köpük ve durulama aşaması çocuk fark etmeden geçiyor.
2. **Hazine Avı fener aşaması:** gizli nokta rastgele ve hiçbir ipucu yok; 3–4 yaş için zorlayıcı olabilir.
3. **Ödül anları görünmüyor:** sandığın açılması, yavruların annesine kavuşması, yemeği yiyen arkadaş gibi anlar bitiş kartının arkasında kalıyor ya da hiç çizilmiyor.
4. **Ahto'nun Evi:** 3. eşyadan sonra bitiş kartı hemen açılıp serbest dekorasyonu kesiyor.
5. **Ses yok:** Türkçe yönlendirme, müzik ve efekt dosyaları henüz yok; 3–4 yaş için yazılı ipuçları okunamaz.

### Sıradaki adımlar

1. Kod düzeltmeleri: harita arka planını sadeleştirme, yanlış ikonlar, balon savaşında `AhtoCharacter`, aşamaların ayrı parmak hareketi istemesi, fener ipucu, ödül animasyonları, evde serbest oyun.
2. Düzeltmeleri push edip yeni APK ile emülatörde yeniden test etmek.
3. `ASSETS.md` listesindeki görselleri üretip `CustomPainter` çizimlerinin yerine bağlamak; Türkçe seslendirme kaydı.

## Henüz eklenmeyen içerik

- Gerçek Türkçe seslendirme dosyaları
- Arka plan müziği ve ses efektleri
- Yayın imzalı release APK

## Oturum 4 – Google Play yayın hazırlığı (12 Aralık 2026)

Ayrıntılı durum: `PLAY_STORE_CHECKLIST.md`.

### Yapılanlar

- Paket adı `com.example.ahto_ocean` → `io.github.beyzakzndg.ahtoocean` (namespace, applicationId, `MainActivity` paketi).
- Hedef API doğrulandı: Google Play 31 Ağustos 2026'dan beri API 36 istiyor; `compileSdk`/`targetSdk = 36` sabitlendi.
- Release imzalama: `key.properties` (git dışı) veya `AHTO_UPLOAD_*` ortam değişkenleri; `AHTO_REQUIRE_RELEASE_SIGNING=true` iken imza eksikse derleme durur (yerelde Gradle ile doğrulandı).
- `tool/create_upload_keystore.ps1` ve `android/key.properties.example` eklendi; anahtar **oluşturulmadı**.
- `.github/workflows/android-release-aab.yml`: elle başlatılan imzalı AAB iş akışı; debug imzası ve yasak izin kontrolü yapar, Play'e yükleme yapmaz.
- İzinler: release manifest birleştirmesi Gradle ile doğrulandı; kullanıcıya görünen izin yok. `src/release/AndroidManifest.xml` ağ, reklam kimliği, konum, kamera, mikrofon, depolama izinlerini kaldırır. Yedekleme kapalı.
- Uyarlanabilir uygulama ikonu (tek renkli tema ikonu dahil), Play ikonu 512×512, öne çıkan görsel 1024×500 ve 8 tablet ekran görüntüsü `tool/generate_store_assets.py` ile üretildi.
- `store/STORE_LISTING.md` (TR/EN), `PRIVACY_POLICY.md` (TR/EN) ve `PLAY_STORE_CHECKLIST.md` yazıldı.
- `test/release_config_test.dart`: paket adı, hedef API, imza ve izin korumaları için 3 test.

### Doğrulama

| Kontrol | Sonuç |
|---|---|
| `dart format` | 0 değişiklik |
| `flutter analyze` | 0 sorun |
| `flutter test --no-test-assets` | 6/6 geçti |
| `gradlew :app:processReleaseMainManifest` | Paket adı, targetSdk 36, izinsiz manifest |
| `gradlew :app:processReleaseResources` | Başarılı (yeni ikonlar derleniyor) |

### Tamamlanmayanlar

- Yeni paket adıyla APK/AAB derlemesi ve emülatör testi (push ve Actions çalıştırması gerekiyor).
- Yükleme anahtarı, GitHub secret'ları, imzalı AAB.
- Telefon ekran görüntüleri; gizlilik politikası yer tutucuları ve URL'si; Play Console adımları.

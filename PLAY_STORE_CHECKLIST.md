# Google Play Yayın Kontrol Listesi

Son güncelleme: 12 Aralık 2026

Durum işaretleri: ✅ projede tamamlandı ve doğrulandı · 🟡 projede hazır, kullanıcı işlemi bekliyor · ❌ tamamlanmadı

Bu listedeki hiçbir adım uygulamayı yayımlamaz veya ücret ödemez. Geliştirici hesabı kaydı ücretlidir ve Play Console'daki bütün gönderimler hesap sahibi tarafından yapılmalıdır.

## 1. Kimlik ve hedef API

| Durum | Madde | Ayrıntı |
|---|---|---|
| ✅ | Kalıcı paket adı | `io.github.beyzakzndg.ahtoocean`. `com.example` Google Play'de kabul edilmez. GitHub kullanıcı adına bağlı, size ait bir ad alanıdır. **İlk yüklemeden sonra hiçbir zaman değiştirilemez**; kendi alan adınız varsa (`com.alanadiniz.ahtoocean`) ilk yüklemeden önce değiştirin. |
| ✅ | Hedef API | `targetSdk = 36`, `compileSdk = 36`. Google Play, 31 Ağustos 2026'dan beri yeni uygulama ve güncellemeler için Android 16 (API 36) istiyor. Gradle release manifest birleştirmesiyle doğrulandı. |
| ✅ | En düşük API | `minSdk = 24` (Flutter 3.50.3 varsayılanı). |
| 🟡 | Sürüm numarası | `pubspec.yaml` → `version: 1.0.0+1`. Her Play yüklemesinde `+` sonrasındaki `versionCode` artırılmalı. |

## 2. İzinler ve gizlilik

| Durum | Madde | Ayrıntı |
|---|---|---|
| ✅ | Gereksiz izin yok | Release manifestinde yalnızca AndroidX'in uygulamaya özel, imza düzeyindeki `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` izni var; kullanıcıya gösterilmez. `INTERNET` yalnızca debug/profile derlemelerinde Flutter araçları için bulunur. |
| ✅ | İzin koruması | `android/app/src/release/AndroidManifest.xml`, bir eklenti eklese bile ağ, reklam kimliği (`AD_ID`), konum, kamera, mikrofon ve depolama izinlerini release paketinden çıkarır. |
| ✅ | Yedekleme kapalı | `allowBackup=false` ve `data_extraction_rules.xml`; ilerleme cihazdan çıkmaz. |
| ✅ | Veri toplama yok | `lib/` içinde ağ, analiz, reklam, takip veya dış bağlantı kodu yok. Kalıcı veri yalnızca `SharedPreferences`: tek JSON kayıt (`ahto_save_v2`: oyun altını, kilitler, tamamlamalar, envanter, ev yerleşimi, kıyafetler) ve ses tercihleri. Reklam/ödeme altyapısı yalnızca soyut arayüz; SDK yok, `MonetizationPolicy.enabled = false`. |
| ✅ | Reklam / satın alma SDK'sı yok | Doğrudan bağımlılıklar: `flame`, `flame_audio`, `material_ui`, `shared_preferences`. `flame_audio` şu an kodda kullanılmıyor; dolaylı `http` paketi internet izni olmadığı için bağlanamaz. |
| ✅ | Gizlilik politikası metni | `PRIVACY_POLICY.md` (TR + EN), gerçek davranışa göre. |
| 🟡 | Politika yer tutucuları | `[GELİŞTİRİCİ ADI]`, `[İLETİŞİM E-POSTASI]`, `[YAYIN TARİHİ]` doldurulmalı. |
| 🟡 | Politika URL'si | Play, herkese açık ve PDF olmayan bir URL ister. Seçenekler: GitHub Pages ya da depodaki dosyanın adresi. Depo şu an herkese açık; özel yapılırsa politika için ayrı herkese açık bir sayfa gerekir. |

## 3. İmzalama ve derleme

| Durum | Madde | Ayrıntı |
|---|---|---|
| ✅ | Release imzalama altyapısı | `android/app/build.gradle.kts`, imza bilgilerini `android/key.properties` (git dışı) veya `AHTO_UPLOAD_*` ortam değişkenlerinden okur. Release iş akışında imza eksikse derleme hata verir (yerelde doğrulandı). |
| ✅ | Anahtar oluşturma betiği | `tool/create_upload_keystore.ps1`: anahtarı proje dışına (`%USERPROFILE%\.ahto-ocean-keys\`) yazar, şifreleri keytool'a etkileşimli girdirir, hiçbir şifreyi kaydetmez. |
| ✅ | Sırların depoda olmaması | `.gitignore`: `key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `*.key`. Depoda yalnızca `android/key.properties.example` (boş şifreli şablon) var. |
| ✅ | Release AAB iş akışı | `.github/workflows/android-release-aab.yml`: yalnızca elle başlatılır; analiz + test → secret'tan anahtar → `flutter build appbundle --release` → debug imzası ve yasak izin kontrolü → `ahto-ocean-release-aab` artifact (7 gün). Play'e otomatik yükleme **yapmaz**. |
| ❌ | Yükleme anahtarı | Oluşturulmadı (kimlik/anahtar oluşturma kullanıcı kararı). Çalıştırın: `powershell -ExecutionPolicy Bypass -File tool\create_upload_keystore.ps1` |
| ❌ | GitHub secret'ları | Eklenmedi: `ANDROID_UPLOAD_KEYSTORE_BASE64`, `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS`, `ANDROID_UPLOAD_KEY_PASSWORD` (Settings → Secrets and variables → Actions). |
| ❌ | İmzalı AAB | Anahtar ve secret'lar eklenmeden üretilemez. Bu Windows makinesinde yerel derleme Smart App Control'ün `impellerc.exe` engeli nedeniyle yapılamıyor; derleme GitHub Actions'ta yapılır. |
| 🟡 | Play App Signing | İlk yüklemede Google Play App Signing kabul edilmeli; yüklediğiniz anahtar "upload key" olur. |
| ⚠️ | Depo görünürlüğü | Depo **herkese açık**. Herkese açık depolarda Actions artifact'larını GitHub'a giriş yapmış herkes indirebilir; release AAB yayından önce erişilebilir olur. Release iş akışını çalıştırmadan önce depoyu **özel** yapmanız önerilir. Secret'lar loglarda gizlenir ve fork PR'larına verilmez. |

## 4. Mağaza varlıkları

| Durum | Madde | Dosya |
|---|---|---|
| ✅ | Uygulama ikonu (Android) | `android/app/src/main/res/mipmap-*`: uyarlanabilir ikon (arka plan + ön plan + tek renkli tema ikonu) ve eski tip ikonlar; özgün Ahto görselinden. |
| ✅ | Play ikonu 512×512 | `store/graphics/play_icon_512.png` (32-bit PNG). |
| ✅ | Öne çıkan görsel 1024×500 | `store/graphics/feature_graphic_1024x500.png` (24-bit PNG). |
| ✅ | Tablet ekran görüntüleri | `store/graphics/screenshots/tablet/` – 8 adet, 2560×1600, gerçek emülatör oyun ekranları (Pixel Tablet). |
| ❌ | Telefon ekran görüntüleri | Hazırlanmadı: telefon emülatöründe çekilmeli. Tablet görüntülerini küçültmek telefon arayüzünü doğru yansıtmaz. |
| ✅ | Mağaza metinleri | `store/STORE_LISTING.md` – TR ve EN ad, kısa ve tam açıklama, karakter sınırları kontrol edildi. |
| 🟡 | İletişim e-postası | Play Console'a girilmeli (zorunlu). |
| ℹ️ | Görseller yeniden üretme | `python -I tool/generate_store_assets.py` |

Not: Ekran görüntüleri `3b6f066` commit'indeki debug APK'dan alındı; arayüz release ile aynıdır.

## 5. Aileler (Families) politikası

| Durum | Madde | Ayrıntı |
|---|---|---|
| 🟡 | Hedef kitle | Play Console → Uygulama içeriği → Hedef kitle: **5 yaş ve altı**. Bu seçim uygulamayı Aileler programına sokar. |
| ✅ | Reklam yok | "Uygulamanızda reklam var mı?" → **Hayır**. |
| ✅ | Konum, kişi, cihaz kimliği yok | Hiçbiri istenmez veya okunmaz. |
| ✅ | Uygunsuz içerik yok | Şiddet, korku, kaybetme, süre baskısı veya can kaybı yok. |
| ✅ | Dış bağlantı, sohbet, satın alma yok | Ebeveyn kapısı gerektiren bir özellik yok. |
| ✅ | Bağımlılık yaratan mekanik yok | Günlük ödül, bildirim, ganimet kutusu veya sayaç yok. |
| 🟡 | Veri güvenliği formu | "Uygulamanız kullanıcı verisi topluyor veya paylaşıyor mu?" → **Hayır**. Cihazda kalan ve geliştiriciye ulaşmayan veriler "toplama" sayılmaz. |
| 🟡 | İçerik derecelendirme (IARC) | Anketi doldurun: şiddet, korku, kumar, kullanıcı etkileşimi, satın alma, konum paylaşımı → hepsi Hayır. Beklenen: PEGI 3 / ESRB Everyone. |
| 🟡 | Uygulama erişimi | "Bütün işlevler özel erişim gerektirmez." |
| 🟡 | Haber uygulaması / sağlık / hükümet / finans | Hayır. |
| ℹ️ | Öğretmen onaylı | İsteğe bağlı inceleme; yayın şartı değil. |

## 6. Test ve kalite

| Durum | Madde | Ayrıntı |
|---|---|---|
| ✅ | `flutter analyze` | 0 sorun. |
| ✅ | `flutter test` | Geçiyor (yerelde `--no-test-assets`, CI'da tam). |
| ✅ | Emülatör testi (debug APK, `3b6f066`) | Ana menü, harita, 8 mini oyunun hepsi baştan sona oynandı; kayıt yeniden açılışta korundu; çökme yok. |
| ❌ | Yeni paket adı ve ikonla emülatör testi | Bu değişiklikler push edilip yeni APK derlenince tekrar yapılmalı. |
| ❌ | Release AAB ile cihaz testi | AAB üretilince Play Console iç test kanalından ya da bundletool ile kurulup denenmeli. |
| ⚠️ | Bilinen görsel/oynanış sorunları | `PROGRESS.md` → Oturum 3: yanlış ikonlar (yunus oyuncak araba, kaptan şapkası askı), harita arka planının okunurluğu, basit çizimler, tek hareketle geçilen durulama aşamaları, ses dosyası yok. İnceleme reddi riski taşımaz ama mağaza kalitesini düşürür; yayından önce düzeltilmesi önerilir. |

## 7. Play Console adımları (hesap sahibi yapar)

1. ❌ Google Play geliştirici hesabı (tek seferlik kayıt ücreti; **ücretli işlem – onayınız olmadan yapılmadı**) ve kimlik doğrulaması.
2. ❌ Uygulama oluşturma: varsayılan dil Türkçe, ad "Ahto: Okyanus Macerası", tür Oyun, Ücretsiz.
3. ❌ Uygulama içeriği bölümleri: gizlilik politikası URL'si, reklamlar, uygulama erişimi, içerik derecelendirme, hedef kitle, veri güvenliği.
4. ❌ Mağaza girişi: metinler ve görseller (`store/`).
5. ❌ İmzalı AAB'yi **kapalı test** kanalına yükleme.
6. ❌ **Kişisel hesaplar** (13 Kasım 2023'ten sonra açılmış): üretime geçmeden önce en az **12 test kullanıcısının 14 gün kesintisiz** kapalı teste katılması ve ardından üretim erişimi başvurusu gerekir.
7. ❌ Üretim yayını – **yalnızca sizin onayınızla**.

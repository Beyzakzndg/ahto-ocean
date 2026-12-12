# ASSET_PLAN – Ahto Ocean V3 görsel ve ses planı

Bu dosya **henüz üretilmemiş** dosyaların listesidir. Burada listelenen hiçbir sprite, müzik ya da ses dosyası projede yoktur. Bugünkü sürümde bunların yerine kodla çizilen (CustomPainter) özgün çizimler kullanılıyor.

## Bugün projede olanlar

| Ne | Kaynak | Durum |
|---|---|---|
| Ahto karakteri | `assets/characters/ahto.png` (özgün, halesi temizlendi) | ✅ Gerçek görsel |
| Mercan resifi arka planı | `assets/backgrounds/coral_reef.jpg` (özgün) | ✅ Gerçek görsel |
| Kasaba binaları (Oyun Dünyası, Market, Ev, Giyinme Odası) ve hareketli kasaba | `lib/widgets/town_art.dart` | ✅ Kodla çizim, animasyonlu |
| 67 market eşyası | `lib/widgets/shop_item_art.dart` | ✅ Kodla çizim; TV, akvaryum, vantilatör, fıskiye, robot gibi eşyalar hareketli |
| Deniz canlıları (balık, yengeç, balon balığı, denizanası, deniz yıldızı, yunus) ve oyun nesneleri | `lib/widgets/sea_art.dart` | ✅ Kodla çizim |
| 7 oda arka planı | `lib/screens/house_screen.dart` → `RoomPainter` | ✅ Kodla çizim |
| Kıyafetlerin Ahto üzerinde konumu | `ahto_character.dart` → `_OutfitPainter` (ahto.png üzerinde ölçülmüş kafa/göz/boyun noktaları) | ✅ |
| Müzik, ses efektleri, Türkçe seslendirme | — | ❌ Hiç ses dosyası yok (Aşama 3) |

Kodla çizimler tutarlı ve özgündür, ancak hedeflenen "3D çizgi film" kalitesine ulaşmak için aşağıdaki sprite'lar üretilmelidir.

## Ortak stil kuralları

- Ahto ile aynı stil: yumuşak 3D çizgi film, parlak doygun renkler, yuvarlak hatlar, sıcak üst-sol ışık, hafif parlama.
- Şeffaf arka planlı PNG, kenarlarda renk saçağı ve hale yok.
- Eşyalar 512×512, binalar 1024×1024, oda arka planları 2560×1600 (yatay).
- Metin, logo, filigran, marka, gerçek ürün tasarımı yok.
- Lisans: yalnızca özgün üretim ya da ticari kullanımı yazılı olarak doğrulanmış kaynak.

Ortak prompt eki: `cute 3D cartoon style matching a friendly orange baby octopus character, soft rounded shapes, glossy highlights, bright saturated colors, soft top-left lighting, isolated on transparent background, no text, no logo, children's game asset`

## 1. Kasaba (ana menü)

| Dosya | İçerik |
|---|---|
| `assets/town/building_game_world.png` | Pembe mercan şato, ortasında dönen renkli geçit |
| `assets/town/building_market.png` | Kırmızı-beyaz çizgili tenteli su altı dükkânı, vitrinde oyuncaklar, üstünde altın tabela |
| `assets/town/building_home.png` | Büyük deniz kabuğu ev, yuvarlak ışıklı pencereler, kalp tabela, baloncuk tüten baca |
| `assets/town/building_dressing.png` | Lila butik, pembe perdeler, askı tabelası |
| `assets/town/background_town.png` | Uzak kayalıklar, ışık huzmeleri, kum zemin (2560×1600, karakter ve bina yok) |

## 2. Ahto Market eşyaları (67)

Kimlikler `lib/models/shop_catalog.dart` ile birebir aynı olmalı: `assets/items/<id>.png`.

- **Mobilyalar:** coral_chair, shell_sofa, shell_bed, dining_table, kitchen_stove, fridge, bathtub, bookshelf, wardrobe, round_rug, beanbag
- **Elektronik:** tv, radio, computer, game_console, speaker, robot, desk_lamp, fan, camera, record_player
- **Oyuncaklar:** toy_dolphin, beach_ball, plush_crab, toy_blocks, kite, toy_submarine, seahorse_rocker, toy_drum, spinning_top, rubber_duck, toy_train
- **Dekorasyon:** shell_lamp, pearl_clock, sea_plant, fish_painting, aquarium, flower_vase, wall_mirror, star_garland, trophy, globe, treasure_chest
- **Kıyafetler:** captain_hat, crown, party_hat, pirate_hat, flower_crown, beanie, headphones, sunglasses, round_glasses, heart_glasses, bow_tie, scarf, pearl_necklace
- **Bahçe:** palm_tree, flower_bed, garden_bench, fountain, swing, mailbox, watering_can, mushroom, picket_fence, sandcastle, garden_lamp

Kıyafetler için ek kural: önden görünüm, Ahto'nun kafasına (`ahto.png` üzerinde kafa genişliğinin ~%85'i) oturacak oranda.

Hareketli eşyalar için ek kare dizileri (4–8 kare): tv_screen_loop (çevrimdışı özgün çizgi film), aquarium_fish, fan_blades, fountain_water.

## 3. Oda arka planları (7)

`assets/rooms/salon.png`, `bedroom.png`, `kitchen.png`, `bathroom.png`, `playroom.png`, `garden.png`, `dressing.png`: boş oda, alt %38 zemin, eşya ve karakter yok.

## 4. Ahto animasyonları

Bugün tek bir durağan görsel kod ile hareket ettiriliyor (süzülme, yüzme, zıplama, dönerek kutlama). Gerçek animasyon için sprite sayfaları (her biri 8–12 kare, 512×512):

`ahto_idle`, `ahto_swim`, `ahto_happy`, `ahto_celebrate`, `ahto_sleep` (gözler kapalı), `ahto_eat`, `ahto_bath` (köpüklü), `ahto_play`, `ahto_wave`.

## 5. Oyun dünyası kartları

50 oyun için kart görseli: `assets/games/<oyun_kimliği>.png` (`lib/models/game_catalog.dart`). Bugün oynanabilir 7 oyun için koddan çizilmiş simgeler, "Yakında" oyunlar için dünyanın gri amblemi kullanılıyor.

## 6. Ses (Aşama 3, hiçbiri yok)

| Klasör | Dosyalar |
|---|---|
| `assets/audio/music/` | menu.ogg, home.ogg, market.ogg, treasure.ogg, care.ogg, race.ogg (döngülü, sakin, 60–90 sn) |
| `assets/audio/sfx/` | bubble_pop, coin, purchase, unlock, water_splash, brushing, foam, celebration, tap, swoosh |
| `assets/audio/voices/` | Türkçe yönlendirmeler (metin tablosu Aşama 3'te `VOICE_SCRIPT.md` ile hazırlanacak) |

Lisans şartı: özgün kayıt ya da ticari kullanım lisansı belgelenmiş dosya; lisans metni `assets/audio/LICENSES.md` içinde tutulmalı.

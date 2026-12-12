# Görsel Varlık Planı

Bu oturumda görsel üretim aracı bulunmadığı için yeni görsel **üretilmedi**. Aşağıdaki liste, şu an kodla çizilen şekillerin (`CustomPainter`) ve Material ikonlarının yerini alacak özgün görselleri tanımlar.

## Mevcut özgün görseller

| Dosya | Durum | Kullanım |
|---|---|---|
| `assets/characters/ahto.png` | Arka plan silme kalıntısı olan kırmızı/sarı/camgöbeği hale temizlendi, kenar yumuşatıldı, boş kenarlar kırpıldı (1233×1155) | Ana menü, yarış, ev |
| `art_source/ahto_original.png` | Temizlenmeden önceki orijinal yedek; uygulamaya paketlenmez | Kaynak |
| `assets/backgrounds/coral_reef.jpg` | `aseest/Neşeli Ahtapotun Renkli Mercan Resifi-1.png` dosyasından JPEG'e dönüştürüldü (3,1 MB → 384 KB) | Macera haritası ve koleksiyon arka planı; üstünde hareketli ışık huzmeleri ve baloncuklar çizilir |

Not: Resif görselindeki ahtapotun gözleri mavi, Ahto'nunkiler kahverengi. Ahto'nun karakter tutarlılığı için ana menüde bu görsel kullanılmadı; resif sahnesinin Ahto'suz bir sürümü üretilirse ana menüye de bağlanabilir.

## Ortak stil promptu

Her promptun başına eklenecek:

> Original character design for a preschool mobile game, soft 3D cartoon render, rounded chunky shapes, glossy subsurface-scattered skin, big friendly eyes with two white highlights, warm saturated colors, gentle studio lighting from top-left, no text, no logo, no watermark. Matches an orange baby octopus mascot with brown eyes, freckles and a teal band on one tentacle.

Karakter ve nesneler için ayrıca: `isolated single object, fully transparent background PNG, no shadow on the ground, clean anti-aliased edges, no colored fringe`. Araç şeffaf PNG veremiyorsa düz `#00FF00` arka plan istenmeli; kenar temizliği sonradan yapılır.

## Öncelik 1 – Mini oyun karakterleri (512–1024 px, şeffaf PNG)

| Dosya | Mini oyun | Prompt |
|---|---|---|
| `assets/characters/orca_mouth_open.png` | Balina diş fırçalama | A friendly chubby baby orca, side view facing left, mouth wide open showing 8 big rounded white teeth, pink tongue, happy eyes. |
| `assets/characters/orca_happy.png` | Balina (bitiş) | Same baby orca, mouth closed in a big smile, eyes squeezed happily, small sparkles near teeth. |
| `assets/characters/turtle_dirty.png` | Kaplumbağa temizliği | A cute young sea turtle, three-quarter view, shell covered with green seaweed strands and brown mud spots, slightly sad but cute face. |
| `assets/characters/turtle_clean.png` | Kaplumbağa (bitiş) | Same sea turtle, perfectly clean glossy green shell with honeycomb pattern, beaming smile. |
| `assets/characters/fish_baby_{red,yellow,blue,purple}.png` | Kayıp balıklar | A tiny round baby fish, side view facing right, big eyes, {color} body with lighter belly and soft fins. (Her renk için ayrı) |
| `assets/characters/fish_mom_{red,yellow,blue,purple}.png` | Kayıp balıklar | A larger mother fish of the same {color} family, side view facing left, warm welcoming smile. |
| `assets/characters/dolphin_racer.png` | Yunus yarışı | A playful baby dolphin, side view facing right, mid-jump pose, light blue with white belly. |
| `assets/characters/crab_chef.png` | Okyanus mutfağı | A small red crab wearing a tiny white chef hat, holding a wooden spoon, standing front view. |

## Öncelik 2 – Araçlar ve nesneler (256–512 px, şeffaf PNG)

| Dosya | Prompt |
|---|---|
| `assets/items/toothbrush.png` | A big chunky kid toothbrush, coral pink handle, white and teal bristles, diagonal 45°. |
| `assets/items/toothpaste_blob.png` | A swirl of mint toothpaste with small sparkles. |
| `assets/items/sponge.png` | A soft yellow kitchen sponge with rounded corners and a few soap bubbles. |
| `assets/items/water_shower.png` | A small seashell-shaped shower head spraying a fan of clear water drops. |
| `assets/items/foam_bubble.png` | A single cluster of white soap foam bubbles, iridescent highlights. |
| `assets/items/seaweed_strand.png` | A single wet green seaweed strand, slightly curled. |
| `assets/items/sand_mound.png` | A small round mound of golden sand with a few pebbles. |
| `assets/items/rock_round.png` | A smooth grey-blue sea rock, rounded. |
| `assets/items/lantern.png` | A cute brass underwater lantern with a warm glow. |
| `assets/items/golden_key.png` | A chunky golden key with a seashell-shaped bow. |
| `assets/items/chest_closed.png` / `chest_open.png` | A wooden pirate treasure chest with gold bands, closed / open with coins, pearls and gems glowing. |
| `assets/items/map_piece.png` | A torn piece of an old treasure map with a red X, rolled edges. |
| `assets/items/pot.png`, `bowl.png`, `plate.png` | Rounded cartoon kitchen pot / mixing bowl / plate made of seashell material. |
| `assets/items/food_{seaweed,berry,cheese,shell_pasta}.png` | Cute single food ingredient, glossy, appetizing. |
| `assets/items/ring_hoop.png` | A floating ring made of rainbow coral for a race course. |
| `assets/items/home_{shell_lamp,coral_chair,toy_dolphin,pearl_clock,plant}.png` | Ahto's cozy underwater home decoration: a {item} made of shells and coral. |
| `assets/items/treasure_{coins,coral_jewel,pearl,seashell,captain_hat,toy_dolphin,lamp,armchair}.png` | Koleksiyon ekranındaki 8 hazine, aynı stil. |

## Öncelik 3 – Baloncuk savaşı (256 px, şeffaf PNG)

| Dosya | Prompt |
|---|---|
| `assets/bubbles/bubble_{red,yellow,green,blue,purple}.png` | A glossy translucent soap bubble tinted {color}, strong top-left highlight, slightly visible rim. |
| `assets/bubbles/bubble_bomb.png` | A dark navy bubble with a cute fuse spark on top, friendly not scary. |
| `assets/bubbles/bubble_rainbow.png` | A bubble with a swirling rainbow surface and tiny stars inside. |
| `assets/bubbles/pop_sparkle_sheet.png` | 4-frame horizontal sprite sheet of a bubble popping into sparkles and droplets. |

## Öncelik 4 – Sahne arka planları (1920×1080, JPEG, karaktersiz)

Arka planlarda karakter olmamalı; karakterler ayrı katman olarak eklenir.

| Dosya | Prompt |
|---|---|
| `assets/backgrounds/menu_reef_empty.jpg` | Wide underwater coral reef, sunbeams, soft sand floor in lower fifth, empty center for a character, colorful corals on left and right edges. |
| `assets/backgrounds/whale_bay.jpg` | Calm turquoise bay seen from underwater, smooth sand, gentle kelp. |
| `assets/backgrounds/turtle_island.jpg` | Shallow lagoon underwater near a small island, light green water, sea grass. |
| `assets/backgrounds/shipwreck.jpg` | Friendly sunken wooden pirate ship on sandy floor, not scary, bright blue water. |
| `assets/backgrounds/fish_valley.jpg` | Valley of sea anemones and coral with small hiding caves. |
| `assets/backgrounds/kitchen.jpg` | Cozy underwater kitchen inside a giant shell, coral shelves, warm light. |
| `assets/backgrounds/race_track.jpg` | Wide open blue water with a coral arch path and light rays, horizontal depth. |
| `assets/backgrounds/ahto_home.jpg` | Interior of Ahto's round shell house, empty walls and floor for decorations, warm light from round windows. |

## Kodla bağlama notları

- Her yeni dosya `pubspec.yaml` içindeki `assets:` listesine ve `test/assets_test.dart` listesine eklenmeli.
- `Image.asset` kullanılırken `errorBuilder` ile mevcut çizim yedek olarak korunmalı; testler `--no-test-assets` ile çalıştığında da kırılmaz.
- Ana menüde Ahto'nun nefes alma/dalgalanma animasyonu `AhtoCharacter` içinde; parça parça animasyon (dokunaç sallama, göz kırpma) için Ahto'nun gövde, göz kapağı ve dokunaçları ayrı katman PNG olarak üretilmeli.

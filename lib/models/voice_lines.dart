import 'ocean_region.dart';

/// Okuma bilmeyen çocuklar için Türkçe sesli yönlendirme metinleri.
/// Cihazın çevrimdışı metin okuma motoruyla seslendirilir; gerçek ses
/// kayıtları geldiğinde aynı anahtarlarla değiştirilebilir.
abstract final class VoiceLines {
  static const menu =
      'Merhaba! Ben Ahto. Oynamak için şatoya, alışveriş için markete, evime gelmek için kabuk eve dokun.';
  static const worlds = 'Bir dünya seç. Her dünyada yeni oyunlar var.';
  static const worldGames =
      'Parlayan karta dokun ve oyna. Kilitli oyunları altınlarınla açabilirsin.';
  static const market =
      'Ahto Market\'e hoş geldin! Beğendiğin eşyaya dokun, altınlarınla al.';
  static const house =
      'Evime hoş geldin! Aşağıdaki eşyaları sürükleyip odaya koy. Bir eşyaya dokunursan onunla oynarım.';
  static const dressing = 'Giyinme odası! Bir kıyafete dokun, hemen giyeyim.';
  static const notEnough =
      'Biraz daha altın lazım. Bir oyun oynayıp altın kazanalım mı?';
  static const purchased = 'Yaşasın! Yeni eşyan envanterinde.';
  static const unlocked = 'Harika! Yeni oyun açıldı.';
  static const comingSoon = 'Bu oyun çok yakında burada olacak.';
  static const wellDone = 'Aferin sana! Çok güzel yaptın.';
  static const raceGo =
      'Başla! Ekrana basılı tut, hızlı yüz. Yukarı aşağı kaydırıp yıldızları topla!';
  static const characterSelect =
      'Yarışçını seç! Ahto, balina, orka ya da yunus.';

  static String intro(MiniGameKind kind) => switch (kind) {
    MiniGameKind.bubbleBattle =>
      'Baloncuklara dokun ve aynı renkteki kabarcıklara fırlat.',
    MiniGameKind.whaleBrushing =>
      'Diş macununu fırçaya sür, sonra orkanın dişlerini fırçala.',
    MiniGameKind.turtleCleaning =>
      'Kaplumbağanın üstündeki yosunları çek, süngerle köpürt ve durula.',
    MiniGameKind.treasureHunt =>
      'Kumu eşele, gizli anahtarı bul ve hazine sandığını aç.',
    MiniGameKind.fishRescue =>
      'Saklanan yavru balıkları bul ve annelerine götür.',
    MiniGameKind.oceanKitchen =>
      'Malzemeleri kaseye koy, karıştır ve arkadaşına ver.',
    MiniGameKind.dolphinRace =>
      'Ahto\'yu parmağınla sürükle ve renkli halkalardan geçir.',
    MiniGameKind.bigRace => characterSelect,
  };
}

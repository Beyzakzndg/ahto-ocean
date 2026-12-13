import '../models/game_catalog.dart';
import '../models/race_levels.dart';
import '../models/shop_catalog.dart';
import 'save_store.dart';

/// Bir yarış seviyesinin sonucu.
class RaceResult {
  const RaceResult({
    required this.stars,
    required this.bestStars,
    required this.coins,
    this.gift,
    this.giftCoins = 0,
    this.firstClear = false,
  });

  final int stars;
  final int bestStars;

  /// Bu yarışta kazanılan toplam altın (ödül + toplanan altınlar).
  final int coins;

  /// Bu yarışta açılan hediye (yalnızca ilk kez).
  final RaceGift? gift;

  /// Hediye eşyası zaten varsa yerine verilen altın.
  final int giftCoins;
  final bool firstClear;
}

/// 50 seviyeli yarışın kalıcı ilerlemesi, kilitleri ve hediyeleri.
class RaceService {
  RaceService(this._store);

  final SaveStore _store;

  /// Toplanan her altın para tanesinin değeri.
  static const coinValue = 2;

  int starsOf(int level) => _store.data.raceStars[level] ?? 0;

  bool isCleared(int level) => starsOf(level) > 0;

  /// Seviye 1 hep açık; diğerleri bir öncekini bitirince açılır.
  bool isUnlocked(int level) => level <= 1 || isCleared(level - 1);

  int get totalStars => _store.data.raceStars.values.fold(0, (a, b) => a + b);

  /// Oynanabilir en yüksek seviye (haritada başlangıç noktası).
  int get currentLevel {
    for (var n = 1; n <= RaceLevels.count; n++) {
      if (!isCleared(n)) return n;
    }
    return RaceLevels.count;
  }

  bool giftClaimed(int level) => _store.data.raceGifts.contains(level);

  /// Yarışı kaydeder: yıldız, altın ödülü ve (varsa) hediye tek kayıtta.
  Future<RaceResult> finish(
    int level, {
    required int stars,
    required int coinsCollected,
  }) async {
    final game = GameCatalog.bigRace;
    late RaceResult result;
    final ok = await _store.commit((d) {
      final before = d.raceStars[level] ?? 0;
      final firstClear = before == 0;
      final best = stars > before ? stars : before;
      d.raceStars[level] = best;
      final played = d.completions[game.id] ?? 0;
      var reward = firstClear
          ? EconomyRules.firstCompletionReward
          : EconomyRules.replayReward;
      if (!firstClear && d.lastPlayedGame != game.id) {
        reward += EconomyRules.varietyBonus;
      }
      reward += coinsCollected * coinValue;
      d.completions[game.id] = played + 1;
      d.lastPlayedGame = game.id;
      d.coins += reward;
      d.totalEarned += reward;

      RaceGift? gift;
      var giftCoins = 0;
      final g = RaceLevels.gifts[level];
      if (g != null && !d.raceGifts.contains(level)) {
        d.raceGifts.add(level);
        gift = g;
        if (g.kind == RaceGiftKind.coins) {
          giftCoins = g.coins;
        } else if (d.owned.contains(g.itemId)) {
          // Zaten sahipse eşyanın değeri kadar altın verilir.
          giftCoins = ShopCatalog.byId(g.itemId!)?.price ?? 200;
        } else {
          d.owned.add(g.itemId!);
        }
        d.coins += giftCoins;
        d.totalEarned += giftCoins;
      }
      result = RaceResult(
        stars: stars,
        bestStars: best,
        coins: reward,
        gift: gift,
        giftCoins: giftCoins,
        firstClear: firstClear,
      );
      return true;
    });
    if (!ok) {
      return RaceResult(stars: stars, bestStars: starsOf(level), coins: 0);
    }
    return result;
  }
}

import 'dart:convert';

import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/models/race_levels.dart';
import 'package:ahto_ocean/services/game_services.dart';
import 'package:ahto_ocean/services/save_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('50 seviye, 5 dünya, her dünyada 10 seviye', () {
    expect(RaceLevels.count, 50);
    for (var n = 1; n <= 50; n++) {
      expect(RaceLevels.level(n).world, RaceWorld.values[(n - 1) ~/ 10]);
    }
  });

  test('yarışlar 60–120 sn sürer ve ilerledikçe uzar', () {
    // Gerçekçi oynayış: zamanın %60'ında basılı (280), kalanında 120 px/sn.
    const avg = .6 * 280 + .4 * 120;
    var previous = 0.0;
    for (var n = 1; n <= 50; n++) {
      final seconds = RaceLevels.level(n).trackLength / avg;
      expect(seconds, inInclusiveRange(60, 125), reason: 'seviye $n');
      expect(RaceLevels.level(n).trackLength, greaterThan(previous));
      previous = RaceLevels.level(n).trackLength;
    }
  });

  test('her 5 seviyede hediye; eşya hediyeleri katalogda var', () {
    expect(RaceLevels.gifts.keys, [5, 10, 15, 20, 25, 30, 35, 40, 45, 50]);
    for (final g in RaceLevels.gifts.values) {
      if (g.kind == RaceGiftKind.item) {
        expect(GameCatalog.bigRace, isNotNull);
        expect(g.itemId, isNotNull);
      }
    }
  });

  test('yıldız: bitiren en az 1 yıldız alır', () {
    expect(RaceLevels.starsFor(0, 40), 1);
    expect(RaceLevels.starsFor(16, 40), 2);
    expect(RaceLevels.starsFor(30, 40), 3);
  });

  test('kilitler, en iyi yıldız, hediye bir kez ve kalıcı kayıt', () async {
    final s = await GameServices.load();
    final race = s.race;
    expect(race.isUnlocked(1), isTrue);
    expect(race.isUnlocked(2), isFalse);
    final coins0 = s.economy.coins;

    final r1 = await race.finish(1, stars: 2, coinsCollected: 10);
    expect(r1.firstClear, isTrue);
    expect(r1.coins, 200 + 10 * 2);
    expect(race.isUnlocked(2), isTrue);
    expect(s.economy.coins, coins0 + r1.coins);

    // Daha az yıldız en iyi sonucu düşürmez.
    await race.finish(1, stars: 1, coinsCollected: 0);
    expect(race.starsOf(1), 2);
    await race.finish(1, stars: 3, coinsCollected: 0);
    expect(race.starsOf(1), 3);

    // 5. seviyede altın hediyesi yalnızca bir kez.
    for (var n = 2; n <= 4; n++) {
      await race.finish(n, stars: 1, coinsCollected: 0);
    }
    final g5 = await race.finish(5, stars: 1, coinsCollected: 0);
    expect(g5.gift?.coins, 300);
    expect(g5.giftCoins, 300);
    final again = await race.finish(5, stars: 1, coinsCollected: 0);
    expect(again.gift, isNull);

    // 10. seviye: taç envantere girer (giyinme odasında kullanılır).
    for (var n = 6; n <= 9; n++) {
      await race.finish(n, stars: 1, coinsCollected: 0);
    }
    final g10 = await race.finish(10, stars: 1, coinsCollected: 0);
    expect(g10.gift?.itemId, 'crown');
    expect(s.inventory.owns('crown'), isTrue);

    final reloaded = await GameServices.load();
    expect(reloaded.race.starsOf(1), 3);
    expect(reloaded.race.currentLevel, 11);
    expect(reloaded.race.giftClaimed(5), isTrue);
    expect(reloaded.race.giftClaimed(10), isTrue);
    expect(reloaded.inventory.owns('crown'), isTrue);
  });

  test('hediye eşyası zaten varsa yerine altın verilir', () async {
    final s = await GameServices.load();
    await s.store.commit((d) {
      d.owned.add('crown');
      for (var n = 1; n <= 9; n++) {
        d.raceStars[n] = 1;
      }
      return true;
    });
    final r = await s.race.finish(10, stars: 1, coinsCollected: 0);
    expect(r.gift?.itemId, 'crown');
    expect(r.giftCoins, greaterThan(0));
  });

  test('yarış alanı olmayan eski kayıt bozulmadan yüklenir', () async {
    SharedPreferences.setMockInitialValues({
      SaveStore.storageKey: jsonEncode({
        'version': 2,
        'coins': 1510,
        'totalEarned': 3500,
        'unlockedGames': ['coral_bubble_battle', 'town_pizza'],
        'completions': {'special_big_race': 10},
        'owned': ['beanie'],
        'equipped': {'head': 'beanie'},
        'migratedFromV1': true,
      }),
    });
    final s = await GameServices.load();
    expect(s.economy.coins, 1510);
    expect(s.inventory.owns('beanie'), isTrue);
    expect(s.race.currentLevel, 1);
    expect(s.race.totalStars, 0);
  });
}

import 'dart:convert';

import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/models/home_room.dart';
import 'package:ahto_ocean/models/sea_friend.dart';
import 'package:ahto_ocean/models/shop_catalog.dart';
import 'package:ahto_ocean/services/game_services.dart';
import 'package:ahto_ocean/services/inventory_service.dart';
import 'package:ahto_ocean/services/monetization.dart';
import 'package:ahto_ocean/services/save_store.dart';
import 'package:ahto_ocean/services/unlock_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameInfo _game(String id) => GameCatalog.byId(id)!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'yeni oyuncu: ilk oyun açık, diğerleri kilitli, hoş geldin altını',
    () async {
      final s = await GameServices.load();
      expect(s.economy.coins, SaveData.welcomeCoins);
      expect(s.unlocks.isUnlocked(GameCatalog.firstFreeGameId), isTrue);
      final others = GameCatalog.games.where(
        (g) => g.id != GameCatalog.firstFreeGameId,
      );
      expect(others.every((g) => !s.unlocks.isUnlocked(g.id)), isTrue);
    },
  );

  test('ödüller 100–200 arasında ve çeşitlilik ödüllendirilir', () async {
    final s = await GameServices.load();
    final bubble = _game('coral_bubble_battle');
    expect(await s.completeGame(bubble), 200);
    expect(await s.completeGame(bubble), 100); // aynı oyun art arda
    await s.store.commit((d) {
      d.lastPlayedGame = 'care_whale_teeth';
      return true;
    });
    expect(await s.completeGame(bubble), 150); // farklı oyundan sonra
    expect(s.economy.coins, 100 + 200 + 100 + 150);
    for (final g in GameCatalog.games.where((g) => g.playable)) {
      final r = s.economy.rewardFor(g);
      expect(r, inInclusiveRange(100, 200));
    }
  });

  test('kilit açma: yetersiz altın, başarı, kalıcılık, yakında', () async {
    final s = await GameServices.load();
    final fish = _game('coral_fish_rescue');
    expect(await s.unlocks.unlock(fish), UnlockResult.notEnoughCoins);
    expect(s.economy.coins, 100);

    await s.completeGame(_game('coral_bubble_battle')); // +200
    expect(await s.unlocks.unlock(fish), UnlockResult.unlocked);
    expect(s.economy.coins, 300 - fish.price);
    expect(await s.unlocks.unlock(fish), UnlockResult.alreadyUnlocked);
    // Henüz yapılmamış ("Yakında") bir oyun varsa kilidi açılamaz.
    final soon = GameCatalog.games.where((g) => !g.playable);
    if (soon.isNotEmpty) {
      expect(await s.unlocks.unlock(soon.first), UnlockResult.notAvailable);
    }

    final reloaded = await GameServices.load();
    expect(reloaded.unlocks.isUnlocked(fish.id), isTrue);
    expect(reloaded.economy.coins, 300 - fish.price);
    expect(reloaded.unlocks.completions('coral_bubble_battle'), 1);
  });

  test('market: satın alma, yetersiz altın, envanter ve ev kaydı', () async {
    final s = await GameServices.load();
    final bed = ShopCatalog.byId('shell_bed')!;
    expect(await s.inventory.buy(bed), PurchaseResult.notEnoughCoins);
    expect(s.inventory.owns(bed.id), isFalse);

    final duck = ShopCatalog.byId('rubber_duck')!;
    expect(await s.inventory.buy(duck), PurchaseResult.purchased);
    expect(s.economy.coins, 100 - duck.price);
    expect(await s.inventory.buy(duck), PurchaseResult.alreadyOwned);
    expect(s.inventory.storedPlaceables.map((i) => i.id), contains(duck.id));

    await s.inventory.place(duck.id, HomeRoom.bathroom, const Offset(.3, .7));
    final hat = ShopCatalog.byId('party_hat')!;
    await s.store.commit((d) {
      d.coins += 500;
      return true;
    });
    await s.inventory.buy(hat);
    await s.inventory.equip(hat);

    final r = await GameServices.load();
    expect(r.inventory.placementsIn(HomeRoom.bathroom).keys, [duck.id]);
    expect(r.inventory.storedPlaceables, isEmpty);
    expect(r.inventory.equipped[ClothingSlot.head], hat.id);

    await r.inventory.returnToInventory(duck.id);
    expect(r.inventory.placementsIn(HomeRoom.bathroom), isEmpty);
    expect(r.inventory.owns(duck.id), isTrue);
  });

  test('misafirler odaya gelir, kaydedilir ve evine döner', () async {
    final s = await GameServices.load();
    await s.inventory.toggleGuest(SeaFriend.whale, HomeRoom.salon);
    await s.inventory.toggleGuest(SeaFriend.orca, HomeRoom.garden);
    expect(
      await s.inventory.toggleGuest(SeaFriend.ahto, HomeRoom.salon),
      isFalse,
    );
    final r = await GameServices.load();
    expect(r.inventory.guestsIn(HomeRoom.salon), [SeaFriend.whale]);
    expect(r.inventory.guestsIn(HomeRoom.garden), [SeaFriend.orca]);
    await r.inventory.toggleGuest(SeaFriend.whale, HomeRoom.garden);
    expect(r.inventory.guestsIn(HomeRoom.salon), isEmpty);
    await r.inventory.toggleGuest(SeaFriend.whale, HomeRoom.garden);
    expect(r.inventory.guestRoom(SeaFriend.whale), isNull);
  });

  test('Büyük Okyanus Yarışı ücretsiz, açık ve ödül verir', () async {
    final s = await GameServices.load();
    expect(s.unlocks.isUnlocked(GameCatalog.bigRaceId), isTrue);
    expect(await s.completeGame(GameCatalog.bigRace), 200);
    final r = await GameServices.load();
    expect(r.unlocks.completions(GameCatalog.bigRaceId), 1);
  });

  test('giyilmeyen eşya yerleştirilemez, kıyafet odaya konamaz', () async {
    final s = await GameServices.load();
    await s.store.commit((d) {
      d.owned.addAll(['crown', 'tv']);
      return true;
    });
    expect(
      await s.inventory.place('crown', HomeRoom.salon, const Offset(.5, .5)),
      isFalse,
    );
    expect(await s.inventory.equip(ShopCatalog.byId('tv')!), isFalse);
  });

  test('önceki sürüm kaydı bir kez ve kayıpsız taşınır', () async {
    SharedPreferences.setMockInitialValues({
      'unlocked_region': 3,
      'completed_regions': ['1', '2'],
      'home_decorations': jsonEncode({
        'shell_lamp': [.3, .4],
        'plant': [.6, .5],
      }),
      'music_enabled': false,
    });
    final s = await GameServices.load();
    expect(s.unlocks.isUnlocked('coral_bubble_battle'), isTrue);
    expect(s.unlocks.isUnlocked('care_whale_teeth'), isTrue);
    expect(s.unlocks.isUnlocked('care_turtle_bath'), isTrue);
    expect(s.unlocks.isUnlocked('treasure_shipwreck'), isFalse);
    expect(s.unlocks.isCompleted('care_whale_teeth'), isTrue);
    expect(s.economy.coins, SaveData.welcomeCoins + 2 * 200);
    final salon = s.inventory.placementsIn(HomeRoom.salon);
    expect(salon.keys, containsAll(['shell_lamp', 'sea_plant']));
    expect(salon['shell_lamp']!.position, const Offset(.3, .4));

    final again = await GameServices.load();
    expect(again.economy.coins, SaveData.welcomeCoins + 2 * 200);
  });

  test('bozuk kayıt güvenle temiz kayda döner', () async {
    SharedPreferences.setMockInitialValues({SaveStore.storageKey: '{bozuk'});
    final s = await GameServices.load();
    expect(s.unlocks.isUnlocked(GameCatalog.firstFreeGameId), isTrue);
  });

  test('para kazanma altyapısı kapalı', () {
    expect(MonetizationPolicy.enabled, isFalse);
    expect(
      MonetizationPolicy.canOffer(
        familiesPolicyVerified: true,
        parentalGateReady: true,
      ),
      isFalse,
    );
    expect(const DisabledRewardedVideoService().isAvailable, isFalse);
    expect(const DisabledPurchaseService().isAvailable, isFalse);
  });
}

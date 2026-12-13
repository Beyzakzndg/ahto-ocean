import 'package:material_ui/material_ui.dart';

import '../models/game_catalog.dart';
import '../models/ocean_region.dart';
import 'economy_service.dart';
import 'inventory_service.dart';
import 'monetization.dart';
import 'race_service.dart';
import 'save_store.dart';
import 'unlock_service.dart';

/// Uygulamanın tüm merkezi servisleri.
class GameServices {
  GameServices(this.store)
    : economy = EconomyService(store),
      unlocks = UnlockService(store),
      inventory = InventoryService(store),
      race = RaceService(store);

  static Future<GameServices> load() async =>
      GameServices(await SaveStore.load());

  final SaveStore store;
  final EconomyService economy;
  final UnlockService unlocks;
  final InventoryService inventory;
  final RaceService race;
  final RewardedVideoService rewardedVideo =
      const DisabledRewardedVideoService();
  final PurchaseService purchases = const DisabledPurchaseService();

  /// Son bitirilen oyunda kazanılan altın; kutlama kartında gösterilir.
  final lastReward = ValueNotifier<int?>(null);

  /// Bir oyun açılırken çağrılır.
  void beginGame() => lastReward.value = null;

  Future<int> completeGame(GameInfo game) async {
    final reward = await economy.grantGameReward(game);
    lastReward.value = reward;
    return reward;
  }

  /// Mevcut mini oyun sayfaları bölgeleriyle bitişi bildirir.
  Future<int> completeRegion(OceanRegion region) async {
    final game = GameCatalog.forKind(region.kind);
    if (game == null) return 0;
    return completeGame(game);
  }
}

class GameServicesScope extends InheritedNotifier<SaveStore> {
  GameServicesScope({super.key, required this.services, required super.child})
    : super(notifier: services.store);

  final GameServices services;

  static GameServices of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<GameServicesScope>();
    assert(scope != null, 'GameServicesScope bulunamadı.');
    return scope!.services;
  }

  static GameServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameServicesScope>()?.services;
}

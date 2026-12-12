import '../models/game_catalog.dart';
import 'save_store.dart';

enum UnlockResult {
  unlocked,
  alreadyUnlocked,
  notEnoughCoins,

  /// Oyun henüz yapılmadı ("Yakında").
  notAvailable,
  saveFailed,
}

/// Oyun kilitleri. Açılan oyun kalıcı olarak açık kalır.
class UnlockService {
  UnlockService(this._store);

  final SaveStore _store;

  bool isUnlocked(String gameId) =>
      _store.data.unlockedGames.contains(gameId) ||
      GameCatalog.byId(gameId)?.price == 0;

  int completions(String gameId) => _store.data.completions[gameId] ?? 0;

  bool isCompleted(String gameId) => completions(gameId) > 0;

  int get completedGameCount =>
      _store.data.completions.values.where((c) => c > 0).length;

  int unlockedInWorld(GameWorld world) =>
      GameCatalog.inWorld(world).where((g) => isUnlocked(g.id)).length;

  /// Altını düşürmek ve kilidi açmak tek kayıtta yapılır.
  Future<UnlockResult> unlock(GameInfo game) async {
    if (!game.playable) return UnlockResult.notAvailable;
    if (isUnlocked(game.id)) return UnlockResult.alreadyUnlocked;
    if (_store.data.coins < game.price) return UnlockResult.notEnoughCoins;
    var result = UnlockResult.unlocked;
    final ok = await _store.commit((d) {
      if (d.unlockedGames.contains(game.id)) {
        result = UnlockResult.alreadyUnlocked;
        return false;
      }
      if (d.coins < game.price) {
        result = UnlockResult.notEnoughCoins;
        return false;
      }
      d.coins -= game.price;
      d.unlockedGames.add(game.id);
      return true;
    });
    if (!ok && result == UnlockResult.unlocked) return UnlockResult.saveFailed;
    return result;
  }
}

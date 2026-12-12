import '../models/game_catalog.dart';
import 'save_store.dart';

/// Oyun altını: kazanma ve bakiye. Altın yalnızca oyun içinde kazanılır;
/// gerçek parayla altın satılmaz.
class EconomyService {
  EconomyService(this._store);

  final SaveStore _store;

  int get coins => _store.data.coins;
  int get totalEarned => _store.data.totalEarned;

  bool canAfford(int price) => coins >= price;

  /// Bir sonraki tamamlamada kazanılacak altın (100–200).
  int rewardFor(GameInfo game) {
    final d = _store.data;
    if ((d.completions[game.id] ?? 0) == 0) {
      return EconomyRules.firstCompletionReward;
    }
    final variety = d.lastPlayedGame != game.id ? EconomyRules.varietyBonus : 0;
    return EconomyRules.replayReward + variety;
  }

  /// Oyun bitince çağrılır: tamamlamayı sayar ve ödülü verir.
  /// Kaydedilen ödülü döndürür (kayıt başarısızsa 0).
  Future<int> grantGameReward(GameInfo game) async {
    final reward = rewardFor(game);
    final ok = await _store.commit((d) {
      d.completions[game.id] = (d.completions[game.id] ?? 0) + 1;
      d.lastPlayedGame = game.id;
      d.coins += reward;
      d.totalEarned += reward;
      return true;
    });
    return ok ? reward : 0;
  }
}

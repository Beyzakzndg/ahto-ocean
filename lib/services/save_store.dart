import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_catalog.dart';
import '../models/home_room.dart';
import '../models/sea_friend.dart';
import '../models/shop_catalog.dart';

/// Bir eşyanın evdeki yeri (oda + 0..1 aralığında konum).
class Placement {
  const Placement(this.room, this.position);

  final HomeRoom room;
  final Offset position;

  Map<String, Object> toJson() => {
    'room': room.name,
    'x': position.dx,
    'y': position.dy,
  };

  static Placement? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final room = HomeRoom.byName('${raw['room']}');
    final x = raw['x'], y = raw['y'];
    if (room == null || x is! num || y is! num) return null;
    return Placement(room, Offset(x.toDouble(), y.toDouble()));
  }
}

/// Kalıcı oyun kaydının tamamı. Tek bir JSON değeri olarak yazılır; böylece
/// altın, kilitler ve envanter her zaman birlikte ve tutarlı kaydedilir.
class SaveData {
  SaveData({
    this.coins = 0,
    this.totalEarned = 0,
    Set<String>? unlockedGames,
    Map<String, int>? completions,
    this.lastPlayedGame,
    Set<String>? owned,
    Map<String, Placement>? placements,
    Map<ClothingSlot, String>? equipped,
    Map<SeaFriend, HomeRoom>? guests,
    Map<int, int>? raceStars,
    Set<int>? raceGifts,
    this.migratedFromV1 = false,
  }) : guests = guests ?? {},
       raceStars = raceStars ?? {},
       raceGifts = raceGifts ?? {},
       unlockedGames = unlockedGames ?? {},
       completions = completions ?? {},
       owned = owned ?? {},
       placements = placements ?? {},
       equipped = equipped ?? {};

  static const version = 2;

  /// Yeni oyuncuya hoş geldin hediyesi: markete hemen göz atabilsin.
  static const welcomeCoins = 100;

  factory SaveData.fresh() => SaveData(
    coins: welcomeCoins,
    unlockedGames: {GameCatalog.firstFreeGameId},
  );

  int coins;
  int totalEarned;
  final Set<String> unlockedGames;
  final Map<String, int> completions;
  String? lastPlayedGame;
  final Set<String> owned;
  final Map<String, Placement> placements;
  final Map<ClothingSlot, String> equipped;

  /// Ahto'nun evindeki misafir arkadaşlar ve bulundukları oda.
  final Map<SeaFriend, HomeRoom> guests;

  /// Büyük Okyanus Yarışı: seviye → en iyi yıldız (1–3).
  final Map<int, int> raceStars;

  /// Alınmış seviye hediyeleri (5, 10, …).
  final Set<int> raceGifts;
  bool migratedFromV1;

  Map<String, Object?> toJson() => {
    'version': version,
    'coins': coins,
    'totalEarned': totalEarned,
    'unlockedGames': unlockedGames.toList()..sort(),
    'completions': completions,
    'lastPlayedGame': lastPlayedGame,
    'owned': owned.toList()..sort(),
    'placements': placements.map((k, v) => MapEntry(k, v.toJson())),
    'equipped': equipped.map((k, v) => MapEntry(k.name, v)),
    'guests': guests.map((k, v) => MapEntry(k.name, v.name)),
    'raceStars': raceStars.map((k, v) => MapEntry('$k', v)),
    'raceGifts': raceGifts.toList()..sort(),
    'migratedFromV1': migratedFromV1,
  };

  /// Bozuk ya da eksik alanlar güvenle atlanır; bilinmeyen kimlikler
  /// (silinmiş eşyalar) yüklenmez.
  factory SaveData.fromJson(Map<String, Object?> json) {
    int asInt(Object? v) => v is num ? v.toInt() : 0;
    final unlocked = <String>{
      for (final id in (json['unlockedGames'] as List? ?? const []))
        if (GameCatalog.byId('$id') != null) '$id',
    }..add(GameCatalog.firstFreeGameId);
    final completions = <String, int>{};
    final rawCompletions = json['completions'];
    if (rawCompletions is Map) {
      rawCompletions.forEach((k, v) {
        if (GameCatalog.byId('$k') != null && v is num) {
          completions['$k'] = v.toInt();
        }
      });
    }
    final owned = <String>{
      for (final id in (json['owned'] as List? ?? const []))
        if (ShopCatalog.byId('$id') != null) '$id',
    };
    final placements = <String, Placement>{};
    final rawPlacements = json['placements'];
    if (rawPlacements is Map) {
      rawPlacements.forEach((k, v) {
        final p = Placement.fromJson(v);
        if (p != null && owned.contains('$k')) placements['$k'] = p;
      });
    }
    final equipped = <ClothingSlot, String>{};
    final rawEquipped = json['equipped'];
    if (rawEquipped is Map) {
      rawEquipped.forEach((k, v) {
        final slot = ClothingSlot.values.where((s) => s.name == '$k');
        final item = ShopCatalog.byId('$v');
        if (slot.isNotEmpty &&
            item != null &&
            item.slot == slot.first &&
            owned.contains(item.id)) {
          equipped[slot.first] = item.id;
        }
      });
    }
    final guests = <SeaFriend, HomeRoom>{};
    final rawGuests = json['guests'];
    if (rawGuests is Map) {
      rawGuests.forEach((k, v) {
        final friend = SeaFriend.byName('$k');
        final room = HomeRoom.byName('$v');
        if (friend != null &&
            SeaFriend.guests.contains(friend) &&
            room != null &&
            room != HomeRoom.dressing) {
          guests[friend] = room;
        }
      });
    }
    final raceStars = <int, int>{};
    final rawRace = json['raceStars'];
    if (rawRace is Map) {
      rawRace.forEach((k, v) {
        final level = int.tryParse('$k');
        if (level != null && level >= 1 && level <= 50 && v is num) {
          raceStars[level] = v.toInt().clamp(1, 3);
        }
      });
    }
    final raceGifts = <int>{
      for (final g in (json['raceGifts'] as List? ?? const []))
        if (g is num && g >= 1 && g <= 50) g.toInt(),
    };
    final last = json['lastPlayedGame'];
    return SaveData(
      coins: asInt(json['coins']).clamp(0, 1 << 30),
      totalEarned: asInt(json['totalEarned']),
      unlockedGames: unlocked,
      completions: completions,
      lastPlayedGame: last is String ? last : null,
      owned: owned,
      placements: placements,
      equipped: equipped,
      guests: guests,
      raceStars: raceStars,
      raceGifts: raceGifts,
      migratedFromV1: json['migratedFromV1'] == true,
    );
  }

  SaveData copy() => SaveData.fromJson(
    jsonDecode(jsonEncode(toJson())) as Map<String, Object?>,
  );
}

/// SharedPreferences üzerinde, işlem (transaction) mantığıyla çalışan kayıt.
class SaveStore extends ChangeNotifier {
  SaveStore._(this._preferences, this._data);

  static const storageKey = 'ahto_save_v2';

  // Önceki sürümün (v1) anahtarları; yalnızca okunur, silinmez.
  static const _v1Unlocked = 'unlocked_region';
  static const _v1Completed = 'completed_regions';
  static const _v1Decorations = 'home_decorations';

  final SharedPreferences _preferences;
  SaveData _data;
  Future<void> _queue = Future.value();

  SaveData get data => _data;

  static Future<SaveStore> load() async {
    final preferences = await SharedPreferences.getInstance();
    SaveData data;
    final raw = preferences.getString(storageKey);
    if (raw != null) {
      try {
        data = SaveData.fromJson(jsonDecode(raw) as Map<String, Object?>);
      } on Object {
        // Bozuk kayıt: çocuğun önünü kesmemek için temiz kayıtla başla.
        data = SaveData.fresh();
      }
    } else {
      data = SaveData.fresh();
    }
    final store = SaveStore._(preferences, data);
    if (!data.migratedFromV1) await store._migrateFromV1();
    return store;
  }

  /// Önceki sürümün tamamlanan bölümleri, açık bölümleri ve ev süsleri
  /// yeni sisteme taşınır. Tamamlanan her bölüm için ilk tamamlama ödülü
  /// verilir; böylece çocuk kazandıklarını kaybetmez.
  Future<void> _migrateFromV1() async {
    final p = _preferences;
    final hasV1 =
        p.containsKey(_v1Unlocked) ||
        p.containsKey(_v1Completed) ||
        p.containsKey(_v1Decorations);
    await commit((d) {
      d.migratedFromV1 = true;
      if (!hasV1) return true;
      final unlockedRegion = p.getInt(_v1Unlocked) ?? 1;
      for (final entry in GameCatalog.legacyRegionGame.entries) {
        if (entry.key <= unlockedRegion) d.unlockedGames.add(entry.value);
      }
      final completed = (p.getStringList(_v1Completed) ?? const [])
          .map(int.tryParse)
          .whereType<int>();
      for (final region in completed) {
        final gameId = GameCatalog.legacyRegionGame[region];
        if (gameId == null) continue;
        d.unlockedGames.add(gameId);
        if ((d.completions[gameId] ?? 0) == 0) {
          d.completions[gameId] = 1;
          d.coins += EconomyRules.firstCompletionReward;
          d.totalEarned += EconomyRules.firstCompletionReward;
        }
      }
      final rawDecorations = p.getString(_v1Decorations);
      if (rawDecorations != null) {
        try {
          final decoded = jsonDecode(rawDecorations) as Map<String, dynamic>;
          decoded.forEach((oldId, value) {
            final newId = ShopCatalog.legacyDecorations[oldId];
            if (newId == null || value is! List || value.length < 2) return;
            d.owned.add(newId);
            d.placements[newId] = Placement(
              HomeRoom.salon,
              Offset(
                (value[0] as num).toDouble(),
                (value[1] as num).toDouble(),
              ),
            );
          });
        } on Object {
          // Okunamayan eski süs kaydı atlanır.
        }
      }
      return true;
    });
  }

  /// [mutate] verinin bir kopyasında uygulanır ve tek seferde yazılır.
  /// Yazma başarısız olursa hiçbir değişiklik kalmaz ve `false` döner.
  Future<bool> commit(bool? Function(SaveData data) mutate) {
    final completer = Completer<bool>();
    _queue = _queue.then((_) async {
      final draft = _data.copy();
      final accepted = mutate(draft);
      if (accepted == false) {
        completer.complete(false);
        return;
      }
      bool ok;
      try {
        ok = await _preferences.setString(
          storageKey,
          jsonEncode(draft.toJson()),
        );
      } on Object {
        ok = false;
      }
      if (ok) {
        _data = draft;
        notifyListeners();
      }
      completer.complete(ok);
    });
    return completer.future;
  }
}

/// Ekonomi dengesi; tek yerde tanımlı ki kolayca ayarlanabilsin.
abstract final class EconomyRules {
  /// Bir oyunu ilk kez bitirme ödülü.
  static const firstCompletionReward = 200;

  /// Tekrar oynama ödülü.
  static const replayReward = 100;

  /// Son oynanandan farklı bir oyunu tekrar oynama bonusu: çeşitliliği
  /// ödüllendirir, aynı oyunu art arda oynamaya zorlamaz.
  static const varietyBonus = 50;
}

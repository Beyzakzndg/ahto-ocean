import 'dart:io';

import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/models/ocean_region.dart';
import 'package:ahto_ocean/models/shop_catalog.dart';
import 'package:ahto_ocean/widgets/shop_item_art.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dünyalardaki oynanabilir oyun sayısı (Büyük Okyanus Yarışı hariç).
const expectedPlayable = 17;

void main() {
  test('5 dünya × 10 oyun, benzersiz kimlikler', () {
    expect(GameCatalog.games, hasLength(50));
    for (final w in GameWorld.values) {
      expect(GameCatalog.inWorld(w), hasLength(10), reason: w.name);
    }
    final ids = GameCatalog.games.map((g) => g.id).toSet();
    expect(ids, hasLength(50));
    expect(GameCatalog.byId(GameCatalog.firstFreeGameId)!.price, 0);
  });

  test('oynanabilir oyunlar katalogda ve bölgeleriyle eşleşik', () {
    for (final region in oceanRegions) {
      final game = GameCatalog.forKind(region.kind);
      expect(game, isNotNull, reason: region.title);
      expect(game!.region, same(region));
    }
    expect(
      GameCatalog.games.where((g) => g.playable),
      hasLength(expectedPlayable),
    );
    for (final id in GameCatalog.legacyRegionGame.values) {
      expect(GameCatalog.byId(id)?.playable, isTrue, reason: id);
    }
  });

  test('market: en az 60 eşya, 6 kategori, her birinin çizimi var', () {
    expect(ShopCatalog.items.length, greaterThanOrEqualTo(60));
    final ids = ShopCatalog.items.map((i) => i.id).toSet();
    expect(ids, hasLength(ShopCatalog.items.length));
    for (final c in ShopCategory.values) {
      expect(ShopCatalog.inCategory(c), isNotEmpty, reason: c.name);
    }
    for (final item in ShopCatalog.items) {
      expect(ShopItemPainter.hasArt(item.id), isTrue, reason: item.id);
      expect(
        File(ShopItemArt.spritePath(item.id)).existsSync(),
        isTrue,
        reason: item.id,
      );
      expect(item.price, greaterThan(0));
      expect(
        item.wearable,
        item.category == ShopCategory.clothes,
        reason: item.id,
      );
    }
    for (final id in ShopCatalog.legacyDecorations.values) {
      expect(ShopCatalog.byId(id), isNotNull, reason: id);
    }
  });
}

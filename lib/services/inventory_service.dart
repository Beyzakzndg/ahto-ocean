import 'package:material_ui/material_ui.dart';

import '../models/home_room.dart';
import '../models/sea_friend.dart';
import '../models/shop_catalog.dart';
import 'save_store.dart';

enum PurchaseResult { purchased, alreadyOwned, notEnoughCoins, saveFailed }

/// Satın alınan eşyalar, evdeki yerleri ve Ahto'nun kıyafetleri.
class InventoryService {
  InventoryService(this._store);

  final SaveStore _store;

  bool owns(String itemId) => _store.data.owned.contains(itemId);

  List<ShopItem> get ownedItems => [
    for (final item in ShopCatalog.items)
      if (owns(item.id)) item,
  ];

  /// Henüz bir odaya yerleştirilmemiş eşyalar (envanter tepsisi).
  List<ShopItem> get storedPlaceables => [
    for (final item in ownedItems)
      if (item.placeable && !_store.data.placements.containsKey(item.id)) item,
  ];

  Map<String, Placement> placementsIn(HomeRoom room) => {
    for (final e in _store.data.placements.entries)
      if (e.value.room == room) e.key: e.value,
  };

  Map<ClothingSlot, String> get equipped =>
      Map.unmodifiable(_store.data.equipped);

  /// Altını düşürmek ve eşyayı envantere eklemek tek kayıtta yapılır.
  Future<PurchaseResult> buy(ShopItem item) async {
    if (owns(item.id)) return PurchaseResult.alreadyOwned;
    if (_store.data.coins < item.price) return PurchaseResult.notEnoughCoins;
    var result = PurchaseResult.purchased;
    final ok = await _store.commit((d) {
      if (d.owned.contains(item.id)) {
        result = PurchaseResult.alreadyOwned;
        return false;
      }
      if (d.coins < item.price) {
        result = PurchaseResult.notEnoughCoins;
        return false;
      }
      d.coins -= item.price;
      d.owned.add(item.id);
      return true;
    });
    if (!ok && result == PurchaseResult.purchased) {
      return PurchaseResult.saveFailed;
    }
    return result;
  }

  Future<bool> place(String itemId, HomeRoom room, Offset position) {
    return _store.commit((d) {
      final item = ShopCatalog.byId(itemId);
      if (item == null || !item.placeable || !d.owned.contains(itemId)) {
        return false;
      }
      d.placements[itemId] = Placement(
        room,
        Offset(position.dx.clamp(0.0, 1.0), position.dy.clamp(0.0, 1.0)),
      );
      return true;
    });
  }

  Future<bool> returnToInventory(String itemId) {
    return _store.commit((d) => d.placements.remove(itemId) != null);
  }

  Future<bool> equip(ShopItem item) {
    return _store.commit((d) {
      if (item.slot == null || !d.owned.contains(item.id)) return false;
      d.equipped[item.slot!] = item.id;
      return true;
    });
  }

  Future<bool> unequip(ClothingSlot slot) {
    return _store.commit((d) => d.equipped.remove(slot) != null);
  }

  // ------------------------------------------------------------- misafirler
  /// Bir odadaki misafir arkadaşlar.
  List<SeaFriend> guestsIn(HomeRoom room) => [
    for (final e in _store.data.guests.entries)
      if (e.value == room) e.key,
  ];

  HomeRoom? guestRoom(SeaFriend friend) => _store.data.guests[friend];

  /// Arkadaşı bu odaya davet eder; zaten buradaysa evine uğurlar.
  Future<bool> toggleGuest(SeaFriend friend, HomeRoom room) {
    if (!SeaFriend.guests.contains(friend) || room == HomeRoom.dressing) {
      return Future.value(false);
    }
    return _store.commit((d) {
      if (d.guests[friend] == room) {
        d.guests.remove(friend);
      } else {
        d.guests[friend] = room;
      }
      return true;
    });
  }
}

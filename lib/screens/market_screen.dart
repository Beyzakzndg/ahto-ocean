import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../models/voice_lines.dart';
import '../services/audio_service.dart';
import '../models/home_room.dart';
import '../models/shop_catalog.dart';
import '../services/game_services.dart';
import '../services/inventory_service.dart';
import '../widgets/ahto_character.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/friendly_dialog.dart';
import '../widgets/game_chrome.dart';
import '../widgets/ocean_backdrop.dart';
import '../widgets/shop_item_art.dart';
import 'house_screen.dart';

/// Ahto Market: oyun altınıyla eşya alınan mağaza.
class MarketScreen extends StatefulWidget {
  const MarketScreen({
    super.key,
    this.initialCategory = ShopCategory.furniture,
  });

  final ShopCategory initialCategory;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  late ShopCategory _category = widget.initialCategory;

  Future<void> _onItemTap(ShopItem item) async {
    final services = GameServicesScope.of(context);
    final inventory = services.inventory;
    final picture = ShopItemArt(item.id, size: 110, animate: true);
    if (inventory.owns(item.id)) {
      await showFriendlyDialog(
        context,
        title: item.name,
        message: item.wearable
            ? 'Bu sende zaten var! Giyinme odasında Ahto\'ya giydirebilirsin.'
            : 'Bu sende zaten var! Ahto\'nun evinde istediğin odaya koyabilirsin.',
        picture: picture,
      );
      return;
    }
    final coins = services.economy.coins;
    if (coins < item.price) {
      await showFriendlyDialog(
        context,
        title: 'Biraz daha altın!',
        message:
            '${item.name} ${item.price} altın, sende $coins altın var. '
            'Oyun oynayarak ${item.price - coins} altın daha toplayalım!',
        picture: picture,
        mood: AhtoMood.idle,
      );
      return;
    }
    final choice = await showFriendlyDialog(
      context,
      title: item.name,
      message: '${item.price} altınla satın alalım mı?',
      picture: picture,
      actions: const [
        FriendlyAction('Vazgeç', Icons.close_rounded, Color(0xFF7D8E99)),
        FriendlyAction(
          'Satın al',
          Icons.shopping_basket_rounded,
          OceanColors.coral,
          primary: true,
        ),
      ],
    );
    if (choice != 1 || !mounted) return;
    final result = await inventory.buy(item);
    if (!mounted) return;
    switch (result) {
      case PurchaseResult.purchased:
        final next = await showFriendlyDialog(
          context,
          title: 'Yaşasın!',
          sound: Sfx.purchase,
          message: item.wearable
              ? '${item.name} envanterine eklendi. Hemen giydirelim mi?'
              : '${item.name} envanterine eklendi. Ahto\'nun evine yerleştirebilirsin.',
          picture: picture,
          mood: AhtoMood.celebrate,
          actions: [
            const FriendlyAction(
              'Alışverişe devam',
              Icons.storefront_rounded,
              Color(0xFF3CB9D1),
            ),
            FriendlyAction(
              item.wearable ? 'Giydir' : 'Eve git',
              item.wearable ? Icons.checkroom_rounded : Icons.home_rounded,
              OceanColors.coral,
              primary: true,
            ),
          ],
        );
        if (next == 1 && mounted) {
          if (item.wearable) await inventory.equip(item);
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HouseScreen(
                initialRoom: item.wearable
                    ? HomeRoom.dressing
                    : HouseScreen.suggestedRoom(item),
              ),
            ),
          );
        }
      case PurchaseResult.alreadyOwned:
        break;
      case PurchaseResult.notEnoughCoins:
        await showFriendlyDialog(
          context,
          title: 'Biraz daha altın!',
          message: 'Oyun oynayarak altın toplayalım, sonra alırız.',
          mood: AhtoMood.idle,
        );
      case PurchaseResult.saveFailed:
        await showFriendlyDialog(
          context,
          title: 'Bir daha deneyelim',
          message: 'Kaydederken küçük bir sorun oldu. Altının yerinde duruyor.',
          mood: AhtoMood.idle,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.of(context);
    final items = ShopCatalog.inCategory(_category);
    final owned = ShopCatalog.items
        .where((i) => services.inventory.owns(i.id))
        .length;
    return SectionAudio(
      track: MusicTrack.market,
      voice: VoiceLines.market,
      child: Scaffold(
        body: OceanBackdrop(
          depth: 1,
          child: Column(
            children: [
              GameTopBar(
                title: 'Ahto Market',
                subtitle:
                    '${ShopCatalog.items.length} eşyadan $owned tanesi sende • altınlar oyunlardan kazanılır',
                trailing: const CoinCounter(compact: true),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 230,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 6, 16),
                        children: [
                          for (final c in ShopCategory.values)
                            _CategoryTab(
                              category: c,
                              selected: c == _category,
                              onTap: () => setState(() => _category = c),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        key: ValueKey(_category),
                        padding: const EdgeInsets.fromLTRB(10, 16, 22, 22),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 230,
                              mainAxisExtent: 230,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                            ),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final item = items[i];
                          return _ItemCard(
                            item: item,
                            owned: services.inventory.owns(item.id),
                            affordable: services.economy.canAfford(item.price),
                            onTap: () => _onItemTap(item),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ShopCategory category;
  final bool selected;
  final VoidCallback onTap;

  static const _icons = {
    ShopCategory.furniture: 'shell_sofa',
    ShopCategory.electronics: 'tv',
    ShopCategory.toys: 'beach_ball',
    ShopCategory.decor: 'flower_vase',
    ShopCategory.clothes: 'crown',
    ShopCategory.garden: 'palm_tree',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: category.title,
        child: GestureDetector(
          key: Key('category_${category.name}'),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            decoration: BoxDecoration(
              color: selected
                  ? category.color
                  : Colors.white.withValues(alpha: .92),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: selected ? Colors.white : category.color,
                width: 4,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ShopItemArt(_icons[category]!, size: 56),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.title,
                    style: TextStyle(
                      color: selected ? Colors.white : OceanColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.owned,
    required this.affordable,
    required this.onTap,
  });

  final ShopItem item;
  final bool owned;
  final bool affordable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${item.name}, ${owned ? 'sende var' : '${item.price} altın'}',
      child: GestureDetector(
        key: Key('item_${item.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: owned ? const Color(0xFF42B96A) : item.category.color,
              width: 4,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x44003B55), blurRadius: 10),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Color.lerp(item.category.color, Colors.white, .82),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(child: ShopItemArt(item.id, size: 120)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: OceanColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              if (owned)
                FittedBox(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF5E3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          color: Color(0xFF2E8A4D),
                          size: 22,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Sende var',
                          style: TextStyle(
                            color: Color(0xFF2E8A4D),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                PriceTag(price: item.price, affordable: affordable),
            ],
          ),
        ),
      ),
    );
  }
}

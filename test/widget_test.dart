import 'package:ahto_ocean/app/ahto_ocean_app.dart';
import 'package:ahto_ocean/models/home_room.dart';
import 'package:ahto_ocean/models/shop_catalog.dart';
import 'package:ahto_ocean/screens/house_screen.dart';
import 'package:ahto_ocean/screens/market_screen.dart';
import 'package:ahto_ocean/screens/worlds_screen.dart';
import 'package:ahto_ocean/services/game_services.dart';
import 'package:ahto_ocean/services/progress_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(ProgressService, GameServices)> _load() async =>
    (await ProgressService.load(), await GameServices.load());

Future<void> _settle(WidgetTester tester) async {
  // Sonsuz animasyonlar olduğundan pumpAndSettle yerine sabit adımlar.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (name, size) in const [
    ('tablet', Size(1280, 800)),
    ('telefon', Size(869, 411)),
  ]) {
    group('$name ekranı', () {
      setUp(() {
        final binding = TestWidgetsFlutterBinding.instance;
        binding.platformDispatcher.views.first.physicalSize = size * 2;
        binding.platformDispatcher.views.first.devicePixelRatio = 2;
      });
      tearDown(() {
        final view =
            TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
        view.resetPhysicalSize();
        view.resetDevicePixelRatio();
      });

      testWidgets('kasaba menüsü, dünyalar ve ilk oyun kartı', (tester) async {
        final (progress, services) = await _load();
        await tester.pumpWidget(
          AhtoOceanApp(progress: progress, services: services),
        );
        await _settle(tester);

        expect(find.text('AHTO'), findsOneWidget);
        for (final key in [
          'world_button',
          'market_button',
          'home_button',
          'dressing_button',
          'settings_button',
          'coin_counter',
        ]) {
          expect(find.byKey(Key(key)), findsOneWidget, reason: key);
        }

        await tester.tap(find.byKey(const Key('world_button')));
        await _settle(tester);
        expect(find.byType(WorldsScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('world_coralKingdom')));
        await _settle(tester);
        expect(find.byType(WorldGamesScreen), findsOneWidget);
        expect(
          find.byKey(const Key('game_coral_bubble_battle')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Büyük Okyanus Yarışı: seç, başla, yüz', (tester) async {
        final (progress, services) = await _load();
        await tester.pumpWidget(
          AhtoOceanApp(progress: progress, services: services),
        );
        await _settle(tester);
        await tester.tap(find.byKey(const Key('big_race_button')));
        await _settle(tester);
        // Seviye haritası: 1 açık, 2 kilitli.
        expect(find.byKey(const Key('race_map')), findsOneWidget);
        await tester.tap(find.byKey(const Key('race_level_2')));
        await _settle(tester);
        expect(find.byKey(const Key('racer_orca')), findsNothing);
        await tester.tap(find.byKey(const Key('race_level_1')));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('racer_orca')));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('start_race')));
        // Geri sayım ve basılı tutarak yüzme
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(Scaffold).last),
        );
        for (var i = 0; i < 20; i++) {
          await gesture.moveBy(const Offset(0, 3));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const Key('race_stars')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('market kategorileri taşmadan açılır', (tester) async {
        final (progress, services) = await _load();
        await tester.pumpWidget(
          AhtoOceanApp(progress: progress, services: services),
        );
        await _settle(tester);
        await tester.tap(find.byKey(const Key('market_button')));
        await _settle(tester);
        expect(find.byType(MarketScreen), findsOneWidget);
        for (final c in ShopCategory.values) {
          await tester.tap(find.byKey(Key('category_${c.name}')));
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: c.name);
        }
      });

      testWidgets('bütün odalar ve giyinme odası açılır', (tester) async {
        final (progress, services) = await _load();
        // Her odaya bir eşya koy, bir kıyafet giydir.
        await services.store.commit((d) {
          d.coins = 0;
          for (final item in ShopCatalog.items) {
            d.owned.add(item.id);
          }
          return true;
        });
        for (final (i, room) in HomeRoom.values.indexed) {
          if (room == HomeRoom.dressing) continue;
          final item = ShopCatalog.items
              .where((x) => x.placeable)
              .toList()[i * 7];
          await services.inventory.place(item.id, room, const Offset(.5, .7));
        }
        await services.inventory.equip(ShopCatalog.byId('crown')!);
        await services.inventory.equip(ShopCatalog.byId('sunglasses')!);
        await services.inventory.equip(ShopCatalog.byId('bow_tie')!);

        await tester.pumpWidget(
          AhtoOceanApp(progress: progress, services: services),
        );
        await _settle(tester);
        await tester.tap(find.byKey(const Key('home_button')));
        await _settle(tester);
        expect(find.byType(HouseScreen), findsOneWidget);
        for (final room in HomeRoom.values) {
          await tester.tap(find.byKey(Key('room_${room.name}')));
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: room.name);
        }
        expect(find.byKey(const Key('wear_crown')), findsOneWidget);
        await tester.tap(find.byKey(const Key('room_salon')));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('invite_whale')));
        await _settle(tester);
        expect(find.byKey(const Key('guest_whale')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}

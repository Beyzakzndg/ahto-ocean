// Yeni mini oyunların baştan sona oynanabildiğini ve ödül verdiğini doğrular.
import 'package:ahto_ocean/app/ahto_ocean_app.dart';
import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/models/ocean_region.dart';
import 'package:ahto_ocean/screens/minigame_screen.dart';
import 'package:ahto_ocean/services/game_services.dart';
import 'package:ahto_ocean/services/progress_service.dart';
import 'package:ahto_ocean/widgets/completion_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Oyunu açar; oynama adımlarını [play] yapar, sonunda ödül verildiğini
/// ve tebrik kartının çıktığını kontrol eder.
Future<void> playGame(
  WidgetTester tester,
  MiniGameKind kind,
  Future<void> Function(WidgetTester tester) play,
) async {
  final binding = TestWidgetsFlutterBinding.instance;
  binding.platformDispatcher.views.first.physicalSize = const Size(2560, 1600);
  binding.platformDispatcher.views.first.devicePixelRatio = 2;
  addTearDown(binding.platformDispatcher.views.first.resetPhysicalSize);
  addTearDown(binding.platformDispatcher.views.first.resetDevicePixelRatio);
  final progress = await ProgressService.load();
  final services = await GameServices.load();
  await tester.pumpWidget(AhtoOceanApp(progress: progress, services: services));
  await tester.pump();
  final region = oceanRegions.firstWhere((r) => r.kind == kind);
  Navigator.of(
    tester.element(find.byKey(const Key('world_button'))),
  ).push(MaterialPageRoute(builder: (_) => MiniGameScreen(region: region)));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }

  final game = GameCatalog.forKind(kind)!;
  expect(services.unlocks.isCompleted(game.id), isFalse);
  await play(tester);
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.byType(CompletionCard), findsOneWidget, reason: kind.name);
  expect(services.unlocks.isCompleted(game.id), isTrue, reason: kind.name);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
}

Future<void> frames(WidgetTester tester, int n, [int ms = 50]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Yengeç Yakalama', (tester) async {
    await playGame(tester, MiniGameKind.crabCatch, (tester) async {
      for (var i = 0; i < 8; i++) {
        await frames(tester, 12);
        await tester.tap(find.byKey(const Key('crab')), warnIfMissed: false);
      }
      await frames(tester, 30);
    });
  });

  testWidgets('Deniz Yıldızı Eşleştirme', (tester) async {
    await playGame(tester, MiniGameKind.starMatch, (tester) async {
      // Kartların yerini bilmeden: her çifti dene, eşleşenler açık kalır.
      for (var a = 0; a < 12; a++) {
        for (var b = a + 1; b < 12; b++) {
          await tester.tap(find.byKey(Key('card_$a')));
          await tester.pump(const Duration(milliseconds: 50));
          await tester.tap(find.byKey(Key('card_$b')));
          await tester.pump(const Duration(milliseconds: 1100));
        }
      }
    });
  });

  testWidgets('Mercan Boyama', (tester) async {
    await playGame(tester, MiniGameKind.coralPainting, (tester) async {
      await tester.tap(find.byKey(const Key('paint_3')));
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.tapAt(tester.getTopLeft(find.byKey(Key('region_$i'))));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await frames(tester, 40);
    });
  });

  testWidgets('İnci Toplama', (tester) async {
    await playGame(tester, MiniGameKind.pearlCollect, (tester) async {
      for (var i = 0; i < 12; i++) {
        final pearl = find.byKey(Key('pearl_$i'));
        if (pearl.evaluate().isEmpty) continue;
        await tester.tapAt(tester.getCenter(pearl));
        await frames(tester, 60);
      }
      await frames(tester, 30);
    });
  });

  testWidgets('Balık Besleme', (tester) async {
    await playGame(tester, MiniGameKind.fishFeeding, (tester) async {
      final area = tester.getRect(find.byType(GestureDetector).last);
      for (var i = 0; i < 12; i++) {
        await tester.tapAt(
          Offset(area.left + area.width * (.2 + (i % 4) * .2), area.top + 120),
        );
        await frames(tester, 30, 100);
      }
      await frames(tester, 80, 100);
    });
  });
}

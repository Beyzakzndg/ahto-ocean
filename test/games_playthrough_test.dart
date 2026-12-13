// Yeni mini oyunların baştan sona oynanabildiğini ve ödül verdiğini doğrular.
import 'package:ahto_ocean/app/ahto_ocean_app.dart';
import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/models/ocean_region.dart';
import 'package:ahto_ocean/screens/minigame_screen.dart';
import 'package:ahto_ocean/services/game_services.dart';
import 'package:ahto_ocean/services/progress_service.dart';
import 'package:ahto_ocean/widgets/completion_card.dart';
import 'package:ahto_ocean/widgets/sea_art.dart';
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
      Finder card(int i) => find.byKey(Key('card_$i'));
      Finder face(int i) =>
          find.descendant(of: card(i), matching: find.byType(SeaItemArt));
      final matched = <int>{};

      for (var a = 0; a < 12; a++) {
        if (matched.contains(a)) continue;
        for (var b = a + 1; b < 12; b++) {
          if (matched.contains(b)) continue;
          await tester.tap(card(a));
          await tester.tap(card(b));
          // Çift animasyonu sürerken üçüncü kart kapalı kalmalı.
          for (var c = 0; c < 12; c++) {
            if (c == a || c == b || matched.contains(c)) continue;
            await tester.tap(card(c));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 240));
            expect(face(c), findsNothing);
            break;
          }
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(milliseconds: 350));
          if (face(a).evaluate().isNotEmpty) {
            expect(face(b), findsOneWidget);
            matched.addAll([a, b]);
            break;
          }
        }
      }
      expect(matched, hasLength(12));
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

  testWidgets('Denizanası Dansı', (tester) async {
    await playGame(tester, MiniGameKind.jellyDance, (tester) async {
      final eye = find.byIcon(Icons.visibility_rounded);
      for (var round = 0; round < 4; round++) {
        final seq = <int>[];
        int? last;
        var seenShow = false;
        for (var k = 0; k < 200; k++) {
          await tester.pump(const Duration(milliseconds: 50));
          int? lit;
          for (var j = 0; j < 4; j++) {
            if (find.byKey(Key('lit_$j')).evaluate().isNotEmpty) lit = j;
          }
          if (lit != null && lit != last) seq.add(lit);
          last = lit;
          if (eye.evaluate().isNotEmpty) seenShow = true;
          if (seenShow && eye.evaluate().isEmpty) break;
        }
        expect(seq.length, round + 2);
        for (final j in seq) {
          await tester.tap(find.byKey(Key('jelly_$j')));
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
    });
  });

  testWidgets('Kabuk Bulmaca', (tester) async {
    await playGame(tester, MiniGameKind.shellPuzzle, (tester) async {
      for (var i = 0; i < 5; i++) {
        final piece = find.byKey(Key('piece_$i'));
        final to = tester.getCenter(find.byKey(Key('slot_$i')));
        await tester.drag(piece, to - tester.getCenter(piece));
        await tester.pump(const Duration(milliseconds: 300));
      }
    });
  });

  testWidgets('Mercan Bahçesi', (tester) async {
    await playGame(tester, MiniGameKind.coralGarden, (tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.tapAt(tester.getTopLeft(find.byKey(Key('spot_$i'))));
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (var i = 0; i < 5; i++) {
        final spot = tester.getTopLeft(find.byKey(Key('spot_$i')));
        await tester.timedDragFrom(
          spot - const Offset(15, 200),
          const Offset(30, 0),
          const Duration(seconds: 2),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    });
  });

  testWidgets('Yunus Doktoru', (tester) async {
    await playGame(tester, MiniGameKind.dolphinDoctor, (tester) async {
      for (var patient = 0; patient < 2; patient++) {
        for (final tool in ['thermometer', 'medicine', 'bandage']) {
          final from = find.byKey(Key('tool_$tool'));
          final to = tester.getCenter(find.byKey(const Key('doctor_target')));
          await tester.drag(from, to - tester.getCenter(from));
          await tester.pump(const Duration(milliseconds: 300));
        }
        await frames(tester, 25, 100);
      }
    });
  });

  testWidgets('Köpek Balığı Diş Bakımı', (tester) async {
    await playGame(tester, MiniGameKind.sharkTeeth, (tester) async {
      for (final k in ['bone', 'weed', 'shell', 'bone2']) {
        final from = find.byKey(Key('stuck_$k'));
        final to = tester.getCenter(find.byKey(const Key('trash_bin')));
        await tester.drag(from, to - tester.getCenter(from));
        await tester.pump(const Duration(milliseconds: 300));
      }
      for (var i = 0; i < 13; i++) {
        final p = tester.getTopLeft(find.byKey(Key('tooth_$i')));
        await tester.timedDragFrom(
          p - const Offset(8, 0),
          const Offset(16, 0),
          const Duration(milliseconds: 800),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    });
  });
}

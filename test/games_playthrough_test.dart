// Yeni mini oyunların baştan sona oynanabildiğini ve ödül verdiğini doğrular.
import 'dart:math';

import 'package:ahto_ocean/app/ahto_ocean_app.dart';
import 'package:ahto_ocean/game/minigames/park/sub_train_page.dart'
    show subTrainLevels;
import 'package:ahto_ocean/game/minigames/town/ice_cream_page.dart'
    show iceCreamOrders;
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

  testWidgets('Penguen Bakımı (3 seviye)', (tester) async {
    await playGame(tester, MiniGameKind.penguinCare, (tester) async {
      for (var lv = 0; lv < 3; lv++) {
        final c = tester.getCenter(find.byKey(const Key('penguin')));
        for (var k = 0; k < 4; k++) {
          if (find.byKey(const Key('fish_0')).evaluate().isNotEmpty) break;
          await tester.timedDragFrom(
            c - const Offset(60, 0),
            const Offset(120, 0),
            const Duration(seconds: 1),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        for (var f = 0; f < 2 + lv; f++) {
          final from = find.byKey(const Key('fish_0'));
          final to = tester.getCenter(find.byKey(const Key('penguin_beak')));
          await tester.drag(from, to - tester.getCenter(from));
          await tester.pump(const Duration(milliseconds: 300));
        }
        await frames(tester, 10, 100);
        await tester.tap(find.byKey(const Key('scarf_1')));
        await frames(tester, 35, 100);
      }
    });
  });

  testWidgets('Pasta Süsleme (3 seviye)', (tester) async {
    await playGame(tester, MiniGameKind.cake, (tester) async {
      for (var lv = 0; lv < 3; lv++) {
        for (var i = 0; i <= lv; i++) {
          await tester.tap(find.byKey(Key('layer_$i')));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await frames(tester, 10, 100);
        final top = tester.getRect(find.byKey(const Key('cake_top')));
        await tester.timedDragFrom(
          top.centerLeft + const Offset(2, 0),
          Offset(top.width - 4, 0),
          const Duration(milliseconds: 1500),
        );
        await frames(tester, 3, 100);
        await tester.tap(find.byKey(const Key('deco_candle')));
        for (var k = 0; k < 3 + lv; k++) {
          await tester.tapAt(top.center + Offset((k - 2) * 20.0, 0));
          await tester.pump(const Duration(milliseconds: 200));
        }
        await frames(tester, 35, 100);
      }
    });
  });

  testWidgets('Dondurma Hazırlama (3 seviye)', (tester) async {
    await playGame(tester, MiniGameKind.iceCream, (tester) async {
      for (var lv = 0; lv < iceCreamOrders.length; lv++) {
        for (final order in iceCreamOrders[lv]) {
          for (final flavor in order) {
            await tester.tap(find.byKey(Key('tub_$flavor')));
            await tester.pump(const Duration(milliseconds: 100));
          }
          await frames(tester, 5, 100);
          final from = find.byKey(const Key('ice_cream'));
          final to = tester.getCenter(find.byKey(const Key('customer')));
          await tester.drag(from, to - tester.getCenter(from));
          await frames(tester, 16, 100);
        }
        await frames(tester, 25, 100);
      }
    });
  });

  testWidgets('Araba Yıkama (3 seviye)', (tester) async {
    await playGame(tester, MiniGameKind.carWash, (tester) async {
      for (var lv = 0; lv < 3; lv++) {
        await frames(tester, 15, 100);
        await tester.tap(find.byKey(const Key('sprinkler')));
        await frames(tester, 30, 100);
        final crank = tester.getRect(find.byKey(const Key('crank')));
        final r = crank.width * .3;
        final g = await tester.startGesture(crank.center + Offset(r, 0));
        for (var k = 1; k <= 16 * 6; k++) {
          final a = k * 3.14159 / 8;
          await g.moveTo(crank.center + Offset(r * cos(a), r * sin(a)));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await frames(tester, 20, 100);
        for (var k = 0; k < 3; k++) {
          await tester.tap(find.byKey(const Key('dryer')));
          await tester.pump(const Duration(milliseconds: 150));
        }
        await frames(tester, 55, 100);
      }
    });
  });

  testWidgets('Denizaltı Treni (3 seviye)', (tester) async {
    await playGame(tester, MiniGameKind.subTrain, (tester) async {
      for (final stops in subTrainLevels) {
        for (final stop in stops) {
          await frames(tester, 20, 100);
          final piece = stop.piece;
          if (piece != null) {
            final from = find.byKey(Key('piece_${piece.name}'));
            final to = tester.getCenter(find.byKey(const Key('gap_target')));
            await tester.drag(from, to - tester.getCenter(from));
          } else {
            for (var i = 0; i < stop.riders; i++) {
              await tester.tap(find.byKey(Key('passenger_$i')));
              await tester.pump(const Duration(milliseconds: 200));
            }
          }
          await frames(tester, 25, 100);
        }
        await frames(tester, 25, 100);
      }
    });
  });
}

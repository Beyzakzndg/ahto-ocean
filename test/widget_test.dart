import 'package:ahto_ocean/app/ahto_ocean_app.dart';
import 'package:ahto_ocean/screens/adventure_map_screen.dart';
import 'package:ahto_ocean/services/progress_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ana menü ve macera haritası açılır', (tester) async {
    final progress = await ProgressService.load();

    await tester.pumpWidget(AhtoOceanApp(progress: progress));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('AHTO'), findsOneWidget);
    expect(find.byKey(const Key('play_button')), findsOneWidget);
    expect(find.byKey(const Key('map_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('map_button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AdventureMapScreen), findsOneWidget);
    expect(find.byKey(const Key('region_1')), findsOneWidget);
  });

  test('tamamlanan bölüm kaydedilir ve sıradaki bölüm açılır', () async {
    final progress = await ProgressService.load();
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.isUnlocked(2), isFalse);

    await progress.completeRegion(1);

    final reloaded = await ProgressService.load();
    expect(reloaded.isCompleted(1), isTrue);
    expect(reloaded.isUnlocked(2), isTrue);
    expect(reloaded.treasureCount, 3);
  });
}

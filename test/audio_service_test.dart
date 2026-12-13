import 'dart:io';

import 'package:ahto_ocean/models/game_catalog.dart';
import 'package:ahto_ocean/services/audio_service.dart';
import 'package:ahto_ocean/services/progress_service.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Recorder extends SilentAudioBackend {
  final log = <String>[];
  @override
  Future<void> playMusic(String file, double volume) async =>
      log.add('music:$file');
  @override
  Future<void> stopMusic() async => log.add('stop');
  @override
  Future<void> pauseMusic() async => log.add('pause');
  @override
  Future<void> resumeMusic() async => log.add('resume');
  @override
  Future<void> playSfx(String file, double volume) async =>
      log.add('sfx:$file');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('her müzik ve efekt dosyası projede var', () {
    for (final t in MusicTrack.values) {
      expect(File('assets/audio/music/${t.name}.ogg').existsSync(), isTrue);
    }
    for (final s in Sfx.values) {
      expect(File('assets/audio/sfx/${s.name}.ogg').existsSync(), isTrue);
    }
    // Oynanabilir her oyunun kendine özgü müziği var.
    for (final g in GameCatalog.all.where((g) => g.playable)) {
      expect(
        File('assets/audio/${gameMusicFile(g.id)}').existsSync(),
        isTrue,
        reason: g.id,
      );
    }
  });

  test('müzik yığını, ayarlar ve arka plana geçiş', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await ProgressService.load();
    final rec = _Recorder();
    final audio = AudioService.instance..attach(rec, settings);

    final menu = audio.enter(MusicTrack.menu);
    final market = audio.enter(MusicTrack.market);
    audio.release(market);
    expect(rec.log, [
      'music:music/menu.ogg',
      'music:music/market.ogg',
      'music:music/menu.ogg',
    ]);

    rec.log.clear();
    audio.didChangeAppLifecycleState(AppLifecycleState.paused);
    audio.play(Sfx.pop);
    audio.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(rec.log, ['pause', 'resume']);

    rec.log.clear();
    await settings.setMusicEnabled(false);
    await settings.setEffectsEnabled(false);
    audio.play(Sfx.coin);
    expect(rec.log, ['stop']);

    await settings.setMusicEnabled(true);
    await settings.setEffectsEnabled(true);
    expect(rec.log.last, 'music:music/menu.ogg');
    audio.play(Sfx.coin);
    expect(rec.log.last, 'sfx:sfx/coin.ogg');
    audio.release(menu);
    expect(rec.log.last, 'stop');
  });
}

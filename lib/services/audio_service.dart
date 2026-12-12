import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_catalog.dart';
import 'progress_service.dart';

/// Bölümlere göre arka plan müzikleri (`assets/audio/music/*.ogg`).
enum MusicTrack { menu, home, market, play, care, treasure, race }

/// Kısa ses efektleri (`assets/audio/sfx/*.ogg`).
enum Sfx {
  tap,
  pop,
  coin,
  purchase,
  unlock,
  celebrate,
  splash,
  brush,
  foam,
  swoosh,
  sparkle,
  drop,
  pickup,
  hmm,
  munch,
  zzz,
  whale,
  go,
}

/// Sesin gerçekten çalındığı katman. Testlerde ve eklentisiz ortamlarda
/// [SilentAudioBackend] kullanılır.
abstract class AudioBackend {
  Future<void> preload(List<String> files);
  Future<void> playMusic(String file, double volume);
  Future<void> stopMusic();
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> playSfx(String file, double volume);
  Future<void> speak(String text);
  Future<void> stopSpeaking();
}

class SilentAudioBackend implements AudioBackend {
  const SilentAudioBackend();

  @override
  Future<void> preload(List<String> files) async {}
  @override
  Future<void> playMusic(String file, double volume) async {}
  @override
  Future<void> stopMusic() async {}
  @override
  Future<void> pauseMusic() async {}
  @override
  Future<void> resumeMusic() async {}
  @override
  Future<void> playSfx(String file, double volume) async {}
  @override
  Future<void> speak(String text) async {}
  @override
  Future<void> stopSpeaking() async {}
}

/// Flame Audio ile müzik/efekt, cihazın çevrimdışı metin okuma motoruyla
/// Türkçe sesli yönlendirme.
class DeviceAudioBackend implements AudioBackend {
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  bool _ttsAvailable = false;

  Future<void> _initTts() async {
    if (_ttsReady) return;
    _ttsReady = true;
    try {
      final available = await _tts.isLanguageAvailable('tr-TR');
      _ttsAvailable = available == true || available == 1;
      if (!_ttsAvailable) return;
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.15);
      await _tts.setVolume(1);
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {
      _ttsAvailable = false;
    }
  }

  @override
  Future<void> preload(List<String> files) async {
    try {
      await FlameAudio.audioCache.loadAll(files);
    } catch (_) {}
  }

  @override
  Future<void> playMusic(String file, double volume) async {
    try {
      await FlameAudio.bgm.play(file, volume: volume);
    } catch (_) {}
  }

  @override
  Future<void> stopMusic() async {
    try {
      await FlameAudio.bgm.stop();
    } catch (_) {}
  }

  @override
  Future<void> pauseMusic() async {
    try {
      await FlameAudio.bgm.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeMusic() async {
    try {
      await FlameAudio.bgm.resume();
    } catch (_) {}
  }

  @override
  Future<void> playSfx(String file, double volume) async {
    try {
      await FlameAudio.play(file, volume: volume);
    } catch (_) {}
  }

  @override
  Future<void> speak(String text) async {
    await _initTts();
    if (!_ttsAvailable) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  @override
  Future<void> stopSpeaking() async {
    if (!_ttsAvailable) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

/// Müzik yığını, efektler ve sesli yönlendirme. Ayarlar [ProgressService]
/// içinden okunur; uygulama arka plana geçince her şey durur.
class AudioService with WidgetsBindingObserver {
  AudioService._();

  static final AudioService instance = AudioService._();

  AudioBackend _backend = const SilentAudioBackend();
  ProgressService? _settings;
  final List<(Object, MusicTrack)> _stack = [];
  MusicTrack? _playing;
  bool _foreground = true;
  final Map<Sfx, DateTime> _lastSfx = {};

  static const musicVolume = 0.32;
  static const sfxVolume = 0.85;

  bool get musicOn => _settings?.musicEnabled ?? true;
  bool get effectsOn => _settings?.effectsEnabled ?? true;
  bool get voiceOn => _settings?.voiceEnabled ?? true;

  /// Gerçek cihaz sesini bağlar (yalnızca `main()` içinde çağrılır).
  void attach(AudioBackend backend, ProgressService settings) {
    _backend = backend;
    _settings?.removeListener(_onSettings);
    _settings = settings;
    settings.addListener(_onSettings);
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      _backend.preload([for (final s in Sfx.values) 'sfx/${s.name}.ogg']),
    );
  }

  /// Bir ekranın müziğini başlatır; [release] ile önceki müziğe dönülür.
  Object enter(MusicTrack track) {
    final token = Object();
    _stack.add((token, track));
    _sync();
    return token;
  }

  void release(Object token) {
    _stack.removeWhere((e) => identical(e.$1, token));
    _sync();
  }

  void _onSettings() {
    if (!voiceOn) unawaited(_backend.stopSpeaking());
    _sync(force: true);
  }

  void _sync({bool force = false}) {
    final want = (_stack.isEmpty || !musicOn || !_foreground)
        ? null
        : _stack.last.$2;
    if (want == _playing && !force) return;
    if (want == null) {
      if (_playing != null) unawaited(_backend.stopMusic());
      _playing = null;
      return;
    }
    if (want != _playing) {
      _playing = want;
      unawaited(_backend.playMusic('music/${want.name}.ogg', musicVolume));
    }
  }

  /// [gapMs]: sürükleme gibi sürekli hareketlerde sesin sıklığı.
  void play(Sfx sfx, {double volume = 1, int gapMs = 70}) {
    if (!effectsOn || !_foreground) return;
    final now = DateTime.now();
    final last = _lastSfx[sfx];
    if (last != null && now.difference(last).inMilliseconds < gapMs) return;
    _lastSfx[sfx] = now;
    unawaited(_backend.playSfx('sfx/${sfx.name}.ogg', sfxVolume * volume));
  }

  void say(String text) {
    if (!voiceOn || !_foreground) return;
    unawaited(_backend.speak(text));
  }

  void stopVoice() => unawaited(_backend.stopSpeaking());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final fg = state == AppLifecycleState.resumed;
    if (fg == _foreground) return;
    _foreground = fg;
    if (!fg) {
      unawaited(_backend.stopSpeaking());
      if (_playing != null) unawaited(_backend.pauseMusic());
    } else if (_playing != null && musicOn) {
      unawaited(_backend.resumeMusic());
    } else {
      _sync(force: true);
    }
  }

  static MusicTrack trackForWorld(GameWorld world) => switch (world) {
    GameWorld.coralKingdom => MusicTrack.play,
    GameWorld.careCenter => MusicTrack.care,
    GameWorld.treasureIsland => MusicTrack.treasure,
    GameWorld.funPark => MusicTrack.race,
    GameWorld.ahtoTown => MusicTrack.menu,
  };
}

/// Alt ağaç görünür olduğu sürece [track] çalar; kapanınca bir önceki ekranın
/// müziğine döner. İsteğe bağlı [voice] ekran açılınca bir kez okunur.
class SectionAudio extends StatefulWidget {
  const SectionAudio({
    super.key,
    required this.track,
    this.voice,
    required this.child,
  });

  final MusicTrack track;
  final String? voice;
  final Widget child;

  @override
  State<SectionAudio> createState() => _SectionAudioState();
}

class _SectionAudioState extends State<SectionAudio> {
  late Object _token;

  @override
  void initState() {
    super.initState();
    _token = AudioService.instance.enter(widget.track);
    final voice = widget.voice;
    if (voice != null) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) AudioService.instance.say(voice);
      });
    }
  }

  @override
  void dispose() {
    AudioService.instance.release(_token);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Okuma bilmeyen çocuk için "tekrar dinle" düğmesi.
class ListenButton extends StatelessWidget {
  const ListenButton({super.key, required this.text, this.size = 58});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tekrar dinle',
      child: GestureDetector(
        key: const Key('listen_button'),
        onTap: () {
          AudioService.instance.play(Sfx.tap);
          AudioService.instance.say(text);
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD166),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.volume_up_rounded,
            color: const Color(0xFF7A4A00),
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}

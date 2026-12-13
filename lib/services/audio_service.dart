import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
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
  giggle,
  cheer,
  boing,
  chirp,
  tada,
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
}

/// Flame Audio ile müzik ve efektler. Uygulamada konuşma / metin okuma
/// yoktur; yönlendirme görsel ve konuşmasız seslerle yapılır.
class DeviceAudioBackend implements AudioBackend {
  // Müzik ve efektler birbirini kesmesin: hiçbir çalar Android ses odağını
  // tek başına istemez, hepsi birlikte karışır. Genel bağlam her efekt için
  // açılan yeni çalarlara, ayrı ayar ise önceden oluşturulmuş müzik çalarına
  // uygulanır. AudioService uygulama yaşam döngüsünü kendisi yönettiği için
  // Bgm'in ayrı yaşam döngüsü gözlemcisi kurulmaz.
  static final _mixContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();
  late final Future<void> _audioContext = () async {
    try {
      await AudioPlayer.global.setAudioContext(_mixContext);
      await FlameAudio.bgm.audioPlayer.setAudioContext(_mixContext);
    } catch (error) {
      debugPrint('Ses bağlamı ayarlanamadı: $error');
    }
  }();

  @override
  Future<void> preload(List<String> files) async {
    try {
      await FlameAudio.audioCache.loadAll(files);
    } catch (_) {}
  }

  @override
  Future<void> playMusic(String file, double volume) async {
    try {
      await _audioContext;
      await FlameAudio.bgm.play(file, volume: volume);
    } catch (error) {
      debugPrint('Arka plan müziği oynatılamadı ($file): $error');
    }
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
      await _audioContext;
      await FlameAudio.play(file, volume: volume);
    } catch (_) {}
  }
}

/// Müzik yığını ve efektler. Ayarlar [ProgressService]
/// içinden okunur; uygulama arka plana geçince her şey durur.
class AudioService with WidgetsBindingObserver {
  AudioService._();

  static final AudioService instance = AudioService._();

  AudioBackend _backend = const SilentAudioBackend();
  ProgressService? _settings;
  final List<(Object, String)> _stack = [];
  String? _playing;
  bool _foreground = true;
  final Map<Sfx, DateTime> _lastSfx = {};

  static const musicVolume = 0.32;
  static const sfxVolume = 0.85;

  bool get musicOn => _settings?.musicEnabled ?? true;
  bool get effectsOn => _settings?.effectsEnabled ?? true;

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
  Object enter(MusicTrack track) => enterFile('music/${track.name}.ogg');

  /// Belirli bir müzik dosyasını (ör. oyuna özel parça) yığına ekler.
  Object enterFile(String file) {
    final token = Object();
    _stack.add((token, file));
    _sync();
    return token;
  }

  void release(Object token) {
    _stack.removeWhere((e) => identical(e.$1, token));
    _sync();
  }

  void _onSettings() {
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
      unawaited(_backend.playMusic(want, musicVolume));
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final fg = state == AppLifecycleState.resumed;
    if (fg == _foreground) return;
    _foreground = fg;
    if (!fg) {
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

/// Bir oyunun kendine özgü müzik dosyası.
String gameMusicFile(String gameId) => 'music/game_$gameId.ogg';

/// Alt ağaç görünür olduğu sürece [track] (ya da [file]) çalar; kapanınca bir
/// önceki ekranın müziğine döner.
class SectionAudio extends StatefulWidget {
  const SectionAudio({super.key, this.track, this.file, required this.child})
    : assert(track != null || file != null);

  final MusicTrack? track;
  final String? file;
  final Widget child;

  @override
  State<SectionAudio> createState() => _SectionAudioState();
}

class _SectionAudioState extends State<SectionAudio> {
  late Object _token;

  @override
  void initState() {
    super.initState();
    final file = widget.file;
    _token = file != null
        ? AudioService.instance.enterFile(file)
        : AudioService.instance.enter(widget.track!);
  }

  @override
  void dispose() {
    AudioService.instance.release(_token);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

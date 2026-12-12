import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cihazdaki ses tercihleri. Oyun ilerlemesi, altın ve envanter
/// [SaveStore] üzerinden tutulur.
class ProgressService extends ChangeNotifier {
  ProgressService._(this._preferences) {
    musicEnabled = _preferences.getBool(_musicKey) ?? true;
    effectsEnabled = _preferences.getBool(_effectsKey) ?? true;
    voiceEnabled = _preferences.getBool(_voiceKey) ?? true;
  }

  static const _musicKey = 'music_enabled';
  static const _effectsKey = 'effects_enabled';
  static const _voiceKey = 'voice_enabled';

  final SharedPreferences _preferences;
  late bool musicEnabled;
  late bool effectsEnabled;
  late bool voiceEnabled;

  static Future<ProgressService> load() async {
    final preferences = await SharedPreferences.getInstance();
    return ProgressService._(preferences);
  }

  Future<void> setMusicEnabled(bool value) async {
    musicEnabled = value;
    await _preferences.setBool(_musicKey, value);
    notifyListeners();
  }

  Future<void> setEffectsEnabled(bool value) async {
    effectsEnabled = value;
    await _preferences.setBool(_effectsKey, value);
    notifyListeners();
  }

  Future<void> setVoiceEnabled(bool value) async {
    voiceEnabled = value;
    await _preferences.setBool(_voiceKey, value);
    notifyListeners();
  }
}

class ProgressScope extends InheritedNotifier<ProgressService> {
  const ProgressScope({
    super.key,
    required ProgressService notifier,
    required super.child,
  }) : super(notifier: notifier);

  static ProgressService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProgressScope>();
    assert(scope != null, 'ProgressScope bulunamadı.');
    return scope!.notifier!;
  }
}

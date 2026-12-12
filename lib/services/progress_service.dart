import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressService extends ChangeNotifier {
  ProgressService._(this._preferences) {
    _unlockedRegion = _preferences.getInt(_unlockedKey) ?? 1;
    _completed = (_preferences.getStringList(_completedKey) ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    musicEnabled = _preferences.getBool(_musicKey) ?? true;
    effectsEnabled = _preferences.getBool(_effectsKey) ?? true;
    final rawDecorations = _preferences.getString(_decorationsKey);
    if (rawDecorations != null) {
      final decoded = jsonDecode(rawDecorations) as Map<String, dynamic>;
      decorations = decoded.map(
        (key, value) => MapEntry(
          key,
          Offset((value[0] as num).toDouble(), (value[1] as num).toDouble()),
        ),
      );
    }
  }

  static const _unlockedKey = 'unlocked_region';
  static const _completedKey = 'completed_regions';
  static const _musicKey = 'music_enabled';
  static const _effectsKey = 'effects_enabled';
  static const _decorationsKey = 'home_decorations';

  final SharedPreferences _preferences;
  late int _unlockedRegion;
  late Set<int> _completed;
  late bool musicEnabled;
  late bool effectsEnabled;
  Map<String, Offset> decorations = {};

  static Future<ProgressService> load() async {
    final preferences = await SharedPreferences.getInstance();
    return ProgressService._(preferences);
  }

  int get unlockedRegion => _unlockedRegion;
  Set<int> get completedRegions => Set.unmodifiable(_completed);
  int get treasureCount => _completed.length * 3;

  bool isUnlocked(int region) => region <= _unlockedRegion;
  bool isCompleted(int region) => _completed.contains(region);

  Future<void> completeRegion(int region) async {
    final changed = _completed.add(region);
    if (region < 8 && _unlockedRegion <= region) {
      _unlockedRegion = region + 1;
      await _preferences.setInt(_unlockedKey, _unlockedRegion);
    }
    if (changed) {
      await _preferences.setStringList(
        _completedKey,
        _completed.map((value) => '$value').toList()..sort(),
      );
      notifyListeners();
    }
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

  Future<void> moveDecoration(String id, Offset normalizedPosition) async {
    decorations[id] = normalizedPosition;
    final encoded = decorations.map(
      (key, value) => MapEntry(key, [value.dx, value.dy]),
    );
    await _preferences.setString(_decorationsKey, jsonEncode(encoded));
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

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keys of the user's settings, shared by every backend.
abstract final class SettingKeys {
  static const language = 'language';
  static const theme = 'theme';
  static const onlineVoice = 'online_voice';
  static const voiceEnabled = 'voice_enabled';
  static const categoriesYear = 'categories_year';
  static const matchDefaults = 'settings';

  static const all = [language, theme, onlineVoice, voiceEnabled, categoriesYear, matchDefaults];
}

/// Everything the app stores, as plain JSON, before it is turned into models.
class StoreData {
  StoreData({this.club, this.legacyTeam, this.settings = const {}, this.matches = const []});

  final Map<String, dynamic>? club;

  /// Single-team format of the first version.
  final Map<String, dynamic>? legacyTeam;

  final Map<String, dynamic> settings;
  final List<Map<String, dynamic>> matches;
}

/// Where [AppStore] keeps its data. Saves return at once and finish in the background.
abstract class StoreBackend {
  Future<StoreData> load();
  void saveClub(Map<String, dynamic> club);
  void saveMatch(String id, Map<String, dynamic> match);
  void deleteMatch(String id);

  /// A null [value] removes the setting.
  void saveSetting(String key, Object? value);
}

/// Keeps everything in SharedPreferences on this device.
class PrefsBackend implements StoreBackend {
  PrefsBackend._(this._prefs);

  static Future<PrefsBackend> open() async =>
      PrefsBackend._(await SharedPreferences.getInstance());

  static const _kClub = 'club';
  static const _kLegacyTeam = 'team';
  static const _kMatchIds = 'match_ids';
  static const _kMatchPrefix = 'match_';

  final SharedPreferences _prefs;

  /// Includes matches that fail to load, so their data isn't lost.
  late final List<String> _ids = [...?_prefs.getStringList(_kMatchIds)];

  bool get hasData => _prefs.getKeys().isNotEmpty;

  Future<void> clear() => _prefs.clear();

  Map<String, dynamic>? _json(String key) {
    final raw = _prefs.getString(key);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Future<StoreData> load() async {
    final matches = <Map<String, dynamic>>[];
    for (final id in _ids) {
      try {
        if (_json('$_kMatchPrefix$id') case final m?) matches.add(m);
      } catch (e) {
        debugPrint('Could not read match $id: $e');
      }
    }
    return StoreData(
      club: _json(_kClub),
      legacyTeam: _json(_kLegacyTeam),
      settings: {
        for (final key in SettingKeys.all)
          if (_prefs.get(key) != null)
            key: key == SettingKeys.matchDefaults ? _json(key) : _prefs.get(key),
      },
      matches: matches,
    );
  }

  @override
  void saveClub(Map<String, dynamic> club) =>
      unawaited(_prefs.setString(_kClub, jsonEncode(club)));

  @override
  void saveMatch(String id, Map<String, dynamic> match) {
    unawaited(_prefs.setString('$_kMatchPrefix$id', jsonEncode(match)));
    if (!_ids.contains(id)) {
      _ids.insert(0, id);
      unawaited(_prefs.setStringList(_kMatchIds, _ids));
    }
  }

  @override
  void deleteMatch(String id) {
    _ids.remove(id);
    unawaited(_prefs.setStringList(_kMatchIds, _ids));
    unawaited(_prefs.remove('$_kMatchPrefix$id'));
  }

  @override
  void saveSetting(String key, Object? value) {
    unawaited(switch (value) {
      null => _prefs.remove(key),
      String v => _prefs.setString(key, v),
      int v => _prefs.setInt(key, v),
      bool v => _prefs.setBool(key, v),
      _ => _prefs.setString(key, jsonEncode(value)),
    });
  }
}

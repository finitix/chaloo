import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../mock_data/mock_data.dart';
import '../models/models.dart';

abstract class PrefsRepository {
  List<SavedPlace> get savedPlaces;
  List<RecentDestination> get recentDestinations;
  Future<void> saveSavedPlace(SavedPlace place);
  Future<void> removeSavedPlace(String id);
  Future<void> addRecentDestination(RecentDestination destination);
  bool getFlag(String key, {bool fallback = true});
  Future<void> setFlag(String key, bool value);
  String getPreference(String key, String fallback);
  Future<void> setPreference(String key, String value);
  Future<void> clearAll();
}

class SharedPrefsRepository implements PrefsRepository {
  static const String _savedKey = 'chaloo.saved_places';
  static const String _recentKey = 'chaloo.recent_destinations';

  final SharedPreferences _prefs;
  final List<SavedPlace> _savedPlaces = [];
  final List<RecentDestination> _recent = [];

  SharedPrefsRepository(this._prefs) {
    _load();
  }

  void _load() {
    try {
      final savedRaw = _prefs.getString(_savedKey);
      if (savedRaw != null) {
        final list = jsonDecode(savedRaw) as List<dynamic>;
        _savedPlaces
          ..clear()
          ..addAll(list.map(
            (e) => SavedPlace.fromJson(e as Map<String, dynamic>),
          ));
      }
    } catch (_) {
      _savedPlaces.clear();
    }

    try {
      final recentRaw = _prefs.getString(_recentKey);
      if (recentRaw != null) {
        final list = jsonDecode(recentRaw) as List<dynamic>;
        _recent
          ..clear()
          ..addAll(list.map(
            (e) => RecentDestination.fromJson(e as Map<String, dynamic>),
          ));
      }
      if (_recent.isEmpty) {
        _recent.addAll(MockData.recentDestinations());
      }
    } catch (_) {
      _recent
        ..clear()
        ..addAll(MockData.recentDestinations());
    }
  }

  @override
  List<SavedPlace> get savedPlaces => List.unmodifiable(_savedPlaces);

  @override
  List<RecentDestination> get recentDestinations =>
      List.unmodifiable(_recent);

  Future<void> _persistSaved() async {
    await _prefs.setString(
      _savedKey,
      jsonEncode(_savedPlaces.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistRecent() async {
    await _prefs.setString(
      _recentKey,
      jsonEncode(_recent.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<void> saveSavedPlace(SavedPlace place) async {
    _savedPlaces.removeWhere((p) => p.id == place.id);
    _savedPlaces.insert(0, place);
    await _persistSaved();
  }

  @override
  Future<void> removeSavedPlace(String id) async {
    _savedPlaces.removeWhere((p) => p.id == id);
    await _persistSaved();
  }

  @override
  Future<void> addRecentDestination(RecentDestination destination) async {
    _recent.removeWhere(
      (r) => r.name == destination.name && r.address == destination.address,
    );
    _recent.insert(0, destination);
    if (_recent.length > 6) _recent.removeRange(6, _recent.length);
    await _persistRecent();
  }

  @override
  bool getFlag(String key, {bool fallback = true}) =>
      _prefs.getBool('chaloo.flag.$key') ?? fallback;

  @override
  Future<void> setFlag(String key, bool value) async {
    await _prefs.setBool('chaloo.flag.$key', value);
  }

  @override
  String getPreference(String key, String fallback) =>
      _prefs.getString('chaloo.pref.$key') ?? fallback;

  @override
  Future<void> setPreference(String key, String value) async {
    await _prefs.setString('chaloo.pref.$key', value);
  }

  @override
  Future<void> clearAll() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('chaloo.flag.') ||
          key.startsWith('chaloo.pref.') ||
          key == _savedKey ||
          key == _recentKey) {
        await _prefs.remove(key);
      }
    }
    _savedPlaces.clear();
    _recent
      ..clear()
      ..addAll(MockData.recentDestinations());
  }
}

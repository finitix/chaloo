import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../mock_data/mock_data.dart';
import '../models/models.dart';

abstract class AuthRepository {
  Future<void> init();
  AuthStatus get status;
  String? get sessionPhone;
  UserProfile? get currentProfile;
  bool isUsernameTaken(String username, {String? excludePhone});
  Future<bool> beginSession(String phone);
  Future<void> saveProfile(UserProfile profile);
  Future<void> logout();
  Future<void> reset();
}

/// Local profile cache.
///
/// Sign-in is verified by phone.email before [beginSession] is called, and the
/// profile is mirrored to Supabase by [SessionController]. This cache keeps the
/// app usable when the network is unavailable; it is never used to bypass OTP.
class MockAuthRepository implements AuthRepository {
  static const String _profilesKey = 'chaloo.profiles';
  static const String _sessionKey = 'chaloo.session';

  final SharedPreferences _prefs;
  final Map<String, UserProfile> _profiles = {};

  String? _sessionPhone;
  AuthStatus _status = AuthStatus.loggedOut;

  MockAuthRepository(this._prefs);

  @override
  Future<void> init() async {
    final raw = _prefs.getString(_profilesKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _profiles[entry.key] =
              UserProfile.fromJson(entry.value as Map<String, dynamic>);
        }
      } catch (_) {
        _profiles.clear();
      }
    }
    _sessionPhone = _prefs.getString(_sessionKey);
    if (_sessionPhone == null) {
      _status = AuthStatus.loggedOut;
    } else if (_profiles.containsKey(_sessionPhone)) {
      _status = AuthStatus.ready;
    } else {
      _status = AuthStatus.needsProfile;
    }
  }

  @override
  AuthStatus get status => _status;

  @override
  String? get sessionPhone => _sessionPhone;

  @override
  UserProfile? get currentProfile =>
      _sessionPhone == null ? null : _profiles[_sessionPhone];

  @override
  bool isUsernameTaken(String username, {String? excludePhone}) {
    final normalized = username.trim().toLowerCase();
    if (MockData.takenUsernames.contains(normalized)) return true;
    for (final entry in _profiles.entries) {
      if (entry.key == excludePhone) continue;
      if (entry.value.username.toLowerCase() == normalized) return true;
    }
    return false;
  }

  @override
  Future<bool> beginSession(String phone) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    _sessionPhone = normalized;
    await _prefs.setString(_sessionKey, normalized);
    final exists = _profiles.containsKey(normalized);
    _status = exists ? AuthStatus.ready : AuthStatus.needsProfile;
    return exists;
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profiles[profile.phone] = profile;
    _sessionPhone = profile.phone;
    _status = AuthStatus.ready;
    await _prefs.setString(_profilesKey, jsonEncode({
      for (final entry in _profiles.entries) entry.key: entry.value.toJson(),
    }));
    await _prefs.setString(_sessionKey, profile.phone);
  }

  @override
  Future<void> logout() async {
    _sessionPhone = null;
    _status = AuthStatus.loggedOut;
    await _prefs.remove(_sessionKey);
  }

  @override
  Future<void> reset() async {
    _profiles.clear();
    _sessionPhone = null;
    _status = AuthStatus.loggedOut;
    await _prefs.remove(_profilesKey);
    await _prefs.remove(_sessionKey);
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/models/models.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/prefs_repository.dart';
import '../services/supabase_service.dart';

class PhoneSignInResult {
  final bool signedIn;
  final bool cloudSynced;
  final String? error;

  const PhoneSignInResult({
    required this.signedIn,
    required this.cloudSynced,
    this.error,
  });
}

class ProfileSaveResult {
  final bool cloudSaved;
  final bool usernameTaken;
  final String message;

  const ProfileSaveResult({
    required this.cloudSaved,
    required this.message,
    this.usernameTaken = false,
  });
}

class SessionController extends ChangeNotifier {
  static const String demoPhone = '9000000000';
  static const String demoUsername = 'demo_traveller';

  final AuthRepository _auth;
  final PrefsRepository _prefs;

  bool _cloudSynced = false;
  String? _lastCloudError;

  SessionController({required AuthRepository auth, required PrefsRepository prefs})
      : _auth = auth,
        _prefs = prefs;

  AuthStatus get status => _auth.status;
  UserProfile? get profile => _auth.currentProfile;
  String? get pendingPhone => _auth.sessionPhone;
  bool get isLoggedIn => status == AuthStatus.ready;
  bool get needsProfile => status == AuthStatus.needsProfile;
  bool get cloudSynced => _cloudSynced;
  String? get lastCloudError => _lastCloudError;

  /// A locally stored profile for checking the app without OTP. It is never
  /// written to Supabase and is clearly separate from a verified sign-in.
  bool get isDemoSession => _auth.sessionPhone == demoPhone;

  Future<void> init() async {
    await _auth.init();
    unawaited(_syncExistingSession());
  }

  Future<void> _syncExistingSession() async {
    final phone = _auth.sessionPhone;
    if (phone == null || phone == demoPhone || !SupabaseService.isReady) return;
    try {
      final remote = await SupabaseService.fetchProfile(phone).timeout(
        const Duration(seconds: 10),
      );
      if (remote == null) {
        _cloudSynced = true;
        notifyListeners();
        return;
      }
      await _auth.saveProfile(remote);
      _cloudSynced = true;
      _lastCloudError = null;
      notifyListeners();
    } catch (error) {
      _cloudSynced = false;
      _lastCloudError = SupabaseService.friendlyError(error);
      notifyListeners();
    }
  }

  /// Called only after phone.email has confirmed ownership of [phone].
  Future<PhoneSignInResult> signInWithVerifiedPhone(String phone) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    String? cloudError;

    if (SupabaseService.isReady) {
      try {
        final remote = await SupabaseService.fetchProfile(normalized).timeout(
          const Duration(seconds: 12),
        );
        if (remote != null) {
          await _auth.saveProfile(remote);
          _cloudSynced = true;
          _lastCloudError = null;
          notifyListeners();
          return const PhoneSignInResult(
            signedIn: true,
            cloudSynced: true,
          );
        }
        _cloudSynced = true;
        _lastCloudError = null;
      } catch (error) {
        cloudError = SupabaseService.friendlyError(error);
        _cloudSynced = false;
        _lastCloudError = cloudError;
      }
    }

    final existedLocally = await _auth.beginSession(normalized);
    notifyListeners();
    return PhoneSignInResult(
      signedIn: existedLocally,
      cloudSynced: _cloudSynced,
      error: cloudError,
    );
  }

  /// Seeds a local-only profile so the inner app can be checked without OTP.
  ///
  /// Login itself is untouched: this bypasses phone.email only for a clearly
  /// labelled demo account and never writes to Supabase.
  Future<void> startDemoSession() async {
    if (isDemoSession && _auth.currentProfile != null) {
      notifyListeners();
      return;
    }
    await _auth.saveProfile(
      UserProfile(
        phone: demoPhone,
        fullName: 'Demo Traveller',
        username: demoUsername,
        gender: Gender.preferNotToSay,
        dateOfBirth: DateTime(1996, 6, 15),
        idType: IdType.aadhaar,
        idSubmitted: true,
        selfieSubmitted: true,
        createdAt: DateTime.now(),
        bio: 'Local demo profile — not a verified account.',
        avatarSeed: 2,
      ),
    );
    _cloudSynced = false;
    _lastCloudError = null;
    notifyListeners();
  }

  bool isUsernameAvailable(String username) {
    return !_auth.isUsernameTaken(
      username,
      excludePhone: profile?.phone,
    );
  }

  /// Checks the cloud table too, falling back to the local check offline.
  Future<bool> isUsernameAvailableCloud(String username) async {
    if (!SupabaseService.isReady) return isUsernameAvailable(username);
    try {
      return await SupabaseService.usernameAvailable(username).timeout(
        const Duration(seconds: 8),
      );
    } catch (_) {
      return isUsernameAvailable(username);
    }
  }

  Future<ProfileSaveResult> createProfile({
    required String fullName,
    required String username,
    required Gender gender,
    required DateTime dateOfBirth,
    required IdType idType,
    required bool idSubmitted,
    required bool selfieSubmitted,
    String bio = '',
    Uint8List? idDocument,
    Uint8List? selfie,
  }) async {
    final phone = _auth.sessionPhone;
    if (phone == null) {
      throw StateError('No active phone session');
    }
    final normalisedName = fullName.trim();
    final profile = UserProfile(
      phone: phone,
      fullName: normalisedName,
      username: username.trim().toLowerCase(),
      gender: gender,
      dateOfBirth: dateOfBirth,
      idType: idType,
      idSubmitted: idSubmitted,
      selfieSubmitted: selfieSubmitted,
      createdAt: DateTime.now(),
      bio: bio.trim(),
      avatarSeed: normalisedName.hashCode.abs() % 6,
    );

    CloudWriteResult? cloud;
    if (SupabaseService.isReady) {
      cloud = await SupabaseService.saveProfile(
        profile,
        idDocument: idDocument,
        selfie: selfie,
      );
      if (cloud.usernameTaken) {
        _cloudSynced = false;
        _lastCloudError = cloud.error;
        notifyListeners();
        return ProfileSaveResult(
          cloudSaved: false,
          usernameTaken: true,
          message: cloud.error ?? 'That username is already taken.',
        );
      }
    }

    await _auth.saveProfile(profile);
    _cloudSynced = cloud?.saved ?? false;
    _lastCloudError = cloud?.error ?? cloud?.warning;
    notifyListeners();

    if (cloud == null) {
      return const ProfileSaveResult(
        cloudSaved: false,
        message:
            'Profile saved on this device. Cloud storage is not configured in this build.',
      );
    }
    if (cloud.saved) {
      return ProfileSaveResult(
        cloudSaved: true,
        message: cloud.warning == null
            ? 'Profile saved to Chaloo cloud.'
            : 'Profile saved. ${cloud.warning}',
      );
    }
    return ProfileSaveResult(
      cloudSaved: false,
      message:
          'Profile saved on this device, but cloud sync failed. ${cloud.error ?? ''}',
    );
  }

  Future<ProfileSaveResult> updateProfile({
    required String fullName,
    required String username,
    required Gender gender,
    required DateTime dateOfBirth,
    required IdType idType,
    required String bio,
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) async {
    final current = _auth.currentProfile;
    if (current == null) {
      return const ProfileSaveResult(
        cloudSaved: false,
        message: 'No profile is loaded.',
      );
    }
    final updated = current.copyWith(
      fullName: fullName.trim(),
      username: username.trim().toLowerCase(),
      gender: gender,
      dateOfBirth: dateOfBirth,
      idType: idType,
      bio: bio.trim(),
      emergencyContactName: emergencyContactName.trim(),
      emergencyContactPhone: emergencyContactPhone.trim(),
    );

    CloudWriteResult? cloud;
    if (SupabaseService.isReady && !isDemoSession) {
      cloud = await SupabaseService.saveProfile(updated);
      if (cloud.usernameTaken) {
        return ProfileSaveResult(
          cloudSaved: false,
          usernameTaken: true,
          message: cloud.error ?? 'That username is already taken.',
        );
      }
    }

    await _auth.saveProfile(updated);
    _cloudSynced = cloud?.saved ?? false;
    _lastCloudError = cloud?.error ?? cloud?.warning;
    notifyListeners();

    if (isDemoSession) {
      return const ProfileSaveResult(
        cloudSaved: false,
        message: 'Demo profile updated on this device. Nothing was uploaded.',
      );
    }
    if (cloud == null) {
      return const ProfileSaveResult(
        cloudSaved: false,
        message: 'Profile updated on this device. Cloud sync is not configured.',
      );
    }
    if (cloud.saved) {
      return const ProfileSaveResult(
        cloudSaved: true,
        message: 'Profile updated and synced to Chaloo cloud.',
      );
    }
    return ProfileSaveResult(
      cloudSaved: false,
      message:
          'Profile updated on this device, but cloud sync failed. ${cloud.error ?? ''}',
    );
  }

  Future<void> logout() async {
    await _auth.logout();
    notifyListeners();
  }

  Future<void> resetDemoAccount() async {
    await _auth.reset();
    await _prefs.clearAll();
    _cloudSynced = false;
    _lastCloudError = null;
    notifyListeners();
  }

  // Saved places -------------------------------------------------------------
  List<SavedPlace> get savedPlaces => _prefs.savedPlaces;

  Future<void> savePlace({
    required String label,
    required String address,
    required LatLng point,
    String kind = 'other',
  }) async {
    await _prefs.saveSavedPlace(
      SavedPlace(
        id: 'place-${DateTime.now().microsecondsSinceEpoch}',
        label: label,
        address: address,
        point: point,
        kind: kind,
      ),
    );
    notifyListeners();
  }

  Future<void> removePlace(String id) async {
    await _prefs.removeSavedPlace(id);
    notifyListeners();
  }

  // Recent destinations ------------------------------------------------------
  List<RecentDestination> get recentDestinations => _prefs.recentDestinations;

  Future<void> addRecentDestination(PlaceSuggestion place) async {
    await _prefs.addRecentDestination(
      RecentDestination(
        name: place.name,
        address: place.address,
        point: place.point,
        usedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // Preferences --------------------------------------------------------------
  bool get notificationsEnabled => _prefs.getFlag('notifications');
  bool get communityAlerts => _prefs.getFlag('community_alerts');
  bool get nearbyAlerts => _prefs.getFlag('nearby_alerts');
  bool get locationSharing => _prefs.getFlag('location_sharing');
  String get preferredPaymentMethod =>
      _prefs.getPreference('payment_method', 'upi');

  Future<void> setNotificationsEnabled(bool value) async {
    await _prefs.setFlag('notifications', value);
    notifyListeners();
  }

  Future<void> setCommunityAlerts(bool value) async {
    await _prefs.setFlag('community_alerts', value);
    notifyListeners();
  }

  Future<void> setNearbyAlerts(bool value) async {
    await _prefs.setFlag('nearby_alerts', value);
    notifyListeners();
  }

  Future<void> setLocationSharing(bool value) async {
    await _prefs.setFlag('location_sharing', value);
    notifyListeners();
  }

  Future<void> setPreferredPaymentMethod(String method) async {
    await _prefs.setPreference('payment_method', method);
    notifyListeners();
  }
}

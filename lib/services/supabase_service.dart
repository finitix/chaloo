import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/backend_config.dart';
import '../data/models/user_profile.dart';

class CloudWriteResult {
  final bool saved;
  final String? warning;
  final String? error;
  final bool usernameTaken;

  const CloudWriteResult({
    required this.saved,
    this.warning,
    this.error,
    this.usernameTaken = false,
  });

  const CloudWriteResult.failure(String message, {this.usernameTaken = false})
      : saved = false,
        warning = null,
        error = message;
}

/// Thin wrapper around Supabase. Profiles are read and written through
/// SECURITY DEFINER RPCs so the table itself is never exposed to the anon key.
abstract final class SupabaseService {
  static bool _ready = false;

  static bool get isReady => _ready;

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      publishableKey: BackendConfig.supabasePublishableKey,
    );
    _ready = true;
  }

  static String friendlyError(Object error) {
    if (error is PostgrestException) {
      if (error.code == 'PGRST205') {
        return 'Cloud table missing. Run both SQL files in supabase/migrations (001 and 002) in Supabase.';
      }
      if (error.code == 'PGRST202') {
        return 'Cloud functions missing. Run both SQL files in supabase/migrations (001 and 002) in Supabase.';
      }
      final message = error.message.toLowerCase();
      if (message.contains('request_not_found') ||
          message.contains('buddy_not_found') ||
          message.contains('traveller_not_found') ||
          message.contains('conversation_not_found')) {
        return 'That post is no longer available. Pull to refresh.';
      }
      if (message.contains('own_request') || message.contains('own_profile')) {
        return 'This post belongs to you.';
      }
      if (message.contains('request_closed')) {
        return 'This post is already matched or closed.';
      }
      if (message.contains('conversation_blocked')) {
        return 'Unblock this conversation before sending messages.';
      }
      if (message.contains('not_a_member')) {
        return 'You are not a member of this conversation.';
      }
      if (message.contains('empty_message')) {
        return 'Type a message first.';
      }
      if (message.contains('invalid_amount')) {
        return 'Enter an amount between ₹100 and ₹5,000.';
      }
      if (message.contains('not_owner')) {
        return 'Only the person who created this post can change it.';
      }
      if (error.code == '23505' || error.message.contains('username_taken')) {
        return 'That username is already taken.';
      }
      if (error.code == '22023') {
        return 'Some profile details are not valid. Please review them.';
      }
      return error.message;
    }
    if (error is StorageException) {
      return error.message.isEmpty
          ? 'Could not upload the document to private storage.'
          : error.message;
    }
    if (error is AuthException) {
      return error.message;
    }
    return 'Could not reach Supabase. Check your connection and try again.';
  }

  /// Hashed folder name so raw phone numbers never appear in storage paths.
  static String folderFor(String phone) {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  static String kycPath(String phone, String fileName) =>
      '${folderFor(phone)}/$fileName';

  static Future<UserProfile?> fetchProfile(String phone) async {
    final result = await _client.rpc(
      'chaloo_get_profile',
      params: {'p_phone': phone},
    );
    final row = _asRow(result);
    if (row == null) return null;
    return _profileFromRow(row, phone: phone);
  }

  static Future<bool> usernameAvailable(String username) async {
    final result = await _client.rpc(
      'chaloo_username_available',
      params: {'p_username': username.trim().toLowerCase()},
    );
    return result == true;
  }

  static Future<CloudWriteResult> saveProfile(
    UserProfile profile, {
    Uint8List? idDocument,
    Uint8List? selfie,
  }) async {
    String? idPath;
    String? selfiePath;
    String? uploadWarning;

    if (idDocument != null) {
      try {
        idPath = kycPath(profile.phone, 'id.jpg');
        await _upload(idPath, idDocument);
      } catch (error) {
        uploadWarning = 'ID document upload failed: ${friendlyError(error)}';
      }
    }
    if (selfie != null) {
      try {
        selfiePath = kycPath(profile.phone, 'selfie.jpg');
        await _upload(selfiePath, selfie);
      } catch (error) {
        uploadWarning = [
          if (uploadWarning != null) uploadWarning,
          'Selfie upload failed: ${friendlyError(error)}',
        ].join(' ');
      }
    }

    try {
      await _client.rpc(
        'chaloo_upsert_profile',
        params: {
          'p_phone': profile.phone,
          'p_full_name': profile.fullName,
          'p_username': profile.username,
          'p_gender': profile.gender.name,
          'p_date_of_birth':
              profile.dateOfBirth.toIso8601String().split('T').first,
          'p_id_type': profile.idType.name,
          'p_id_submitted': idPath != null || profile.idSubmitted,
          'p_selfie_submitted': selfiePath != null || profile.selfieSubmitted,
          'p_bio': profile.bio,
          'p_avatar_seed': profile.avatarSeed,
          'p_emergency_contact_name': profile.emergencyContactName,
          'p_emergency_contact_phone': profile.emergencyContactPhone,
          'p_id_document_path': idPath,
          'p_selfie_path': selfiePath,
        },
      );
      return CloudWriteResult(saved: true, warning: uploadWarning);
    } catch (error) {
      final message = friendlyError(error);
      return CloudWriteResult.failure(
        message,
        usernameTaken: message.toLowerCase().contains('username'),
      );
    }
  }

  static Future<void> _upload(String path, Uint8List bytes) async {
    await _client.storage.from(BackendConfig.kycBucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
  }

  static Map<String, dynamic>? _asRow(dynamic result) {
    if (result is Map<String, dynamic>) return result;
    if (result is Map) return Map<String, dynamic>.from(result);
    if (result is List && result.isNotEmpty) {
      final first = result.first;
      if (first is Map) return Map<String, dynamic>.from(first);
    }
    return null;
  }

  static UserProfile _profileFromRow(
    Map<String, dynamic> row, {
    required String phone,
  }) {
    return UserProfile(
      phone: phone,
      fullName: row['full_name'] as String? ?? '',
      username: row['username'] as String? ?? '',
      gender: GenderX.fromName(row['gender'] as String?),
      dateOfBirth: DateTime.tryParse(
            (row['date_of_birth'] as String? ?? '').split('T').first,
          ) ??
          DateTime(2000),
      idType: IdTypeX.fromName(row['id_type'] as String?),
      idSubmitted: row['id_submitted'] as bool? ?? false,
      selfieSubmitted: row['selfie_submitted'] as bool? ?? false,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      bio: row['bio'] as String? ?? '',
      avatarSeed: (row['avatar_seed'] as num?)?.toInt() ?? 0,
      emergencyContactName: row['emergency_contact_name'] as String? ?? '',
      emergencyContactPhone: row['emergency_contact_phone'] as String? ?? '',
    );
  }
}

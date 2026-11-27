import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models/models.dart';
import 'supabase_service.dart';

/// Everything the community features need for one refresh, fetched in a single
/// round of parallel RPC calls.
class CommunitySnapshot {
  final List<AirpoolRequest> airpool;
  final Map<String, String> airpoolConversations;
  final List<TravelBuddy> buddies;
  final TravelBuddy? myBuddyPost;
  final Map<String, String> buddyConversations;
  final List<TrainFriend> trainFriends;
  final TrainProfile? trainProfile;
  final Map<String, String> trainConversations;
  final List<ExchangeRequest> exchange;
  final List<TravelGroup> groups;
  final List<Conversation> conversations;

  const CommunitySnapshot({
    required this.airpool,
    required this.airpoolConversations,
    required this.buddies,
    required this.myBuddyPost,
    required this.buddyConversations,
    required this.trainFriends,
    required this.trainProfile,
    required this.trainConversations,
    required this.exchange,
    required this.groups,
    required this.conversations,
  });
}

/// Cloud community client. All reads and writes go through the SECURITY
/// DEFINER RPCs created by supabase/migrations/002_community_realtime.sql.
class CommunityService {
  CommunityService({
    required this.userRef,
    required this.displayName,
    required this.avatarSeed,
  });

  final String userRef;
  final String displayName;
  final int avatarSeed;

  static bool get isAvailable => SupabaseService.isReady;

  /// Stable pseudonymous identity derived from the verified phone number.
  /// Raw phone numbers never reach the community tables.
  static String refFor(String phone) {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  SupabaseClient get _client => Supabase.instance.client;

  RealtimeChannel? _channel;

  Future<CommunitySnapshot> fetchAll() async {
    final results = await Future.wait<dynamic>([
      _client.rpc('chaloo_airpool_list', params: {'p_user_ref': userRef}),
      _client.rpc('chaloo_buddies_list', params: {'p_user_ref': userRef}),
      _client.rpc('chaloo_train_list', params: {'p_user_ref': userRef}),
      _client.rpc('chaloo_exchange_list', params: {'p_user_ref': userRef}),
      _client.rpc('chaloo_groups_list', params: {'p_user_ref': userRef}),
      _client.rpc('chaloo_conversations_list', params: {'p_user_ref': userRef}),
    ]);

    final airpoolRows = _asList(results[0]);
    final airpool = <AirpoolRequest>[];
    final airpoolConversations = <String, String>{};
    for (final row in airpoolRows) {
      final request = _airpool(row);
      airpool.add(request);
      if (row['interest_status'] == 'connected') {
        final conversationId = row['interest_conversation_id'] as String?;
        if (conversationId != null && conversationId.isNotEmpty) {
          airpoolConversations[request.id] = conversationId;
        }
      }
    }

    final buddyJson = _asMap(results[1]) ?? const <String, dynamic>{};
    final myBuddyPost = buddyJson['me'] is Map
        ? _buddy(_asMap(buddyJson['me'])!)
        : null;
    final buddies = <TravelBuddy>[];
    final buddyConversations = <String, String>{};
    for (final row in _asList(buddyJson['buddies'])) {
      final buddy = _buddy(row);
      final conversationId = row['conversation_id'] as String?;
      if (row['connection_status'] == 'connected' &&
          conversationId != null &&
          conversationId.isNotEmpty) {
        buddyConversations[buddy.id] = conversationId;
      }
      buddies.add(
        TravelBuddy(
          id: buddy.id,
          name: buddy.name,
          age: buddy.age,
          avatarSeed: buddy.avatarSeed,
          from: buddy.from,
          to: buddy.to,
          date: buddy.date,
          time: buddy.time,
          budget: buddy.budget,
          passengers: buddy.passengers,
          interests: buddy.interests,
          intro: buddy.intro,
          compatibility: _buddyCompatibility(myBuddyPost, buddy),
          fromPoint: buddy.fromPoint,
          toPoint: buddy.toPoint,
        ),
      );
    }
    buddies.sort((a, b) => b.compatibility.compareTo(a.compatibility));

    final trainJson = _asMap(results[2]) ?? const <String, dynamic>{};
    final trainProfile = trainJson['me'] is Map
        ? _trainProfile(_asMap(trainJson['me'])!)
        : null;
    final trainFriends = <TrainFriend>[];
    final trainConversations = <String, String>{};
    for (final row in _asList(trainJson['friends'])) {
      final friend = _trainFriend(row);
      final conversationId = row['conversation_id'] as String?;
      if (row['connection_status'] == 'connected' &&
          conversationId != null &&
          conversationId.isNotEmpty) {
        trainConversations[friend.id] = conversationId;
      }
      trainFriends.add(friend);
    }

    final exchange = <ExchangeRequest>[
      for (final row in _asList(results[3])) _exchange(row),
    ];

    final groups = <TravelGroup>[
      for (final row in _asList(results[4])) _group(row),
    ];

    final conversations = <Conversation>[
      for (final row in _asList(results[5])) _conversation(row),
    ];

    return CommunitySnapshot(
      airpool: airpool,
      airpoolConversations: airpoolConversations,
      buddies: buddies,
      myBuddyPost: myBuddyPost,
      buddyConversations: buddyConversations,
      trainFriends: trainFriends,
      trainProfile: trainProfile,
      trainConversations: trainConversations,
      exchange: exchange,
      groups: groups,
      conversations: conversations,
    );
  }

  // Airpool ------------------------------------------------------------------
  Future<AirpoolRequest> createAirpool({
    required String airport,
    required String flightNumber,
    required DateTime travelDate,
    required String arrivalTime,
    required String departureCity,
    required String finalDestination,
    required String nearbyArea,
    required int passengers,
    required String luggage,
    required String preferredTime,
    required double budget,
    required String intro,
    required LatLng airportPoint,
    required LatLng destinationPoint,
  }) async {
    final result = await _client.rpc(
      'chaloo_airpool_create',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_airport': airport,
        'p_flight_number': flightNumber,
        'p_travel_date': _dateOnly(travelDate),
        'p_arrival_time': arrivalTime,
        'p_departure_city': departureCity,
        'p_final_destination': finalDestination,
        'p_nearby_area': nearbyArea,
        'p_passengers': passengers,
        'p_luggage': luggage,
        'p_preferred_time': preferredTime,
        'p_budget': budget,
        'p_intro': intro,
        'p_airport_lat': airportPoint.latitude,
        'p_airport_lng': airportPoint.longitude,
        'p_destination_lat': destinationPoint.latitude,
        'p_destination_lng': destinationPoint.longitude,
      },
    );
    return _airpool(_asMap(result) ?? const {});
  }

  Future<String> connectAirpool(String requestId) async {
    final result = await _client.rpc(
      'chaloo_airpool_connect',
      params: {
        'p_id': requestId,
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
      },
    );
    return _requiredConversationId(result);
  }

  // Travel buddies -----------------------------------------------------------
  Future<String> createBuddyPost({
    required int age,
    required String fromName,
    required String toName,
    required DateTime travelDate,
    required String timeLabel,
    required double budget,
    required int passengers,
    required List<String> interests,
    required String intro,
    required LatLng fromPoint,
    required LatLng toPoint,
  }) async {
    final result = await _client.rpc(
      'chaloo_buddy_create',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_age': age,
        'p_from_name': fromName,
        'p_to_name': toName,
        'p_travel_date': _dateOnly(travelDate),
        'p_time_label': timeLabel,
        'p_budget': budget,
        'p_passengers': passengers,
        'p_interests': interests,
        'p_intro': intro,
        'p_from_lat': fromPoint.latitude,
        'p_from_lng': fromPoint.longitude,
        'p_to_lat': toPoint.latitude,
        'p_to_lng': toPoint.longitude,
      },
    );
    final row = _asMap(result) ?? const {};
    return row['id'] as String? ?? '';
  }

  Future<String> connectBuddy(String postId) async {
    final result = await _client.rpc(
      'chaloo_buddy_connect',
      params: {
        'p_id': postId,
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
      },
    );
    return _requiredConversationId(result);
  }

  // Train friends ------------------------------------------------------------
  Future<void> saveTrainProfile({
    required int age,
    required TrainProfile profile,
  }) async {
    await _client.rpc(
      'chaloo_train_save',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_age': age,
        'p_train_number': profile.trainNumber,
        'p_train_name': profile.trainName,
        'p_journey_date': _dateOnly(profile.journeyDate),
        'p_boarding': profile.boarding,
        'p_destination': profile.destination,
        'p_coach_type': profile.coachType,
        'p_seat': profile.seat,
        'p_language': profile.language,
        'p_interests': profile.interests,
        'p_intro': profile.intro,
      },
    );
  }

  Future<String> connectTrainFriend(String friendRef) async {
    final result = await _client.rpc(
      'chaloo_train_connect',
      params: {
        'p_friend_ref': friendRef,
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
      },
    );
    return _requiredConversationId(result);
  }

  // Cash exchange ------------------------------------------------------------
  Future<ExchangeRequest> createExchange({
    required ExchangeDirection direction,
    required double amount,
    required String location,
    required LatLng point,
    required String method,
    required String availability,
    required String description,
  }) async {
    final result = await _client.rpc(
      'chaloo_exchange_create',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_direction': direction.name,
        'p_amount': amount,
        'p_location': location,
        'p_lat': point.latitude,
        'p_lng': point.longitude,
        'p_method': method,
        'p_availability': availability,
        'p_description': description,
      },
    );
    return _exchange(_asMap(result) ?? const {});
  }

  Future<String> connectExchange(String requestId) async {
    final result = await _client.rpc(
      'chaloo_exchange_connect',
      params: {
        'p_id': requestId,
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
      },
    );
    return _requiredConversationId(result);
  }

  Future<void> setExchangeStatus(String requestId, String status) async {
    await _client.rpc(
      'chaloo_exchange_set_status',
      params: {
        'p_id': requestId,
        'p_user_ref': userRef,
        'p_status': status,
      },
    );
  }

  // Groups -------------------------------------------------------------------
  Future<TravelGroup> createGroup({
    required String name,
    required GroupKind kind,
    required String source,
    required String destination,
    required LatLng sourcePoint,
    required LatLng destinationPoint,
    required DateTime travelDate,
    required String timeLabel,
    required List<GroupMember> members,
    required int avatarSeed,
  }) async {
    final others = members.where((member) => member.id != userRef).toList();
    final result = await _client.rpc(
      'chaloo_group_create',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_name': name,
        'p_kind': kind.name,
        'p_source': source,
        'p_destination': destination,
        'p_source_lat': sourcePoint.latitude,
        'p_source_lng': sourcePoint.longitude,
        'p_dest_lat': destinationPoint.latitude,
        'p_dest_lng': destinationPoint.longitude,
        'p_travel_date': _dateOnly(travelDate),
        'p_time_label': timeLabel,
        'p_member_refs': [for (final member in others) member.id],
        'p_member_names': [for (final member in others) member.name],
        'p_member_seeds': [for (final member in others) member.avatarSeed],
      },
    );
    return _group(_asMap(result) ?? const {});
  }

  // Chat ---------------------------------------------------------------------
  Future<String> openConversation({
    required String peerRef,
    required String peerName,
    required int peerSeed,
  }) async {
    final result = await _client.rpc(
      'chaloo_conversation_open',
      params: {
        'p_user_ref': userRef,
        'p_display_name': displayName,
        'p_avatar_seed': avatarSeed,
        'p_peer_ref': peerRef,
        'p_peer_name': peerName,
        'p_peer_seed': peerSeed,
      },
    );
    return _requiredConversationId(result);
  }

  Future<Conversation> loadConversation(String conversationId) async {
    final result = await _client.rpc(
      'chaloo_conversation_get',
      params: {
        'p_id': conversationId,
        'p_user_ref': userRef,
      },
    );
    final row = _asMap(result) ?? const <String, dynamic>{};
    final conversation = _conversation(row);
    conversation.messages
      ..clear()
      ..addAll([
        for (final message in _asList(row['messages'])) _message(message),
      ]);
    return conversation;
  }

  Future<void> markConversationRead(String conversationId) async {
    await _client.rpc(
      'chaloo_conversation_read',
      params: {
        'p_id': conversationId,
        'p_user_ref': userRef,
      },
    );
  }

  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  }) async {
    final result = await _client.rpc(
      'chaloo_message_send',
      params: {
        'p_id': conversationId,
        'p_user_ref': userRef,
        'p_sender': displayName,
        'p_body': body,
      },
    );
    return _message(_asMap(result) ?? const {});
  }

  Future<void> setConversationBlocked(
    String conversationId,
    bool blocked,
  ) async {
    await _client.rpc(
      'chaloo_conversation_block',
      params: {
        'p_id': conversationId,
        'p_user_ref': userRef,
        'p_blocked': blocked,
      },
    );
  }

  Future<void> report({
    required String targetType,
    required String targetRef,
    required String reason,
  }) async {
    await _client.rpc(
      'chaloo_report_create',
      params: {
        'p_user_ref': userRef,
        'p_target_type': targetType,
        'p_target_ref': targetRef,
        'p_reason': reason,
      },
    );
  }

  // Realtime -----------------------------------------------------------------
  void startRealtime(void Function() onSignal) {
    if (!SupabaseService.isReady) return;
    stopRealtime();
    _channel = _client
        .channel('chaloo-community')
        .onBroadcast(event: 'changed', callback: (_) => onSignal())
        .subscribe();
  }

  Future<void> signal({String? conversationId}) async {
    final channel = _channel;
    if (channel == null) return;
    try {
      await channel.sendBroadcastMessage(
        event: 'changed',
        payload: {
          'user_ref': userRef,
          if (conversationId != null) 'conversation_id': conversationId,
        },
      );
    } catch (_) {
      // Broadcast is only a hint. Periodic refresh still syncs the data.
    }
  }

  void stopRealtime() {
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      unawaited(channel.unsubscribe());
    }
  }

  // Parsers ------------------------------------------------------------------
  static AirpoolRequest _airpool(Map<String, dynamic> row) {
    return AirpoolRequest(
      id: _string(row['id']),
      creatorId: _string(row['user_ref']),
      creatorName: _string(row['display_name'], fallback: 'Traveller'),
      avatarSeed: _int(row['avatar_seed']),
      airport: _string(row['airport']),
      flightNumber: _string(row['flight_number']),
      travelDate: _date(row['travel_date']),
      arrivalTime: _string(row['arrival_time']),
      departureCity: _string(row['departure_city']),
      finalDestination: _string(row['final_destination']),
      nearbyArea: _string(row['nearby_area']),
      passengers: _int(row['passengers'], fallback: 1),
      luggage: _string(row['luggage']),
      preferredTime: _string(row['preferred_time']),
      budget: _double(row['budget']),
      intro: _string(row['intro']),
      airportPoint: LatLng(
        _double(row['airport_lat']),
        _double(row['airport_lng']),
      ),
      destinationPoint: LatLng(
        _double(row['destination_lat']),
        _double(row['destination_lng']),
      ),
      createdAt: _dateTime(row['created_at']),
    );
  }

  static TravelBuddy _buddy(Map<String, dynamic> row) {
    return TravelBuddy(
      id: _string(row['id']),
      name: _string(row['display_name'], fallback: 'Traveller'),
      age: _int(row['age']),
      avatarSeed: _int(row['avatar_seed']),
      from: _string(row['from_name']),
      to: _string(row['to_name']),
      date: _date(row['travel_date']),
      time: _string(row['time_label']),
      budget: _double(row['budget']),
      passengers: _int(row['passengers'], fallback: 1),
      interests: _strings(row['interests']),
      intro: _string(row['intro']),
      compatibility: 60,
      fromPoint: LatLng(_double(row['from_lat']), _double(row['from_lng'])),
      toPoint: LatLng(_double(row['to_lat']), _double(row['to_lng'])),
    );
  }

  static TrainProfile _trainProfile(Map<String, dynamic> row) {
    return TrainProfile(
      trainNumber: _string(row['train_number']),
      trainName: _string(row['train_name']),
      journeyDate: _date(row['journey_date']),
      boarding: _string(row['boarding']),
      destination: _string(row['destination']),
      coachType: _string(row['coach_type']),
      seat: _string(row['seat']),
      language: _string(row['language']),
      interests: _strings(row['interests']),
      intro: _string(row['intro']),
    );
  }

  static TrainFriend _trainFriend(Map<String, dynamic> row) {
    return TrainFriend(
      id: _string(row['user_ref'], fallback: _string(row['id'])),
      name: _string(row['display_name'], fallback: 'Traveller'),
      age: _int(row['age']),
      avatarSeed: _int(row['avatar_seed']),
      trainNumber: _string(row['train_number']),
      trainName: _string(row['train_name']),
      journeyDate: _date(row['journey_date']),
      boarding: _string(row['boarding']),
      destination: _string(row['destination']),
      language: _string(row['language']),
      interests: _strings(row['interests']),
      intro: _string(row['intro']),
      compatibility: 60,
    );
  }

  static ExchangeRequest _exchange(Map<String, dynamic> row) {
    final direction = ExchangeDirection.values.firstWhere(
      (value) => value.name == row['direction'],
      orElse: () => ExchangeDirection.cashToOnline,
    );
    final status = ExchangeStatus.values.firstWhere(
      (value) => value.name == row['status'],
      orElse: () => ExchangeStatus.open,
    );
    return ExchangeRequest(
      id: _string(row['id']),
      userId: _string(row['user_ref']),
      userName: _string(row['display_name'], fallback: 'Traveller'),
      avatarSeed: _int(row['avatar_seed']),
      direction: direction,
      amount: _double(row['amount']),
      location: _string(row['location']),
      point: LatLng(_double(row['lat']), _double(row['lng'])),
      distanceKm: 0,
      method: _string(row['method']),
      availability: _string(row['availability']),
      description: _string(row['description']),
      status: status,
      createdAt: _dateTime(row['created_at']),
      conversationId: _string(row['conversation_id']).isEmpty
          ? null
          : _string(row['conversation_id']),
    );
  }

  static TravelGroup _group(Map<String, dynamic> row) {
    final kind = row['kind'] == 'buddies'
        ? GroupKind.buddies
        : GroupKind.airpool;
    return TravelGroup(
      id: _string(row['id']),
      name: _string(row['name'], fallback: 'Travel group'),
      kind: kind,
      source: _string(row['source']),
      destination: _string(row['destination']),
      sourcePoint: LatLng(
        _double(row['source_lat']),
        _double(row['source_lng']),
      ),
      destinationPoint: LatLng(
        _double(row['destination_lat']),
        _double(row['destination_lng']),
      ),
      travelDate: _date(row['travel_date']),
      time: _string(row['time_label']),
      members: [
        for (final member in _asList(row['members']))
          GroupMember(
            id: _string(member['id']),
            name: _string(member['name'], fallback: 'Traveller'),
            avatarSeed: _int(member['avatar_seed']),
          ),
      ],
      conversationId: _string(row['conversation_id']),
      createdAt: _dateTime(row['created_at']),
    );
  }

  static Conversation _conversation(Map<String, dynamic> row) {
    final lastMessage = _asMap(row['last_message']);
    return Conversation(
      id: _string(row['id']),
      title: _string(row['title'], fallback: 'Chat'),
      peerId: _string(row['peer_ref']).isEmpty ? null : _string(row['peer_ref']),
      avatarSeed: _int(row['avatar_seed']),
      isGroup: row['is_group'] == true,
      members: [
        for (final member in _asList(row['members']))
          GroupMember(
            id: _string(member['id']),
            name: _string(member['name'], fallback: 'Traveller'),
            avatarSeed: _int(member['avatar_seed']),
          ),
      ],
      previewMessage: lastMessage == null ? null : _message(lastMessage),
      unreadCount: _int(row['unread_count']),
      blocked: row['blocked'] == true,
    );
  }

  static ChatMessage _message(Map<String, dynamic> row) {
    return ChatMessage(
      id: _string(row['id']),
      senderId: _string(row['sender_ref']),
      senderName: _string(row['sender_name'], fallback: 'Traveller'),
      text: _string(row['body']),
      sentAt: _dateTime(row['created_at']),
      read: true,
    );
  }

  static int _buddyCompatibility(TravelBuddy? mine, TravelBuddy other) {
    if (mine == null) return 60;
    var score = 45;
    if (_sameDay(mine.date, other.date)) score += 15;
    if (mine.from == other.from) score += 6;
    if (mine.to == other.to) score += 12;
    score += mine.interests.toSet().intersection(other.interests.toSet()).length *
        5;
    if (mine.budget > 0 && (mine.budget - other.budget).abs() <= 100) score += 5;
    return score.clamp(40, 99);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _requiredConversationId(dynamic result) {
    final row = _asMap(result) ?? const {};
    final id = row['conversation_id'] as String?;
    if (id == null || id.isEmpty) {
      throw const CommunityException('The server did not return a conversation.');
    }
    return id;
  }

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is List) {
      return [
        for (final item in value)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    return const [];
  }

  static String _string(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString();
    return text.isEmpty ? fallback : text;
  }

  static int _int(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _double(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _strings(dynamic value) {
    if (value is List) {
      return [for (final item in value) item.toString()];
    }
    return const [];
  }

  static DateTime _date(dynamic value) {
    final text = value?.toString() ?? '';
    return DateTime.tryParse(text.split('T').first) ?? DateTime.now();
  }

  static DateTime _dateTime(dynamic value) {
    final text = value?.toString() ?? '';
    return DateTime.tryParse(text)?.toLocal() ?? DateTime.now();
  }
}

class CommunityException {
  final String message;

  const CommunityException(this.message);

  @override
  String toString() => message;
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/models/models.dart';
import '../data/repositories/notification_repository.dart';
import '../services/community_service.dart';
import '../services/match_service.dart';
import '../services/supabase_service.dart';
import 'session_controller.dart';

class ActionResult {
  final bool ok;
  final String message;

  const ActionResult._(this.ok, this.message);
  const ActionResult.success(String message) : this._(true, message);
  const ActionResult.failure(String message) : this._(false, message);
}

class ActionOutcome<T> {
  final bool ok;
  final String message;
  final T? value;

  const ActionOutcome.success(this.message, this.value) : ok = true;
  const ActionOutcome.failure(this.message) : ok = false, value = null;
}

class AppController extends ChangeNotifier {
  final SessionController _session;
  final NotificationRepository _notifications;

  CommunityService? _community;
  String? _communityRef;
  String _meName = 'You';
  int _meSeed = 0;

  List<AirpoolRequest> _airpool = const [];
  Map<String, String> _airpoolConversations = const {};
  List<TravelBuddy> _buddies = const [];
  TravelBuddy? _myBuddyPost;
  Map<String, String> _buddyConversations = const {};
  List<TrainFriend> _trainFriends = const [];
  TrainProfile? _trainProfile;
  Map<String, String> _trainConversations = const {};
  List<ExchangeRequest> _exchange = const [];
  List<TravelGroup> _groups = const [];
  List<Conversation> _conversations = const [];

  bool _loading = false;
  String? _error;
  String? _loadingConversationId;
  String? _activeConversationId;
  Timer? _refreshTimer;
  Timer? _chatTimer;
  Future<void>? _refreshInFlight;
  bool _disposed = false;

  bool _primed = false;
  final Set<String> _knownAirpool = {};
  final Set<String> _knownExchange = {};
  final Set<String> _knownMessages = {};

  int _notificationSequence = 0;

  AppController({
    required SessionController session,
    required NotificationRepository notifications,
  })  : _session = session,
        _notifications = notifications {
    _session.addListener(_handleSessionChange);
    _handleSessionChange();
  }

  String get meId => _communityRef ?? '';
  String get meName => _meName;
  int get meSeed => _meSeed;

  bool get cloudAvailable => SupabaseService.isReady;
  bool get communityLoading => _loading;
  String? get communityError => _error;

  bool isConversationLoading(String id) => _loadingConversationId == id;

  // Session wiring -----------------------------------------------------------
  void _handleSessionChange() {
    final profile = _session.profile;
    if (!_session.isLoggedIn || profile == null) {
      _stopCommunity();
      return;
    }
    final ref = CommunityService.refFor(profile.phone);
    final name = profile.fullName.trim().isEmpty ? 'Traveller' : profile.fullName;
    if (ref == _communityRef && name == _meName && profile.avatarSeed == _meSeed) {
      return;
    }
    _startCommunity(ref, name, profile.avatarSeed);
  }

  void _startCommunity(String ref, String name, int seed) {
    _stopCommunity(notify: false);
    _communityRef = ref;
    _meName = name;
    _meSeed = seed;
    if (!SupabaseService.isReady) {
      _error = 'Cloud is not configured in this build.';
      notifyListeners();
      return;
    }
    final community = CommunityService(
      userRef: ref,
      displayName: name,
      avatarSeed: seed,
    );
    _community = community;
    _error = null;
    _primed = false;
    _knownAirpool.clear();
    _knownExchange.clear();
    _knownMessages.clear();
    community.startRealtime(_onRealtimeSignal);
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(refreshCommunity(silent: true)),
    );
    unawaited(refreshCommunity());
    notifyListeners();
  }

  void _stopCommunity({bool notify = true}) {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _chatTimer?.cancel();
    _chatTimer = null;
    _community?.stopRealtime();
    _community = null;
    _communityRef = null;
    _airpool = const [];
    _airpoolConversations = const {};
    _buddies = const [];
    _myBuddyPost = null;
    _buddyConversations = const {};
    _trainFriends = const [];
    _trainProfile = null;
    _trainConversations = const {};
    _exchange = const [];
    _groups = const [];
    _conversations = const [];
    _loading = false;
    _error = null;
    _primed = false;
    _knownAirpool.clear();
    _knownExchange.clear();
    _knownMessages.clear();
    if (notify && !_disposed) notifyListeners();
  }

  void _onRealtimeSignal() {
    if (_disposed) return;
    unawaited(refreshCommunity(silent: true));
    final active = _activeConversationId;
    if (active != null) {
      unawaited(_loadConversation(active, markRead: true));
    }
  }

  // Refresh ------------------------------------------------------------------
  Future<void> refreshCommunity({bool silent = false}) {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    final future = _refreshCommunity(silent: silent);
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) _refreshInFlight = null;
    });
    return future;
  }

  Future<void> _refreshCommunity({required bool silent}) async {
    final community = _community;
    if (community == null) return;
    if (!silent) {
      _loading = true;
      notifyListeners();
    }
    try {
      final snapshot = await community.fetchAll().timeout(
        const Duration(seconds: 20),
      );
      if (_disposed) return;
      _detectNewActivity(snapshot);
      _applySnapshot(snapshot);
      _error = null;
    } catch (error) {
      if (_disposed) return;
      _error = SupabaseService.friendlyError(error);
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void _applySnapshot(CommunitySnapshot snapshot) {
    _airpool = snapshot.airpool;
    _airpoolConversations = snapshot.airpoolConversations;
    _buddies = snapshot.buddies;
    _myBuddyPost = snapshot.myBuddyPost;
    _buddyConversations = snapshot.buddyConversations;
    _trainFriends = snapshot.trainFriends;
    _trainProfile = snapshot.trainProfile;
    _trainConversations = snapshot.trainConversations;
    _exchange = snapshot.exchange;
    _groups = snapshot.groups;

    final loaded = <String, Conversation>{
      for (final conversation in _conversations)
        if (conversation.messages.isNotEmpty) conversation.id: conversation,
    };
    _conversations = [
      for (final summary in snapshot.conversations)
        if (loaded.containsKey(summary.id))
          loaded[summary.id]!
            ..unreadCount = summary.unreadCount
            ..blocked = summary.blocked
            ..previewMessage = summary.previewMessage
        else
          summary,
    ];
  }

  void _detectNewActivity(CommunitySnapshot snapshot) {
    if (!_primed) {
      _knownAirpool.addAll(snapshot.airpool.map((request) => request.id));
      _knownExchange.addAll(snapshot.exchange.map((request) => request.id));
      for (final conversation in snapshot.conversations) {
        final last = conversation.previewMessage;
        if (last != null) _knownMessages.add(last.id);
      }
      _primed = true;
      return;
    }

    for (final request in snapshot.airpool) {
      if (!_knownAirpool.add(request.id) || request.creatorId == meId) continue;
      _notify(
        title: 'New Airpool request',
        body:
            '${request.creatorName} lands at ${request.airport} on ${request.arrivalTime} and is heading to ${request.finalDestination}.',
        kind: NotificationKind.airpool,
        targetId: request.id,
      );
    }
    for (final request in snapshot.exchange) {
      if (!_knownExchange.add(request.id) || request.userId == meId) continue;
      _notify(
        title: 'Cash exchange nearby',
        body:
            '${request.userName} needs ${request.direction.shortLabel.toLowerCase()} at ${request.location}.',
        kind: NotificationKind.exchange,
        targetId: request.id,
      );
    }
    for (final conversation in snapshot.conversations) {
      final last = conversation.previewMessage;
      if (last == null ||
          !_knownMessages.add(last.id) ||
          last.senderId == meId ||
          conversation.id == _activeConversationId) {
        continue;
      }
      final body = last.text.length > 90
          ? '${last.text.substring(0, 90)}…'
          : last.text;
      _notify(
        title: last.senderName,
        body: body,
        kind: NotificationKind.chat,
        targetId: conversation.id,
      );
    }
  }

  // Airpool ------------------------------------------------------------------
  List<AirpoolRequest> get airpoolRequests => _airpool;

  AirpoolRequest? airpoolById(String id) {
    for (final request in _airpool) {
      if (request.id == id) return request;
    }
    return null;
  }

  AirpoolRequest? get myAirpoolRequest {
    for (final request in _airpool) {
      if (request.isMine(meId)) return request;
    }
    return null;
  }

  ConnectionStatus? airpoolStatus(String requestId) =>
      _airpoolConversations.containsKey(requestId)
          ? ConnectionStatus.connected
          : null;

  int airpoolCompatibility(AirpoolRequest mine, AirpoolRequest other) =>
      MatchService.airpoolCompatibility(mine, other);

  Future<ActionOutcome<AirpoolRequest>> createAirpoolRequest({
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
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure(
        'Sign in with a verified number to use Airpool.',
      );
    }
    try {
      final request = await community.createAirpool(
        airport: airport,
        flightNumber: flightNumber,
        travelDate: travelDate,
        arrivalTime: arrivalTime,
        departureCity: departureCity,
        finalDestination: finalDestination,
        nearbyArea: nearbyArea,
        passengers: passengers,
        luggage: luggage,
        preferredTime: preferredTime,
        budget: budget,
        intro: intro,
        airportPoint: airportPoint,
        destinationPoint: destinationPoint,
      );
      _airpool = [
        request,
        for (final existing in _airpool)
          if (existing.id != request.id && existing.creatorId != meId) existing,
      ];
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      _notify(
        title: 'Airpool request published',
        body:
            '${request.flightNumber} • ${request.airport} → ${request.finalDestination}. Other travellers can now find you.',
        kind: NotificationKind.airpool,
        targetId: request.id,
      );
      notifyListeners();
      return ActionOutcome.success('Airpool request published.', request);
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> connectAirpool(AirpoolRequest request) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to do that.');
    }
    if (request.isMine(meId)) {
      return const ActionResult.failure('This is your own request.');
    }
    try {
      final conversationId = await community.connectAirpool(request.id);
      _airpoolConversations = {
        ..._airpoolConversations,
        request.id: conversationId,
      };
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: conversationId));
      notifyListeners();
      return ActionResult.success(
        'Connected with ${request.creatorName}. Chat is open.',
      );
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  Conversation? conversationWithAirpool(AirpoolRequest request) {
    final id = _airpoolConversations[request.id];
    return id == null ? null : conversationById(id);
  }

  String? airpoolConversationId(AirpoolRequest request) =>
      _airpoolConversations[request.id];

  Future<ActionOutcome<TravelGroup>> createAirpoolGroup({
    required AirpoolRequest request,
    required String name,
  }) async {
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure('Connect to the cloud to do that.');
    }
    try {
      final group = await community.createGroup(
        name: name,
        kind: GroupKind.airpool,
        source: request.airport,
        destination: request.finalDestination,
        sourcePoint: request.airportPoint,
        destinationPoint: request.destinationPoint,
        travelDate: request.travelDate,
        timeLabel: request.arrivalTime,
        avatarSeed: request.avatarSeed,
        members: [
          GroupMember(id: meId, name: meName, avatarSeed: meSeed),
          GroupMember(
            id: request.creatorId,
            name: request.creatorName,
            avatarSeed: request.avatarSeed,
          ),
        ],
      );
      _groups = [
        group,
        for (final existing in _groups)
          if (existing.id != group.id) existing,
      ];
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: group.conversationId));
      _notify(
        title: 'Group created',
        body: '$name is ready. Open the group chat to coordinate.',
        kind: NotificationKind.airpool,
        targetId: group.id,
      );
      notifyListeners();
      return ActionOutcome.success('Group created.', group);
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  // Groups -------------------------------------------------------------------
  List<TravelGroup> get groups => _groups;

  TravelGroup? groupById(String id) {
    for (final group in _groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  Future<ActionOutcome<TravelGroup>> createBuddyGroup({
    required String name,
    required PlaceSuggestion source,
    required PlaceSuggestion destination,
    required DateTime travelDate,
    required String time,
    required List<TravelBuddy> buddies,
  }) async {
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure('Connect to the cloud to do that.');
    }
    if (buddies.isEmpty) {
      return const ActionOutcome.failure(
        'Connect with at least one buddy first.',
      );
    }
    try {
      final group = await community.createGroup(
        name: name,
        kind: GroupKind.buddies,
        source: source.name,
        destination: destination.name,
        sourcePoint: source.point,
        destinationPoint: destination.point,
        travelDate: travelDate,
        timeLabel: time,
        avatarSeed: buddies.first.avatarSeed,
        members: [
          GroupMember(id: meId, name: meName, avatarSeed: meSeed),
          for (final buddy in buddies)
            GroupMember(
              id: buddy.id,
              name: buddy.name,
              avatarSeed: buddy.avatarSeed,
            ),
        ],
      );
      _groups = [
        group,
        for (final existing in _groups)
          if (existing.id != group.id) existing,
      ];
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: group.conversationId));
      notifyListeners();
      return ActionOutcome.success('Group created.', group);
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  // Travel buddies -----------------------------------------------------------
  List<TravelBuddy> get buddies => _buddies;

  TravelBuddy? get myBuddyPost => _myBuddyPost;

  TravelBuddy? buddyById(String id) {
    for (final buddy in _buddies) {
      if (buddy.id == id) return buddy;
    }
    return null;
  }

  bool isBuddyConnected(String buddyId) =>
      _buddyConversations.containsKey(buddyId);

  List<TravelBuddy> get connectedBuddies => [
        for (final buddy in _buddies)
          if (isBuddyConnected(buddy.id)) buddy,
      ];

  Conversation? conversationWithBuddy(TravelBuddy buddy) {
    final id = _buddyConversations[buddy.id];
    return id == null ? null : conversationById(id);
  }

  String? buddyConversationId(TravelBuddy buddy) => _buddyConversations[buddy.id];

  Future<ActionOutcome<TravelBuddy>> createBuddyPost({
    required int age,
    required PlaceSuggestion from,
    required PlaceSuggestion to,
    required DateTime travelDate,
    required String time,
    required double budget,
    required int passengers,
    required List<String> interests,
    required String intro,
  }) async {
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure(
        'Sign in with a verified number to post a trip.',
      );
    }
    try {
      await community.createBuddyPost(
        age: age,
        fromName: from.name,
        toName: to.name,
        travelDate: travelDate,
        timeLabel: time,
        budget: budget,
        passengers: passengers,
        interests: interests,
        intro: intro,
        fromPoint: from.point,
        toPoint: to.point,
      );
      final mine = TravelBuddy(
        id: meId,
        name: meName,
        age: age,
        avatarSeed: meSeed,
        from: from.name,
        to: to.name,
        date: travelDate,
        time: time,
        budget: budget,
        passengers: passengers,
        interests: interests,
        intro: intro,
        compatibility: 100,
        fromPoint: from.point,
        toPoint: to.point,
      );
      _myBuddyPost = mine;
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      _notify(
        title: 'Travel buddy post published',
        body: '${from.name} → ${to.name}. Other travellers can now find you.',
        kind: NotificationKind.buddy,
      );
      notifyListeners();
      return ActionOutcome.success(
        'Travel buddy post published.',
        mine,
      );
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> connectBuddy(TravelBuddy buddy) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to do that.');
    }
    if (isBuddyConnected(buddy.id)) {
      return const ActionResult.failure('You are already connected.');
    }
    try {
      final conversationId = await community.connectBuddy(buddy.id);
      _buddyConversations = {
        ..._buddyConversations,
        buddy.id: conversationId,
      };
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: conversationId));
      _notify(
        title: 'Connected with ${buddy.name}',
        body: 'You can now chat inside Chaloo.',
        kind: NotificationKind.buddy,
      );
      notifyListeners();
      return ActionResult.success('Connected with ${buddy.name}.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  // Train friends ------------------------------------------------------------
  TrainProfile? get trainProfile => _trainProfile;

  Future<ActionResult> saveTrainProfile(
    TrainProfile profile,
    int age,
  ) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure(
        'Sign in with a verified number to save a train profile.',
      );
    }
    try {
      await community.saveTrainProfile(age: age, profile: profile);
      _trainProfile = profile;
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      _notify(
        title: 'Train profile saved',
        body:
            '${profile.trainName} (${profile.trainNumber}) • ${profile.boarding} → ${profile.destination}',
        kind: NotificationKind.train,
      );
      notifyListeners();
      return const ActionResult.success('Train profile saved.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  List<TrainFriend> get trainFriends => _trainFriends;

  TrainFriend? trainFriendById(String id) {
    for (final friend in _trainFriends) {
      if (friend.id == id) return friend;
    }
    return null;
  }

  int trainCompatibility(TrainFriend friend) =>
      MatchService.trainCompatibility(_trainProfile, friend);

  ConnectionStatus? trainFriendStatus(String friendId) =>
      _trainConversations.containsKey(friendId)
          ? ConnectionStatus.connected
          : null;

  Conversation? conversationWithTrainFriend(TrainFriend friend) {
    final id = _trainConversations[friend.id];
    return id == null ? null : conversationById(id);
  }

  String? trainConversationId(TrainFriend friend) =>
      _trainConversations[friend.id];

  Future<ActionResult> requestTrainFriend(TrainFriend friend) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to do that.');
    }
    if (trainFriendStatus(friend.id) == ConnectionStatus.connected) {
      return const ActionResult.failure('You are already connected.');
    }
    try {
      final conversationId = await community.connectTrainFriend(friend.id);
      _trainConversations = {
        ..._trainConversations,
        friend.id: conversationId,
      };
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: conversationId));
      _notify(
        title: 'Connected with ${friend.name}',
        body: 'You can now chat inside Chaloo. Seat details stay private.',
        kind: NotificationKind.train,
        targetId: friend.id,
      );
      notifyListeners();
      return ActionResult.success('Connected with ${friend.name}.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  // Cash exchange ------------------------------------------------------------
  List<ExchangeRequest> get exchangeRequests => _exchange;

  List<ExchangeRequest> get nearbyExchangeRequests => [
        for (final request in _exchange)
          if (request.status == ExchangeStatus.open) request,
      ];

  ExchangeRequest? exchangeById(String id) {
    for (final request in _exchange) {
      if (request.id == id) return request;
    }
    return null;
  }

  List<ExchangeRequest> get myExchangeRequests => [
        for (final request in _exchange)
          if (request.isMine(meId)) request,
      ];

  Future<ActionOutcome<ExchangeRequest>> createExchangeRequest({
    required ExchangeDirection direction,
    required double amount,
    required PlaceSuggestion location,
    required String method,
    required String availability,
    required String description,
  }) async {
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure(
        'Sign in with a verified number to post an exchange request.',
      );
    }
    try {
      final request = await community.createExchange(
        direction: direction,
        amount: amount,
        location: location.name,
        point: location.point,
        method: method,
        availability: availability,
        description: description,
      );
      _exchange = [
        request,
        for (final existing in _exchange)
          if (existing.id != request.id) existing,
      ];
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      _notify(
        title: 'Exchange request published',
        body:
            '${direction.shortLabel} • ₹${amount.round()} at ${location.name}. Visitors can now respond.',
        kind: NotificationKind.exchange,
        targetId: request.id,
      );
      notifyListeners();
      return ActionOutcome.success('Exchange request published.', request);
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionOutcome<String>> sendExchangeRequest(
    ExchangeRequest request,
  ) async {
    final community = _community;
    if (community == null) {
      return const ActionOutcome.failure('Connect to the cloud to do that.');
    }
    if (request.isMine(meId)) {
      return const ActionOutcome.failure(
        'This is your own exchange request.',
      );
    }
    if (request.status != ExchangeStatus.open) {
      return const ActionOutcome.failure('This exchange is no longer open.');
    }
    try {
      final conversationId = await community.connectExchange(request.id);
      request
        ..status = ExchangeStatus.matched
        ..conversationId = conversationId;
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal(conversationId: conversationId));
      _notify(
        title: 'Exchange request sent',
        body:
            'Chat with ${request.userName} to agree on a safe public meeting point. Never share OTPs or UPI PINs.',
        kind: NotificationKind.exchange,
        targetId: request.id,
      );
      notifyListeners();
      return ActionOutcome.success(
        'Chat opened with ${request.userName}.',
        conversationId,
      );
    } catch (error) {
      return ActionOutcome.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> cancelExchange(ExchangeRequest request) async {
    final community = _community;
    if (community == null || !request.isMine(meId)) {
      return const ActionResult.failure('You cannot change this request.');
    }
    try {
      await community.setExchangeStatus(request.id, 'cancelled');
      request.status = ExchangeStatus.cancelled;
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      notifyListeners();
      return const ActionResult.success('Request cancelled.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> completeExchange(ExchangeRequest request) async {
    final community = _community;
    if (community == null || !request.isMine(meId)) {
      return const ActionResult.failure('You cannot change this request.');
    }
    try {
      await community.setExchangeStatus(request.id, 'completed');
      request.status = ExchangeStatus.completed;
      unawaited(refreshCommunity(silent: true));
      unawaited(community.signal());
      _notify(
        title: 'Exchange marked complete',
        body:
            'Count the cash and confirm the transfer in person. Chaloo does not process real money.',
        kind: NotificationKind.exchange,
        targetId: request.id,
      );
      notifyListeners();
      return const ActionResult.success('Marked as completed.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  // Chat ---------------------------------------------------------------------
  List<Conversation> get conversations {
    final list = [..._conversations];
    list.sort((a, b) {
      final at =
          a.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt =
          b.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return list;
  }

  int get unreadMessageCount =>
      _conversations.fold(0, (sum, conversation) => sum + conversation.unreadCount);

  Conversation? conversationById(String id) {
    for (final conversation in _conversations) {
      if (conversation.id == id) return conversation;
    }
    return null;
  }

  Conversation? conversationForPeer(String peerId) {
    for (final conversation in _conversations) {
      if (conversation.peerId == peerId) return conversation;
    }
    return null;
  }

  /// Returns an existing direct conversation with [peerRef] or creates one on
  /// the server. Used when a connection exists but the summary is not cached.
  Future<String?> ensureConversation({
    required String peerRef,
    required String peerName,
    required int peerSeed,
  }) async {
    final community = _community;
    if (community == null) return null;
    final existing = conversationForPeer(peerRef);
    if (existing != null) return existing.id;
    try {
      final id = await community.openConversation(
        peerRef: peerRef,
        peerName: peerName,
        peerSeed: peerSeed,
      );
      unawaited(refreshCommunity(silent: true));
      return id;
    } catch (error) {
      _error = SupabaseService.friendlyError(error);
      if (!_disposed) notifyListeners();
      return null;
    }
  }

  void openConversation(String conversationId) {
    _activeConversationId = conversationId;
    unawaited(_loadConversation(conversationId, markRead: true));
    _chatTimer?.cancel();
    _chatTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (_activeConversationId == conversationId) {
        unawaited(_loadConversation(conversationId, markRead: true));
      }
    });
  }

  void closeConversation(String conversationId) {
    if (_activeConversationId != conversationId) return;
    _activeConversationId = null;
    _chatTimer?.cancel();
    _chatTimer = null;
    unawaited(refreshCommunity(silent: true));
  }

  Future<void> _loadConversation(
    String conversationId, {
    required bool markRead,
  }) async {
    final community = _community;
    if (community == null) return;
    _loadingConversationId = conversationId;
    if (!_disposed) notifyListeners();
    try {
      final loaded = await community.loadConversation(conversationId);
      if (markRead) {
        await community.markConversationRead(conversationId);
        loaded.unreadCount = 0;
      }
      final index = _conversations.indexWhere(
        (conversation) => conversation.id == conversationId,
      );
      if (index >= 0) {
        _conversations = [..._conversations]..[index] = loaded;
      } else {
        _conversations = [..._conversations, loaded];
      }
      _error = null;
    } catch (error) {
      _error = SupabaseService.friendlyError(error);
    } finally {
      if (_loadingConversationId == conversationId) {
        _loadingConversationId = null;
      }
      if (!_disposed) notifyListeners();
    }
  }

  Future<ActionResult> sendMessage(String conversationId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const ActionResult.failure('Type a message first.');
    }
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to send messages.');
    }
    final conversation = conversationById(conversationId);
    if (conversation == null) {
      return const ActionResult.failure('Conversation not loaded yet.');
    }
    if (conversation.blocked) {
      return const ActionResult.failure(
        'Unblock this conversation to send messages.',
      );
    }
    try {
      final message = await community.sendMessage(
        conversationId: conversationId,
        body: trimmed,
      );
      conversation.messages.add(message);
      conversation.previewMessage = message;
      conversation.unreadCount = 0;
      notifyListeners();
      unawaited(community.signal(conversationId: conversationId));
      return const ActionResult.success('Message sent.');
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> setConversationBlocked(
    String conversationId,
    bool blocked,
  ) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to do that.');
    }
    try {
      await community.setConversationBlocked(conversationId, blocked);
      final conversation = conversationById(conversationId);
      conversation?.blocked = blocked;
      notifyListeners();
      unawaited(community.signal(conversationId: conversationId));
      return ActionResult.success(
        blocked ? 'Conversation blocked.' : 'Conversation unblocked.',
      );
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> reportContent({
    required String targetType,
    required String targetRef,
    required String reason,
  }) async {
    final community = _community;
    if (community == null) {
      return const ActionResult.failure('Connect to the cloud to report.');
    }
    try {
      await community.report(
        targetType: targetType,
        targetRef: targetRef,
        reason: reason,
      );
      return const ActionResult.success(
        'Report sent. The Chaloo team can review it in the moderation queue.',
      );
    } catch (error) {
      return ActionResult.failure(SupabaseService.friendlyError(error));
    }
  }

  Future<ActionResult> reportConversation(Conversation conversation) {
    return reportContent(
      targetType: conversation.isGroup ? 'group' : 'conversation',
      targetRef: conversation.id,
      reason: 'Reported from chat',
    );
  }

  // Notifications ------------------------------------------------------------
  List<AppNotification> get notifications => _notifications.items;
  int get unreadNotifications => _notifications.unreadCount;

  void markNotificationRead(String id) {
    _notifications.markRead(id);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    _notifications.markAllRead();
    notifyListeners();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  void _notify({
    required String title,
    required String body,
    required NotificationKind kind,
    String? targetId,
  }) {
    _notifications.add(
      AppNotification(
        id:
            'ntf-${DateTime.now().microsecondsSinceEpoch}-${_notificationSequence++}',
        title: title,
        body: body,
        kind: kind,
        createdAt: DateTime.now(),
        targetId: targetId,
      ),
    );
  }

  // Reset --------------------------------------------------------------------
  Future<void> resetAllData() async {
    _notifications.reset();
    await _session.resetDemoAccount();
    _stopCommunity(notify: false);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_handleSessionChange);
    _refreshTimer?.cancel();
    _chatTimer?.cancel();
    _community?.stopRealtime();
    super.dispose();
  }
}

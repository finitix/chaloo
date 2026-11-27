import 'package:latlong2/latlong.dart';

enum ExchangeDirection { cashToOnline, onlineToCash }

extension ExchangeDirectionX on ExchangeDirection {
  String get label => switch (this) {
        ExchangeDirection.cashToOnline => 'I have cash, need online',
        ExchangeDirection.onlineToCash => 'I have online, need cash',
      };

  String get shortLabel => switch (this) {
        ExchangeDirection.cashToOnline => 'Cash → Online',
        ExchangeDirection.onlineToCash => 'Online → Cash',
      };
}

enum ExchangeStatus { open, matched, completed, cancelled }

extension ExchangeStatusX on ExchangeStatus {
  String get label => switch (this) {
        ExchangeStatus.open => 'Open',
        ExchangeStatus.matched => 'Matched',
        ExchangeStatus.completed => 'Completed',
        ExchangeStatus.cancelled => 'Cancelled',
      };
}

class ExchangeRequest {
  final String id;
  final String userId;
  final String userName;
  final int avatarSeed;
  final ExchangeDirection direction;
  final double amount;
  final String location;
  final LatLng point;
  final double distanceKm;
  final String method;
  final String availability;
  final String description;
  ExchangeStatus status;
  final DateTime createdAt;
  String? conversationId;

  ExchangeRequest({
    required this.id,
    required this.userId,
    required this.userName,
    this.avatarSeed = 0,
    required this.direction,
    required this.amount,
    required this.location,
    required this.point,
    required this.distanceKm,
    required this.method,
    required this.availability,
    required this.description,
    this.status = ExchangeStatus.open,
    required this.createdAt,
    this.conversationId,
  });

  bool isMine(String userId) => this.userId == userId;
}

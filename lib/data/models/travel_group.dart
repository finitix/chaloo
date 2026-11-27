import 'package:latlong2/latlong.dart';

enum GroupKind { airpool, buddies }

extension GroupKindX on GroupKind {
  String get label => switch (this) {
        GroupKind.airpool => 'Airpool group',
        GroupKind.buddies => 'Travel group',
      };
}

class GroupMember {
  final String id;
  final String name;
  final int avatarSeed;

  const GroupMember({
    required this.id,
    required this.name,
    this.avatarSeed = 0,
  });
}

class TravelGroup {
  final String id;
  final String name;
  final GroupKind kind;
  final String source;
  final String destination;
  final LatLng sourcePoint;
  final LatLng destinationPoint;
  final DateTime travelDate;
  final String time;
  final List<GroupMember> members;
  final String conversationId;
  final DateTime createdAt;

  const TravelGroup({
    required this.id,
    required this.name,
    required this.kind,
    required this.source,
    required this.destination,
    required this.sourcePoint,
    required this.destinationPoint,
    required this.travelDate,
    required this.time,
    required this.members,
    required this.conversationId,
    required this.createdAt,
  });
}

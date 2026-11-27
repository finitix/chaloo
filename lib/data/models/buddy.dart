import 'package:latlong2/latlong.dart';

class TravelBuddy {
  final String id;
  final String name;
  final int age;
  final int avatarSeed;
  final String from;
  final String to;
  final DateTime date;
  final String time;
  final double budget;
  final int passengers;
  final List<String> interests;
  final String intro;
  final int compatibility;
  final LatLng fromPoint;
  final LatLng toPoint;

  const TravelBuddy({
    required this.id,
    required this.name,
    required this.age,
    this.avatarSeed = 0,
    required this.from,
    required this.to,
    required this.date,
    required this.time,
    required this.budget,
    required this.passengers,
    required this.interests,
    required this.intro,
    required this.compatibility,
    required this.fromPoint,
    required this.toPoint,
  });
}

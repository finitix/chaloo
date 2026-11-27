import 'package:latlong2/latlong.dart';

class AirpoolRequest {
  final String id;
  final String creatorId;
  final String creatorName;
  final int avatarSeed;
  final String airport;
  final String flightNumber;
  final DateTime travelDate;
  final String arrivalTime;
  final String departureCity;
  final String finalDestination;
  final String nearbyArea;
  final int passengers;
  final String luggage;
  final String preferredTime;
  final double budget;
  final String intro;
  final LatLng airportPoint;
  final LatLng destinationPoint;
  final DateTime createdAt;

  const AirpoolRequest({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    this.avatarSeed = 0,
    required this.airport,
    required this.flightNumber,
    required this.travelDate,
    required this.arrivalTime,
    required this.departureCity,
    required this.finalDestination,
    required this.nearbyArea,
    required this.passengers,
    required this.luggage,
    required this.preferredTime,
    required this.budget,
    required this.intro,
    required this.airportPoint,
    required this.destinationPoint,
    required this.createdAt,
  });

  bool isMine(String userId) => creatorId == userId;
}

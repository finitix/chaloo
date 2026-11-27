import 'package:latlong2/latlong.dart';

import '../models/models.dart';

abstract final class MockPlaces {
  static const chandigarhUniversity = PlaceSuggestion(
    name: 'Chandigarh University',
    address: 'Gharuan, Mohali, Punjab',
    point: LatLng(30.7693, 76.5755),
  );

  static const mohali = PlaceSuggestion(
    name: 'Mohali',
    address: 'SAS Nagar, Punjab',
    point: LatLng(30.7046, 76.7179),
  );

  static const chandigarh = PlaceSuggestion(
    name: 'Chandigarh',
    address: 'Sector 17, Chandigarh',
    point: LatLng(30.7410, 76.7820),
  );

  static const isbtChandigarh = PlaceSuggestion(
    name: 'ISBT Chandigarh',
    address: 'Sector 17 Bus Terminal, Chandigarh',
    point: LatLng(30.7425, 76.7800),
  );

  static const railwayStation = PlaceSuggestion(
    name: 'Chandigarh Railway Station',
    address: 'Daria, Chandigarh',
    point: LatLng(30.7050, 76.8190),
  );

  static const airport = PlaceSuggestion(
    name: 'Chandigarh International Airport',
    address: 'Mohali, Punjab',
    point: LatLng(30.6735, 76.7885),
  );

  static const elanteMall = PlaceSuggestion(
    name: 'Elante Mall',
    address: 'Industrial Area Phase 1, Chandigarh',
    point: LatLng(30.7052, 76.8007),
  );

  static const sukhnaLake = PlaceSuggestion(
    name: 'Sukhna Lake',
    address: 'Sector 1, Chandigarh',
    point: LatLng(30.7420, 76.8189),
  );

  static const panchkula = PlaceSuggestion(
    name: 'Panchkula',
    address: 'Haryana',
    point: LatLng(30.6942, 76.8606),
  );

  static const kharar = PlaceSuggestion(
    name: 'Kharar',
    address: 'Mohali, Punjab',
    point: LatLng(30.7454, 76.6470),
  );

  static const zirakpur = PlaceSuggestion(
    name: 'Zirakpur',
    address: 'Mohali, Punjab',
    point: LatLng(30.6425, 76.8173),
  );

  static const delhiAirport = PlaceSuggestion(
    name: 'Indira Gandhi International Airport',
    address: 'New Delhi',
    point: LatLng(28.5562, 77.1000),
  );

  static const amritsarAirport = PlaceSuggestion(
    name: 'Sri Guru Ram Dass Jee International Airport',
    address: 'Amritsar, Punjab',
    point: LatLng(31.7096, 74.8073),
  );

  static const delhiRailwayStation = PlaceSuggestion(
    name: 'New Delhi Railway Station',
    address: 'Paharganj, New Delhi',
    point: LatLng(28.6448, 77.2167),
  );

  static const all = <PlaceSuggestion>[
    chandigarhUniversity,
    chandigarh,
    mohali,
    isbtChandigarh,
    railwayStation,
    airport,
    elanteMall,
    sukhnaLake,
    panchkula,
    kharar,
    zirakpur,
  ];

  static const airports = <PlaceSuggestion>[
    airport,
    delhiAirport,
    amritsarAirport,
  ];

  static const trainStations = <PlaceSuggestion>[
    chandigarh,
    railwayStation,
    delhiRailwayStation,
    isbtChandigarh,
    mohali,
  ];

  static PlaceSuggestion byName(String name) => all.firstWhere(
        (place) => place.name == name,
        orElse: () => chandigarh,
      );
}

abstract final class MockData {
  static const List<String> takenUsernames = [
    'chaloo',
    'admin',
    'support',
    'simran',
    'riya',
    'kabir',
    'ananya',
    'aditya',
    'meera',
    'arjun_mehta',
    'neha',
    'dev',
    'sara',
    'vikram',
  ];

  static UserProfile demoProfile(String phone) => UserProfile(
        phone: phone,
        fullName: 'Arjun Mehta',
        username: 'arjun_mehta',
        gender: Gender.male,
        dateOfBirth: DateTime(2000, 4, 12),
        idType: IdType.drivingLicence,
        idSubmitted: true,
        selfieSubmitted: true,
        createdAt: DateTime.now().subtract(const Duration(days: 42)),
        bio: 'Student at Chandigarh University. Always up for a shared ride.',
        avatarSeed: 1,
        emergencyContactName: 'Maya Mehta',
        emergencyContactPhone: '9876500011',
      );

  static List<RecentDestination> recentDestinations() {
    final now = DateTime.now();
    return [
      RecentDestination(
        name: MockPlaces.airport.name,
        address: MockPlaces.airport.address,
        point: MockPlaces.airport.point,
        usedAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      RecentDestination(
        name: MockPlaces.elanteMall.name,
        address: MockPlaces.elanteMall.address,
        point: MockPlaces.elanteMall.point,
        usedAt: now.subtract(const Duration(days: 3)),
      ),
      RecentDestination(
        name: MockPlaces.sukhnaLake.name,
        address: MockPlaces.sukhnaLake.address,
        point: MockPlaces.sukhnaLake.point,
        usedAt: now.subtract(const Duration(days: 5)),
      ),
    ];
  }
}

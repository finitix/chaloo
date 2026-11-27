import 'package:latlong2/latlong.dart';

class PlaceSuggestion {
  final String name;
  final String address;
  final LatLng point;

  const PlaceSuggestion({
    required this.name,
    required this.address,
    required this.point,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'lat': point.latitude,
        'lng': point.longitude,
      };

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    return PlaceSuggestion(
      name: json['name'] as String,
      address: json['address'] as String,
      point: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
    );
  }
}

class SavedPlace {
  final String id;
  final String label;
  final String address;
  final LatLng point;
  final String kind;

  const SavedPlace({
    required this.id,
    required this.label,
    required this.address,
    required this.point,
    this.kind = 'other',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'address': address,
        'lat': point.latitude,
        'lng': point.longitude,
        'kind': kind,
      };

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    return SavedPlace(
      id: json['id'] as String,
      label: json['label'] as String,
      address: json['address'] as String,
      point: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
      kind: json['kind'] as String? ?? 'other',
    );
  }
}

class RecentDestination {
  final String name;
  final String address;
  final LatLng point;
  final DateTime usedAt;

  const RecentDestination({
    required this.name,
    required this.address,
    required this.point,
    required this.usedAt,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'lat': point.latitude,
        'lng': point.longitude,
        'usedAt': usedAt.toIso8601String(),
      };

  factory RecentDestination.fromJson(Map<String, dynamic> json) {
    return RecentDestination(
      name: json['name'] as String,
      address: json['address'] as String,
      point: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
      usedAt: DateTime.tryParse(json['usedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

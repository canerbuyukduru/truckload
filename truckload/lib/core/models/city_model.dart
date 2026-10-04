// lib/core/models/city_model.dart
// Türkiye'nin 81 ili için model sınıfı

class City {
  final String id;
  final String name;
  final int plate;
  final double lat;
  final double lng;
  final List<String> neighbors;

  const City({
    required this.id,
    required this.name,
    required this.plate,
    required this.lat,
    required this.lng,
    required this.neighbors,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      id: json['id'] as String,
      name: json['name'] as String,
      plate: json['plate'] as int,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      neighbors: List<String>.from(json['neighbors'] as List),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'plate': plate,
        'lat': lat,
        'lng': lng,
        'neighbors': neighbors,
      };

  @override
  String toString() => name;
}

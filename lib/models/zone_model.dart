import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum ZoneType { danger, warning, safe, forbidden }

class HuntingZone {
  final String id;
  final String name;
  final List<LatLng> points;
  final ZoneType type;

  HuntingZone({
    required this.id,
    required this.name,
    required this.points,
    required this.type,
  });

  Color get color {
    switch (type) {
      case ZoneType.danger: return Colors.red;
      case ZoneType.warning: return Colors.yellow;
      case ZoneType.safe: return Colors.green;
      case ZoneType.forbidden: return Colors.black;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'points': points.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList(),
    };
  }

  factory HuntingZone.fromMap(Map<String, dynamic> map) {
    return HuntingZone(
      id: map['id'],
      name: map['name'],
      type: ZoneType.values[map['type']],
      points: (map['points'] as List)
          .map((p) => LatLng(p['lat'], p['lng']))
          .toList(),
    );
  }

  String toJson() => json.encode(toMap());
}

import 'package:flutter/material.dart';

class Label {
  final String id;
  final String name;
  final String colorHex;

  const Label({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  Color get color => Color(int.parse(colorHex.replaceFirst('#', '0xFF')));

  factory Label.fromMap(Map<String, dynamic> map) {
    return Label(
      id: map['id'] as String,
      name: map['name'] as String,
      colorHex: map['color_hex'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color_hex': colorHex,
    };
  }

  Label copyWith({
    String? id,
    String? name,
    String? colorHex,
  }) {
    return Label(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
    );
  }
}

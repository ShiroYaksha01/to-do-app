import 'package:flutter/material.dart';
import 'project_icons.dart';

class Project {
  final String id;
  final String name;
  final int iconCodePoint;
  final String colorHex;

  const Project({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.colorHex,
  });

  // ✅ Color getter is fine — no tree-shaking issue with Color
  Color get color => Color(int.parse(colorHex.replaceFirst('#', '0xFF')));

  // Return a const `IconData` instance from the supported icon list.
  // This avoids constructing IconData at runtime which prevents
  // Flutter's icon font tree-shaker from working.
  IconData get icon => kProjectIcons.firstWhere(
        (i) => i.codePoint == iconCodePoint,
        orElse: () => Icons.help_outline,
      );

  factory Project.fromMap(Map<String, dynamic> map) {
    return Project(
      id: map['id'] as String,
      name: map['name'] as String,
      iconCodePoint: map['icon_code_point'] as int,
      colorHex: map['color_hex'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_code_point': iconCodePoint,
      'color_hex': colorHex,
    };
  }

  Project copyWith({
    String? id,
    String? name,
    int? iconCodePoint,
    String? colorHex,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorHex: colorHex ?? this.colorHex,
    );
  }
}
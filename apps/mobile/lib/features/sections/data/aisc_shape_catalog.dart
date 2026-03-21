import 'dart:convert';

import 'package:flutter/services.dart';

class AiscShapeCatalog {
  const AiscShapeCatalog({
    required this.source,
    required this.units,
    required this.shapes,
  });

  final String source;
  final String units;
  final List<AiscShape> shapes;

  static Future<AiscShapeCatalog> loadForUnits(String units) async {
    final normalized = units.toLowerCase();
    final assetPath = normalized.contains('imperial')
        ? 'assets/aisc/aisc_v16_imperial.json'
        : 'assets/aisc/aisc_v16_metric.json';
    final raw = await rootBundle.loadString(assetPath);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final shapes = (map['shapes'] as List<dynamic>? ?? const <dynamic>[])
        .map((entry) => AiscShape.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
    return AiscShapeCatalog(
      source: map['source'] as String? ?? 'AISC',
      units: map['units'] as String? ?? normalized,
      shapes: shapes,
    );
  }
}

class AiscShape {
  const AiscShape({
    required this.type,
    required this.label,
    required this.standardLabel,
    required this.units,
    required this.depth,
    required this.flangeWidth,
    required this.flangeThickness,
    required this.webThickness,
    required this.area,
    required this.weight,
  });

  final String type;
  final String label;
  final String standardLabel;
  final String units;
  final double? depth;
  final double? flangeWidth;
  final double? flangeThickness;
  final double? webThickness;
  final double? area;
  final double? weight;

  factory AiscShape.fromJson(Map<String, dynamic> json) {
    final dims = json['dims'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return AiscShape(
      type: json['type'] as String? ?? '',
      label: json['label'] as String? ?? '',
      standardLabel: json['std'] as String? ?? '',
      units: json['units'] as String? ?? '',
      depth: (dims['d'] as num?)?.toDouble(),
      flangeWidth: (dims['bf'] as num?)?.toDouble(),
      flangeThickness: (dims['tf'] as num?)?.toDouble(),
      webThickness: (dims['tw'] as num?)?.toDouble(),
      area: (json['A'] as num?)?.toDouble(),
      weight: (json['W'] as num?)?.toDouble(),
    );
  }

  String get subtitle {
    final dims = <String>[
      if (depth != null) 'd ${_label(depth!)}',
      if (flangeWidth != null) 'bf ${_label(flangeWidth!)}',
      if (webThickness != null) 'tw ${_label(webThickness!)}',
      if (flangeThickness != null) 'tf ${_label(flangeThickness!)}',
    ];
    return dims.join('  ');
  }

  static String _label(double value) {
    return value.truncateToDouble() == value ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }
}

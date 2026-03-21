import 'dart:convert';

class Section {
  final String id;
  final String name;
  final String category;
  final String materialId;
  final double? width;
  final double? depth;
  final String sectionSource;
  final String shapeType;
  final Map<String, dynamic>? metadata;

  const Section({
    required this.id,
    required this.name,
    required this.category,
    required this.materialId,
    required this.width,
    required this.depth,
    this.sectionSource = 'user_defined',
    this.shapeType = 'rectangular',
    this.metadata,
  });

  String? get standardLabel => metadata?['standard_label'] as String?;
  String? get units => metadata?['units'] as String?;
  double? get area => (metadata?['area'] as num?)?.toDouble();
  double? get weight => (metadata?['weight'] as num?)?.toDouble();

  String? get metadataJson {
    final value = metadata;
    if (value == null || value.isEmpty) return null;
    return jsonEncode(value);
  }

  Section copyWith({
    String? id,
    String? name,
    String? category,
    String? materialId,
    double? width,
    double? depth,
    String? sectionSource,
    String? shapeType,
    Map<String, dynamic>? metadata,
  }) {
    return Section(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      materialId: materialId ?? this.materialId,
      width: width ?? this.width,
      depth: depth ?? this.depth,
      sectionSource: sectionSource ?? this.sectionSource,
      shapeType: shapeType ?? this.shapeType,
      metadata: metadata ?? this.metadata,
    );
  }

  static Map<String, dynamic>? decodeMetadata(String? value) {
    if (value == null || value.isEmpty) return null;
    final decoded = jsonDecode(value);
    return decoded is Map<String, dynamic> ? decoded : (decoded as Map).cast<String, dynamic>();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'material_id': materialId,
      'width': width,
      'depth': depth,
      'section_source': sectionSource,
      'shape_type': shapeType,
      'metadata': metadata,
    };
  }
}

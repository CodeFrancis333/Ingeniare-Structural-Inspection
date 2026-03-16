enum ElementType { beam, column, wall }

class Element {
  final String id;
  final String levelId;
  final ElementType type;
  final String startNodeId;
  final String endNodeId;
  final String? tag;
  final String? remarks;
  final String? section;
  final String? material;
  final double? width;
  final double? height;
  final double? thickness;

  const Element({
    required this.id,
    required this.levelId,
    required this.type,
    required this.startNodeId,
    required this.endNodeId,
    required this.tag,
    required this.remarks,
    required this.section,
    required this.material,
    required this.width,
    required this.height,
    required this.thickness,
  });

  Element copyWith({
    String? tag,
    String? remarks,
    String? section,
    String? material,
    double? width,
    double? height,
    double? thickness,
  }) {
    return Element(
      id: id,
      levelId: levelId,
      type: type,
      startNodeId: startNodeId,
      endNodeId: endNodeId,
      tag: tag ?? this.tag,
      remarks: remarks ?? this.remarks,
      section: section ?? this.section,
      material: material ?? this.material,
      width: width ?? this.width,
      height: height ?? this.height,
      thickness: thickness ?? this.thickness,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level_id': levelId,
      'type': type.name,
      'start_node_id': startNodeId,
      'end_node_id': endNodeId,
      'tag': tag,
      'remarks': remarks,
      'section': section,
      'material': material,
      'width': width,
      'height': height,
      'thickness': thickness,
    };
  }
}

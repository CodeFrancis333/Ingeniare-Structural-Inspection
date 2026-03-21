const Object _elementNoChange = Object();

enum ElementType { beam, column, wall, brace, footing }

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
  final double? betaAngle;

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
    required this.betaAngle,
  });

  Element copyWith({
    Object? tag = _elementNoChange,
    Object? remarks = _elementNoChange,
    Object? section = _elementNoChange,
    Object? material = _elementNoChange,
    Object? width = _elementNoChange,
    Object? height = _elementNoChange,
    Object? thickness = _elementNoChange,
    Object? betaAngle = _elementNoChange,
  }) {
    return Element(
      id: id,
      levelId: levelId,
      type: type,
      startNodeId: startNodeId,
      endNodeId: endNodeId,
      tag: identical(tag, _elementNoChange) ? this.tag : tag as String?,
      remarks: identical(remarks, _elementNoChange) ? this.remarks : remarks as String?,
      section: identical(section, _elementNoChange) ? this.section : section as String?,
      material: identical(material, _elementNoChange) ? this.material : material as String?,
      width: identical(width, _elementNoChange) ? this.width : width as double?,
      height: identical(height, _elementNoChange) ? this.height : height as double?,
      thickness: identical(thickness, _elementNoChange) ? this.thickness : thickness as double?,
      betaAngle: identical(betaAngle, _elementNoChange) ? this.betaAngle : betaAngle as double?,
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
      'beta_angle': betaAngle,
    };
  }
}

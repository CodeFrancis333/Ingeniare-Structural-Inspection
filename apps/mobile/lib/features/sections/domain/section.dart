class Section {
  final String id;
  final String name;
  final String category; // beam/column/wall/slab
  final String materialId;
  final double? width;
  final double? depth;

  const Section({
    required this.id,
    required this.name,
    required this.category,
    required this.materialId,
    required this.width,
    required this.depth,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'material_id': materialId,
      'width': width,
      'depth': depth,
    };
  }
}

class Level {
  final String id;
  final String name;
  final double elevation;
  final int sortOrder;

  const Level({
    required this.id,
    required this.name,
    required this.elevation,
    required this.sortOrder,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'elevation': elevation,
      'sort_order': sortOrder,
    };
  }
}

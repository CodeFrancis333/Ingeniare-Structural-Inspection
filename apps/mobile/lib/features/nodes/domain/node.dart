class Node {
  final String id;
  final String levelId;
  final double x;
  final double y;

  const Node({
    required this.id,
    required this.levelId,
    required this.x,
    required this.y,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level_id': levelId,
      'x': x,
      'y': y,
    };
  }
}

class Material {
  final String id;
  final String name;
  final String type;
  final String? grade;

  const Material({
    required this.id,
    required this.name,
    required this.type,
    required this.grade,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'grade': grade,
    };
  }
}

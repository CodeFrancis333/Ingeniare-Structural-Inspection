const Object _projectNoChange = Object();

class Project {
  final String id;
  final String name;
  final String? location;
  final String? client;
  final String? structureType;
  final String units;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? activeLevelId;

  const Project({
    required this.id,
    required this.name,
    required this.location,
    required this.client,
    required this.structureType,
    required this.units,
    required this.createdAt,
    required this.updatedAt,
    required this.activeLevelId,
  });

  Project copyWith({
    String? id,
    String? name,
    Object? location = _projectNoChange,
    Object? client = _projectNoChange,
    Object? structureType = _projectNoChange,
    String? units,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? activeLevelId = _projectNoChange,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      location: identical(location, _projectNoChange) ? this.location : location as String?,
      client: identical(client, _projectNoChange) ? this.client : client as String?,
      structureType: identical(structureType, _projectNoChange) ? this.structureType : structureType as String?,
      units: units ?? this.units,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      activeLevelId: identical(activeLevelId, _projectNoChange) ? this.activeLevelId : activeLevelId as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'client': client,
      'structure_type': structureType,
      'units': units,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'active_level_id': activeLevelId,
    };
  }
}

import 'dart:async';

import '../domain/project.dart';
import 'project_repository.dart';

class InMemoryProjectRepository implements ProjectRepository {
  InMemoryProjectRepository({List<Project>? seed}) {
    if (seed != null) {
      _projects.addAll(seed);
    }
  }

  final List<Project> _projects = <Project>[];
  final StreamController<List<Project>> _controller = StreamController.broadcast();

  @override
  Stream<List<Project>> watchProjects() async* {
    yield List<Project>.unmodifiable(_projects);
    yield* _controller.stream;
  }

  @override
  Future<Project?> getById(String id) async {
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  @override
  Future<void> create(Project project) async {
    _projects.insert(0, project);
    _controller.add(List<Project>.unmodifiable(_projects));
  }

  @override
  Future<void> update(Project project) async {
    final index = _projects.indexWhere((p) => p.id == project.id);
    if (index == -1) return;
    _projects[index] = project;
    _controller.add(List<Project>.unmodifiable(_projects));
  }

  @override
  Future<void> delete(String id) async {
    _projects.removeWhere((p) => p.id == id);
    _controller.add(List<Project>.unmodifiable(_projects));
  }

  @override
  Future<Project> duplicate(Project project) async {
    final now = DateTime.now();
    final copy = Project(
      id: now.microsecondsSinceEpoch.toString(),
      name: 'Copy of ${project.name}',
      location: project.location,
      client: project.client,
      structureType: project.structureType,
      units: project.units,
      createdAt: now,
      updatedAt: now,
      activeLevelId: project.activeLevelId,
    );
    _projects.insert(0, copy);
    _controller.add(List<Project>.unmodifiable(_projects));
    return copy;
  }
}

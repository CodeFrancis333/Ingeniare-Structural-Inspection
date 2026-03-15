import '../domain/project.dart';

abstract class ProjectRepository {
  Stream<List<Project>> watchProjects();
  Future<Project?> getById(String id);
  Future<void> create(Project project);
  Future<void> update(Project project);
  Future<void> delete(String id);
  Future<Project> duplicate(Project project);
}

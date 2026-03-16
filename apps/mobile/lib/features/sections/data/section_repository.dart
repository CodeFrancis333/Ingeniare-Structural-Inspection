import '../domain/section.dart';

abstract class SectionRepository {
  Stream<List<Section>> watchSections(String projectId);
  Future<void> create(Section section, String projectId);
}

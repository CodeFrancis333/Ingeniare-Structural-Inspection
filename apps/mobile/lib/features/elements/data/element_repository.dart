import '../domain/element.dart';

abstract class ElementRepository {
  Stream<List<Element>> watchElements(String projectId, String levelId);
  Future<void> create(Element element, String projectId);
  Future<void> update(Element element, String projectId);
  Future<void> delete(String id, String projectId);
}

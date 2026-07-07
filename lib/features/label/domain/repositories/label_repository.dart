import '../entities/label.dart';

abstract class LabelRepository {
  Future<List<Label>> getLabels();
  Future<Label?> getLabelById(String id);
  Future<void> createLabel(Label label);
  Future<void> updateLabel(Label label);
  Future<void> deleteLabel(String id);
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/label/data/repositories/label_repository_impl.dart';
import '../../features/label/domain/entities/label.dart';
import '../../features/label/domain/repositories/label_repository.dart';

final labelRepositoryProvider = Provider<LabelRepository>((ref) {
  return LabelRepositoryImpl();
});

class LabelListNotifier extends StateNotifier<AsyncValue<List<Label>>> {
  final LabelRepository _repository;

  LabelListNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadLabels();
  }

  Future<void> loadLabels() async {
    state = const AsyncValue.loading();
    try {
      final labels = await _repository.getLabels();
      state = AsyncValue.data(labels);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addLabel(Label label) async {
    try {
      await _repository.createLabel(label);
      await loadLabels();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateLabel(Label label) async {
    try {
      await _repository.updateLabel(label);
      await loadLabels();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteLabel(String id) async {
    try {
      await _repository.deleteLabel(id);
      await loadLabels();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final labelListProvider =
    StateNotifierProvider<LabelListNotifier, AsyncValue<List<Label>>>((ref) {
  final repository = ref.watch(labelRepositoryProvider);
  return LabelListNotifier(repository);
});

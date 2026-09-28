import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/packing/presentation/packing_controller.dart';

void main() {
  test('packing item preserves the backend contract', () {
    final item = PackingItem.fromJson(const {
      'id': 'base-documents',
      'name': 'Documents',
      'tag': 'Essentials',
      'completed': true,
      'isCustom': false,
    });

    expect(item.id, 'base-documents');
    expect(item.completed, isTrue);
    expect(item.toJson(), {
      'id': 'base-documents',
      'name': 'Documents',
      'tag': 'Essentials',
      'completed': true,
      'isCustom': false,
    });
  });

  test('copyWith only changes completion state', () {
    const item = PackingItem(
      id: 'custom-1',
      name: 'Camera',
      tag: 'Personal',
      completed: false,
      isCustom: true,
    );

    final completed = item.copyWith(completed: true);

    expect(completed.completed, isTrue);
    expect(completed.name, item.name);
    expect(completed.isCustom, isTrue);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_taskhub/models/task_model.dart';

void main() {
  group('Task Model Serialization', () {
    test('fromJson creates a Task with correct properties', () {
      final json = {
        'id': 1,
        'user_id': 'user-123',
        'title': 'Test Task',
        'description': 'A test description',
        'status': 'pending',
        'due_date': '2026-04-01T00:00:00.000Z',
        'created_at': '2026-03-27T12:00:00.000Z',
      };

      final task = Task.fromJson(json);

      expect(task.id, '1');
      expect(task.userId, 'user-123');
      expect(task.title, 'Test Task');
      expect(task.description, 'A test description');
      expect(task.status, 'pending');
      expect(task.isCompleted, false);
      expect(task.dueDate, isNotNull);
      expect(task.dueDate!.year, 2026);
      expect(task.dueDate!.month, 4);
      expect(task.dueDate!.day, 1);
    });

    test('toJson returns correct map', () {
      final task = Task(
        id: '1',
        userId: 'user-123',
        title: 'Test Task',
        description: 'A test description',
        status: 'completed',
        dueDate: DateTime(2026, 4, 1),
        createdAt: DateTime(2026, 3, 27),
      );

      final json = task.toJson();

      expect(json['user_id'], 'user-123');
      expect(json['title'], 'Test Task');
      expect(json['description'], 'A test description');
      expect(json['status'], 'completed');
      expect(json['due_date'], isNotNull);
    });

    test('fromJson/toJson roundtrip preserves data', () {
      final original = Task(
        id: '42',
        userId: 'uid-abc',
        title: 'Roundtrip Task',
        description: 'Test roundtrip',
        status: 'pending',
        dueDate: DateTime(2026, 6, 15),
        createdAt: DateTime(2026, 3, 27),
      );

      final json = original.toJson();
      // Simulate what Supabase returns
      json['id'] = 42;
      json['created_at'] = original.createdAt.toIso8601String();

      final restored = Task.fromJson(json);

      expect(restored.userId, original.userId);
      expect(restored.title, original.title);
      expect(restored.description, original.description);
      expect(restored.status, original.status);
    });

    test('copyWith creates modified copy', () {
      final task = Task(
        id: '1',
        userId: 'user-123',
        title: 'Original',
        status: 'pending',
        createdAt: DateTime(2026, 3, 27),
      );

      final modified = task.copyWith(title: 'Modified', status: 'completed');

      expect(modified.title, 'Modified');
      expect(modified.status, 'completed');
      expect(modified.id, '1'); // unchanged
      expect(modified.userId, 'user-123'); // unchanged
    });

    test('isCompleted returns correct value', () {
      final pending = Task(
        id: '1',
        userId: 'u',
        title: 'T',
        status: 'pending',
        createdAt: DateTime.now(),
      );
      final completed = Task(
        id: '2',
        userId: 'u',
        title: 'T',
        status: 'completed',
        createdAt: DateTime.now(),
      );

      expect(pending.isCompleted, false);
      expect(completed.isCompleted, true);
    });

    test('fromJson handles null optional fields', () {
      final json = {
        'id': 1,
        'user_id': 'user-123',
        'title': 'Minimal Task',
        'created_at': '2026-03-27T12:00:00.000Z',
      };

      final task = Task.fromJson(json);

      expect(task.description, isNull);
      expect(task.dueDate, isNull);
      expect(task.status, 'pending'); // default
    });
  });
}

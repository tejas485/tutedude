import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/todo_model.dart';
import '../../encryption/crypto_service.dart';
import '../notification_service.dart';

class TaskDbModule {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> addTodo({
    required String title,
    String? groupId,
    String? location,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? reminderTime,
    required String priority,
    required String uid,
    required String name,
  }) async {
    final doc = _db.collection('todos').doc();
    await doc.set({
      'title': CryptoService.encrypt(title),
      'location': location != null && location.trim().isNotEmpty
          ? CryptoService.encrypt(location.trim())
          : null,
      'isCompleted': false,
      'createdBy': uid,
      'createdByName': CryptoService.encrypt(name),
      'groupId': groupId,
      'startTime': startTime != null ? Timestamp.fromDate(startTime) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime) : null,
      'reminderTime': reminderTime != null
          ? Timestamp.fromDate(reminderTime)
          : null,
      'reminderEnabled': reminderTime != null,
      'timestamp': FieldValue.serverTimestamp(),
      'comments': [],
      'priority': priority,
      'progress': 0,
      'triggeredMilestones': <String>[],
    });

    if (reminderTime != null) {
      try {
        await NotificationService.instance.scheduleTaskReminder(
          taskId: doc.id,
          taskTitle: title,
          reminderTime: reminderTime,
        );
      } catch (error, stackTrace) {
        // The task remains safely stored in Firestore even if the OS denies
        // notification scheduling. Avoid crashing task creation.
        debugPrint('Could not schedule reminder for ${doc.id}: $error');
        debugPrintStack(stackTrace: stackTrace);
        throw StateError(
          'Task saved, but its reminder could not be scheduled: $error',
        );
      }
    }
  }

  Future<void> addTaskComment(
    String todoId,
    String commentText,
    String name,
  ) async {
    if (commentText.trim().isEmpty) return;
    final commentMap = {
      'author': name,
      'text': CryptoService.encrypt(commentText.trim()),
      'time': DateTime.now().toString().substring(11, 16),
    };
    await _db.collection('todos').doc(todoId).update({
      'comments': FieldValue.arrayUnion([commentMap]),
    });
  }

  Future<void> updateTaskProgress(String todoId, int progress) async {
    final value = progress.clamp(0, 100).toInt();
    await _db.collection('todos').doc(todoId).update({
      'progress': value,
      'isCompleted': value == 100,
    });
    if (value == 100) {
      await NotificationService.instance.cancelTaskReminder(todoId);
    }
  }

  Future<void> editTaskDetails({
    required String todoId,
    required String newTitle,
    String? newLocation,
    DateTime? newStart,
    DateTime? newEnd,
    DateTime? newReminderTime,
    required String newPriority,
    required int newProgress,
  }) async {
    await _db.collection('todos').doc(todoId).update({
      'title': CryptoService.encrypt(newTitle),
      'location': newLocation != null && newLocation.trim().isNotEmpty
          ? CryptoService.encrypt(newLocation.trim())
          : null,
      'startTime': newStart != null ? Timestamp.fromDate(newStart) : null,
      'endTime': newEnd != null ? Timestamp.fromDate(newEnd) : null,
      'reminderTime': newReminderTime != null
          ? Timestamp.fromDate(newReminderTime)
          : null,
      'reminderEnabled': newReminderTime != null,
      'priority': newPriority,
      'progress': newProgress.clamp(0, 100).toInt(),
      'isCompleted': newProgress >= 100,
      'triggeredMilestones': <String>[],
    });

    await NotificationService.instance.cancelTaskReminder(todoId);
    if (newReminderTime != null && newProgress < 100) {
      try {
        await NotificationService.instance.scheduleTaskReminder(
          taskId: todoId,
          taskTitle: newTitle,
          reminderTime: newReminderTime,
        );
      } catch (error, stackTrace) {
        debugPrint('Could not reschedule reminder for $todoId: $error');
        debugPrintStack(stackTrace: stackTrace);
        throw StateError(
          'Task updated, but its reminder could not be scheduled: $error',
        );
      }
    }
  }

  Stream<List<TodoModel>> searchTasksLocally(
    String? groupId,
    String keyword,
    String uid,
  ) {
    Query query = _db.collection('todos');
    if (groupId != null) {
      query = query.where('groupId', isEqualTo: groupId);
    } else {
      query = query
          .where('createdBy', isEqualTo: uid)
          .where('groupId', isNull: true);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => TodoModel.fromDocument(doc)).where((
        todo,
      ) {
        final clearTitle = CryptoService.decrypt(todo.title).toLowerCase();
        final clearLocation = CryptoService.decrypt(
          todo.location ?? '',
        ).toLowerCase();
        final matchTerm = keyword.trim().toLowerCase();
        return clearTitle.contains(matchTerm) ||
            clearLocation.contains(matchTerm);
      }).toList();
    });
  }
}

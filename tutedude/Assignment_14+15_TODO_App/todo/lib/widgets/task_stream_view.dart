import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/app_error_messages.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/todo_model.dart';
import '../encryption/crypto_service.dart';
import 'task_dialogs.dart';

class TaskStreamView extends StatefulWidget {
  final String? selectedGroupId;
  final String searchKeyword;

  const TaskStreamView({
    super.key,
    required this.selectedGroupId,
    required this.searchKeyword,
  });

  @override
  State<TaskStreamView> createState() => _TaskStreamViewState();
}

class _TaskStreamViewState extends State<TaskStreamView> {
  final DatabaseService _dbService = DatabaseService();
  final _commentController = TextEditingController();
  final Map<String, double> _pendingProgress = {};

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _computeLiveTickerString(DateTime? startTime, DateTime? endTime) {
    if (startTime == null && endTime == null) return "No deadline set";
    if (startTime == null && endTime != null) {
      final due = endTime.toLocal();
      final formatted =
          '${due.day.toString().padLeft(2, '0')} ${_monthName(due.month)} ${due.year}, ${TimeOfDay.fromDateTime(due).format(context)}';
      return endTime.isBefore(DateTime.now())
          ? 'Overdue · Due $formatted'
          : 'Due $formatted';
    }
    final start = startTime;
    if (start == null) return 'No deadline set';
    final now = DateTime.now();
    final difference = start.difference(now);

    if (difference.isNegative) {
      if (endTime != null) {
        final due = endTime.toLocal();
        final dueText =
            'Due ${due.day.toString().padLeft(2, '0')} ${_monthName(due.month)} ${due.year}, ${TimeOfDay.fromDateTime(due).format(context)}';
        return endTime.isBefore(now)
            ? 'Overdue · $dueText'
            : '🏃 In progress · $dueText';
      }
      return "🏃 Task In Progress (${difference.abs().inMinutes}m ago)";
    }

    final int days = difference.inDays;
    final int hours = difference.inHours % 24;
    final int minutes = difference.inMinutes % 60;
    final int seconds = difference.inSeconds % 60;

    final countdown = days > 0
        ? "⏳ Starts in $days days, ${hours}h"
        : "⏳ Starts in ${hours}h ${minutes}m ${seconds}s";
    if (endTime == null) return countdown;
    final due = endTime.toLocal();
    final dueLabel =
        'Due ${due.day.toString().padLeft(2, '0')} ${_monthName(due.month)} ${due.year}, ${TimeOfDay.fromDateTime(due).format(context)}';
    return endTime.isBefore(now)
        ? '$countdown · Overdue'
        : '$countdown · $dueLabel';
  }

  String _monthName(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];

  @override
  Widget build(BuildContext context) {
    final Stream<List<TodoModel>> taskStream =
        widget.searchKeyword.trim().isNotEmpty
        ? _dbService.searchTasksLocally(
            widget.selectedGroupId,
            widget.searchKeyword,
          )
        : (widget.selectedGroupId == null
              ? _dbService.privateTodos
              : _dbService.groupTodos(widget.selectedGroupId!));

    return StreamBuilder<List<TodoModel>>(
      stream: taskStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Could not load tasks. Check your connection and Firestore permissions.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final tasks = snapshot.data ?? [];
        if (tasks.isEmpty) {
          return const Center(
            child: Text('No allocations found matching filters.'),
          );
        }

        final double width = MediaQuery.of(context).size.width;
        int crossAxisCount = 1;
        if (width >= 768 && width < 1200) crossAxisCount = 2;
        if (width >= 1200) crossAxisCount = 3;

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 12,
            // Mobile task cards contain completion, priority, metadata,
            // progress controls and the deadline row. Give them extra height
            // on narrow screens to avoid RenderFlex bottom overflow.
            mainAxisExtent: width < 600 ? 368 : 320,
          ),
          itemCount: tasks.length,
          itemBuilder: (context, idx) {
            final todo = tasks[idx];
            return _buildDynamicTaskTileCard(todo);
          },
        );
      },
    );
  }

  Widget _buildDynamicTaskTileCard(TodoModel todo) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isOwner = todo.createdBy == currentUid;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: todo.isCompleted,
                  onChanged: (value) async {
                    if (value == null) return;
                    try {
                      await _dbService.updateTodoStatus(todo.id, value);
                    } catch (error) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppErrorMessages.from(
                                error,
                                fallback:
                                    'We could not update this task. Please try again.',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                Expanded(
                  child: Text(
                    todo.isCompleted ? 'Completed' : 'Mark as complete',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: todo.isCompleted ? Colors.green : Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: todo.priority == 'High'
                        ? Colors.redAccent.withValues(alpha: 0.1)
                        : Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    todo.priority,
                    style: TextStyle(
                      color: todo.priority == 'High'
                          ? Colors.red
                          : Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                if (isOwner)
                  IconButton(
                    icon: const Icon(
                      Icons.edit_note,
                      color: Colors.deepPurple,
                      size: 24,
                    ),
                    tooltip: 'Modify Task Attributes (Owner Privilege)',
                    onPressed: () {
                      TaskDialogs.showEditTaskModal(context, todo, (
                        title,
                        loc,
                        start,
                        end,
                        reminder,
                        priority,
                        progress,
                      ) async {
                        try {
                          await _dbService.editTaskDetails(
                            todoId: todo.id,
                            newTitle: title,
                            newLocation: loc,
                            newStart: start,
                            newEnd: end,
                            newReminderTime: reminder,
                            newPriority: priority,
                            newProgress: progress,
                          );
                        } catch (error) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppErrorMessages.from(
                                    error,
                                    fallback:
                                        'We could not save your task changes. Please try again.',
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      });
                    },
                  )
                else
                  const Tooltip(
                    message:
                        'Read-only parameter assignment: restricted to allocation creator.',
                    child: Icon(
                      Icons.lock_person,
                      size: 18,
                      color: Colors.grey,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              CryptoService.decrypt(todo.title),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '📍 ${CryptoService.decrypt(todo.location ?? "Digital Hub")}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              maxLines: 1,
            ),
            if (todo.reminderEnabled && todo.reminderTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      size: 14,
                      color: Colors.deepPurple,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Reminder: ${todo.reminderTime!.toLocal().toString().substring(0, 16)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.deepPurple,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progress',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
                Text('${todo.progress}%', style: const TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: todo.progress / 100,
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
            ),
            if (isOwner && !todo.isCompleted)
              SizedBox(
                height: 30,
                child: Slider(
                  value: _pendingProgress[todo.id] ?? todo.progress.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  onChanged: (value) {
                    setState(() => _pendingProgress[todo.id] = value);
                  },
                  onChangeEnd: (value) async {
                    setState(() => _pendingProgress.remove(todo.id));
                    try {
                      await _dbService.updateTaskProgress(
                        todo.id,
                        value.round(),
                      );
                    } catch (error) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppErrorMessages.from(
                                error,
                                fallback:
                                    'We could not update task progress. Please try again.',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            const Spacer(),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _computeLiveTickerString(todo.startTime, todo.endTime),
                    // FIXED: Replaced invalid w640 with standard FontWeight.w600
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.deepPurple,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isOwner)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_sweep,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    onPressed: () async {
                      bool confirm = await TaskDialogs.confirmAction(
                        context,
                        "Confirm Delete",
                        "Remove this task from team workspaces permanently?",
                      );
                      if (confirm) _dbService.deleteTodo(todo.id);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

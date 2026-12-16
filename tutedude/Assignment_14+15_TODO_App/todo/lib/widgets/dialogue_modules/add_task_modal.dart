import 'package:flutter/material.dart';
import 'confirmation_dialog.dart';

class AddTaskModal extends StatefulWidget {
  final Future<void> Function(
    String title,
    String? location,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? reminderTime,
    String priority,
  )
  onSave;

  const AddTaskModal({super.key, required this.onSave});

  static void show(
    BuildContext context,
    Future<void> Function(
      String title,
      String? location,
      DateTime? startTime,
      DateTime? endTime,
      DateTime? reminderTime,
      String priority,
    )
    onSave,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskModal(onSave: onSave),
    );
  }

  @override
  State<AddTaskModal> createState() => _AddTaskModalState();
}

class _AddTaskModalState extends State<AddTaskModal> {
  final _titleCtrl = TextEditingController();
  final _locCtrl = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  DateTime? _reminder;
  bool _reminderEnabled = false;
  String _selectedPriority = 'Medium';

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime({
    DateTime? initial,
    bool requireFuture = false,
  }) async {
    // Capture the messenger before awaiting date/time pickers.
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final seed = initial != null && initial.isAfter(now)
        ? initial
        : now.add(const Duration(minutes: 5));
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(seed.year, seed.month, seed.day),
      firstDate: requireFuture
          ? DateTime(now.year, now.month, now.day)
          : DateTime(now.year - 1, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(seed),
    );
    if (time == null || !mounted) return null;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (requireFuture && !selected.isAfter(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a reminder time in the future.')),
      );
      return null;
    }
    return selected;
  }

  String _format(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}  ${TimeOfDay.fromDateTime(value).format(context)}';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Create New Task',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Task Title *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _locCtrl,
                decoration: const InputDecoration(
                  labelText: 'Location (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedPriority,
                decoration: const InputDecoration(
                  labelText: 'Task Priority',
                  border: OutlineInputBorder(),
                ),
                items: ['High', 'Medium', 'Low']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) =>
                    setState(() => _selectedPriority = val ?? 'Medium'),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _start == null
                      ? 'Set task start time (optional)'
                      : 'Starts: ${_format(_start!)}',
                ),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final selected = await _pickDateTime(initial: _start);
                  if (selected != null && mounted) {
                    setState(() {
                      _start = selected;
                      if (_end != null && !_end!.isAfter(selected)) _end = null;
                    });
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _end == null
                      ? 'No deadline (optional)'
                      : 'Deadline: ${_format(_end!)}',
                ),
                trailing: const Icon(Icons.av_timer),
                onTap: () async {
                  final selected = await _pickDateTime(initial: _end ?? _start);
                  if (selected == null || !context.mounted) return;
                  if (_start != null && !selected.isAfter(_start!)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Deadline must be after the start time.'),
                      ),
                    );
                    return;
                  }
                  setState(() => _end = selected);
                },
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable reminder'),
                subtitle: const Text(
                  'Show a notification at the selected date and time.',
                ),
                value: _reminderEnabled,
                onChanged: (value) async {
                  if (!value) {
                    setState(() {
                      _reminderEnabled = false;
                      _reminder = null;
                    });
                    return;
                  }
                  final selected = await _pickDateTime(
                    initial: _reminder ?? _start,
                    requireFuture: true,
                  );
                  if (selected != null && mounted) {
                    setState(() {
                      _reminderEnabled = true;
                      _reminder = selected;
                    });
                  }
                },
              ),
              if (_reminderEnabled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(
                    _reminder == null
                        ? 'Choose reminder date & time'
                        : _format(_reminder!),
                  ),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () async {
                    final selected = await _pickDateTime(
                      initial: _reminder,
                      requireFuture: true,
                    );
                    if (selected != null && mounted) {
                      setState(() => _reminder = selected);
                    }
                  },
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add_task),
                  label: const Text('Save Task'),
                  onPressed: () async {
                    if (_titleCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a task title.')),
                      );
                      return;
                    }
                    if (_reminderEnabled && _reminder == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Choose a reminder date and time.'),
                        ),
                      );
                      return;
                    }
                    if (_reminder != null &&
                        !_reminder!.isAfter(DateTime.now())) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Reminder time must be in the future.'),
                        ),
                      );
                      return;
                    }
                    final confirm = await ConfirmationDialog.show(
                      context,
                      'Confirm Task',
                      'Save this task and its reminder?',
                    );
                    if (!context.mounted || !confirm) return;
                    await widget.onSave(
                      _titleCtrl.text.trim(),
                      _locCtrl.text.trim(),
                      _start,
                      _end,
                      _reminderEnabled ? _reminder : null,
                      _selectedPriority,
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

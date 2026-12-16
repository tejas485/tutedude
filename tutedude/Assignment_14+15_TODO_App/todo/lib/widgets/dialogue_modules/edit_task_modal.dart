import 'package:flutter/material.dart';
import '../../models/todo_model.dart';
import '../../encryption/crypto_service.dart';
import 'confirmation_dialog.dart';

class EditTaskModal extends StatefulWidget {
  final TodoModel todo;
  final Future<void> Function(
    String title,
    String? location,
    DateTime? startTime,
    DateTime? endTime,
    DateTime? reminderTime,
    String priority,
    int progress,
  )
  onUpdate;

  const EditTaskModal({super.key, required this.todo, required this.onUpdate});

  static void show(
    BuildContext context,
    TodoModel todo,
    Future<void> Function(
      String title,
      String? location,
      DateTime? startTime,
      DateTime? endTime,
      DateTime? reminderTime,
      String priority,
      int progress,
    )
    onUpdate,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => EditTaskModal(todo: todo, onUpdate: onUpdate),
    );
  }

  @override
  State<EditTaskModal> createState() => _EditTaskModalState();
}

class _EditTaskModalState extends State<EditTaskModal> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _locCtrl;
  DateTime? _start;
  DateTime? _end;
  DateTime? _reminder;
  late bool _reminderEnabled;
  late String _selectedPriority;
  late double _progress;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(
      text: CryptoService.decrypt(widget.todo.title),
    );
    _locCtrl = TextEditingController(
      text: CryptoService.decrypt(widget.todo.location ?? ''),
    );
    _start = widget.todo.startTime;
    _end = widget.todo.endTime;
    _reminder = widget.todo.reminderTime;
    _reminderEnabled = widget.todo.reminderEnabled && _reminder != null;
    _selectedPriority = widget.todo.priority;
    _progress = widget.todo.progress.toDouble();
  }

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
                'Edit Task',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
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
                  labelText: 'Priority Level',
                  border: OutlineInputBorder(),
                ),
                items: ['High', 'Medium', 'Low']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) =>
                    setState(() => _selectedPriority = val ?? 'Medium'),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Task progress',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text('${_progress.round()}%'),
                ],
              ),
              Slider(
                value: _progress,
                min: 0,
                max: 100,
                divisions: 20,
                label: '${_progress.round()}%',
                onChanged: (value) => setState(() => _progress = value),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _start == null
                      ? 'Set Start Time (optional)'
                      : 'Starts: ${_format(_start!)}',
                ),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final v = await _pickDateTime(initial: _start);
                  if (v != null && mounted) setState(() => _start = v);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _end == null ? 'No deadline' : 'Deadline: ${_format(_end!)}',
                ),
                trailing: const Icon(Icons.av_timer),
                onTap: () async {
                  final v = await _pickDateTime(initial: _end ?? _start);
                  if (v != null && mounted) setState(() => _end = v);
                },
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable reminder'),
                subtitle: const Text(
                  'Schedule a device notification for this task.',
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
                  final v = await _pickDateTime(
                    initial: _reminder ?? _start,
                    requireFuture: true,
                  );
                  if (v != null && mounted) {
                    setState(() {
                      _reminderEnabled = true;
                      _reminder = v;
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
                    final v = await _pickDateTime(
                      initial: _reminder,
                      requireFuture: true,
                    );
                    if (v != null && mounted) setState(() => _reminder = v);
                  },
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_titleCtrl.text.trim().isEmpty) return;
                    if (_reminderEnabled &&
                        (_reminder == null ||
                            !_reminder!.isAfter(DateTime.now()))) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Choose a future reminder date and time.',
                          ),
                        ),
                      );
                      return;
                    }
                    final confirm = await ConfirmationDialog.show(
                      context,
                      'Confirm Update',
                      'Save the task changes and update its reminder?',
                    );
                    if (!context.mounted || !confirm) return;
                    await widget.onUpdate(
                      _titleCtrl.text.trim(),
                      _locCtrl.text.trim(),
                      _start,
                      _end,
                      _reminderEnabled ? _reminder : null,
                      _selectedPriority,
                      _progress.round(),
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

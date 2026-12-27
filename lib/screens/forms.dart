import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../format.dart';
import '../models.dart';

Future<void> showLectureForm(
  BuildContext context,
  AppStore store, {
  Lecture? lecture,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => LectureFormDialog(store: store, lecture: lecture),
  );
}

class LectureFormDialog extends StatefulWidget {
  const LectureFormDialog({super.key, required this.store, this.lecture});

  final AppStore store;
  final Lecture? lecture;

  @override
  State<LectureFormDialog> createState() => _LectureFormDialogState();
}

class _LectureFormDialogState extends State<LectureFormDialog> {
  late final TextEditingController _subject;
  late final TextEditingController _hall;
  late final TextEditingController _note;
  late int _day;
  late int _start;
  late int _end;
  String? _error;

  bool get _isNew => widget.lecture == null;

  @override
  void initState() {
    super.initState();
    final draft = widget.lecture ?? widget.store.newLectureDraft();
    _subject = TextEditingController(
      text: widget.store.subjectById(draft.subjectId)?.name ?? '',
    );
    _hall = TextEditingController(text: draft.hall);
    _note = TextEditingController(text: draft.note);
    _day = draft.day;
    _start = draft.startMin;
    _end = draft.endMin;
  }

  @override
  void dispose() {
    _subject.dispose();
    _hall.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (start) {
        _start = value;
        if (_end <= value) _end = (value + 60).clamp(0, 1439);
      } else {
        _end = value;
      }
    });
  }

  Future<void> _save() async {
    final name = _subject.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'اكتب اسم المادة');
      return;
    }
    if (_end <= _start) {
      setState(() => _error = 'وقت النهاية لازم يكون بعد البداية');
      return;
    }
    final subjectId = widget.store.findOrCreateSubject(name);
    final base = widget.lecture ?? widget.store.newLectureDraft();
    await widget.store.saveLecture(
      Lecture(
        id: base.id,
        subjectId: subjectId,
        day: _day,
        startMin: _start,
        endMin: _end,
        hall: _hall.text.trim(),
        note: _note.text.trim(),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(_isNew ? 'محاضرة جديدة' : 'تعديل المحاضرة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _subject,
              decoration: const InputDecoration(
                labelText: 'المادة',
                hintText: 'مثال: تحليل عددي',
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            Text('اليوم', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < 7; i++)
                  ChoiceChip(
                    label: Text(kDayNames[i]),
                    selected: _day == i,
                    onSelected: (_) => setState(() => _day = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(start: true),
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text('من ${timeLabel(_start)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(start: false),
                    icon: const Icon(Icons.schedule_outlined, size: 18),
                    label: Text('لـ ${timeLabel(_end)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _hall,
              decoration: const InputDecoration(
                labelText: 'القاعة',
                hintText: 'مثال: قاعة 3',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظة',
                hintText: 'أي حاجة تحب تفتكرها',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

Future<void> showTaskForm(
  BuildContext context,
  AppStore store, {
  Task? task,
  DateTime? day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TaskFormSheet(store: store, task: task, day: day),
  );
}

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({super.key, required this.store, this.task, this.day});

  final AppStore store;
  final Task? task;
  final DateTime? day;

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  late final TextEditingController _title;
  late DateTime _due;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _due = widget.task?.dueDate ?? widget.day ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _due = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final base = widget.task ?? widget.store.newTaskDraft(_due);
    await widget.store.saveTask(
      Task(
        id: base.id,
        title: title,
        dueDate: _due,
        done: base.done,
        subjectId: base.subjectId,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.task == null ? 'مهمة جديدة' : 'تعديل المهمة',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'المهمة'),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text('ميعادها: ${shortDate(_due)}'),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: _save, child: const Text('حفظ')),
        ],
      ),
    );
  }
}

Future<void> showTopicForm(
  BuildContext context,
  AppStore store, {
  Topic? topic,
  String? subjectId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        TopicFormDialog(store: store, topic: topic, subjectId: subjectId),
  );
}

class TopicFormDialog extends StatefulWidget {
  const TopicFormDialog({
    super.key,
    required this.store,
    this.topic,
    this.subjectId,
  });

  final AppStore store;
  final Topic? topic;
  final String? subjectId;

  @override
  State<TopicFormDialog> createState() => _TopicFormDialogState();
}

class _TopicFormDialogState extends State<TopicFormDialog> {
  late final TextEditingController _subject;
  late final TextEditingController _title;
  DateTime? _due;
  String? _error;

  @override
  void initState() {
    super.initState();
    final subject = widget.topic?.subjectId ?? widget.subjectId;
    _subject = TextEditingController(
      text: widget.store.subjectById(subject)?.name ?? '',
    );
    _title = TextEditingController(text: widget.topic?.title ?? '');
    _due = widget.topic?.dueDate;
  }

  @override
  void dispose() {
    _subject.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _due = picked);
  }

  Future<void> _save() async {
    final subject = _subject.text.trim();
    final title = _title.text.trim();
    if (subject.isEmpty) {
      setState(() => _error = 'اكتب اسم المادة');
      return;
    }
    if (title.isEmpty) {
      setState(() => _error = 'اكتب اسم النقطة');
      return;
    }
    final subjectId = widget.store.findOrCreateSubject(subject);
    final base = widget.topic;
    await widget.store.saveTopic(
      Topic(
        id: base?.id ?? 'topic-${DateTime.now().microsecondsSinceEpoch}',
        subjectId: subjectId,
        title: title,
        done: base?.done ?? false,
        dueDate: _due,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.topic == null ? 'نقطة جديدة' : 'تعديل النقطة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _subject,
            decoration: const InputDecoration(labelText: 'المادة'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'النقطة'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text(
              _due == null ? 'ميعاد اختياري' : 'ميعادها: ${shortDate(_due!)}',
            ),
          ),
          if (_due != null)
            TextButton(
              onPressed: () => setState(() => _due = null),
              child: const Text('شيل الميعاد'),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

Future<bool> confirmClearAll(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('متأكد؟'),
      content: const Text(
        'هتتمسح كل المحاضرات والمهام والتقدم وإحصائيات المذاكرة. '
        'مش هينفع نرجّعها تاني.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('امسح'),
        ),
      ],
    ),
  );
  return result ?? false;
}

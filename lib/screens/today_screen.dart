import 'package:material_ui/material_ui.dart';

import '../clock.dart';
import '../data/store.dart';
import '../format.dart';
import '../logic/schedule.dart';
import '../logic/stats.dart';
import '../models.dart';
import '../widgets/common.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.store,
    required this.clock,
    required this.onOpenTimer,
  });

  final AppStore store;
  final Clock clock;
  final VoidCallback onOpenTimer;

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final data = store.data;
    final lectures = data.lecturesForDay(dayIndex(now));
    final tasks = data.tasksOn(now);
    final progress = ProgressInfo.overall(data);
    final next = NextLecture.find(data, now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'النهاردة',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateLabel(now),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: onOpenTimer,
              icon: const Icon(Icons.timer_outlined),
              tooltip: 'مؤقت المذاكرة',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'تقدمك العام',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${progress.percent}%',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      progress.total == 0
                          ? 'لسه مفيش نقط متسجلة'
                          : 'خلّصت ${progress.done} من ${progress.total} نقطة',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress.ratio,
                  minHeight: 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'محاضرات النهاردة',
          child: lectures.isEmpty
              ? EmptyState(
                  icon: Icons.free_breakfast_outlined,
                  title: 'مفيش محاضرات النهاردة',
                  subtitle: next == null
                      ? null
                      : 'أقرب محاضرة: ${data.subjectName(next.lecture.subjectId)}'
                            ' · ${dayName(next.lecture.day)}'
                            ' · ${timeLabel(next.lecture.startMin)}',
                )
              : Column(
                  children: [
                    for (final lecture in lectures)
                      LectureTile(
                        lecture: lecture,
                        subjectName: data.subjectName(lecture.subjectId),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'مهام النهاردة',
          child: tasks.isEmpty
              ? const EmptyState(
                  icon: Icons.task_alt_outlined,
                  title: 'مفيش مهام النهاردة',
                  subtitle: 'لو عندك حاجة ناقصة، ضيفها من الزرار تحت',
                )
              : Column(
                  children: [
                    for (final task in tasks)
                      _TaskRow(store: store, task: task),
                  ],
                ),
        ),
      ],
    );
  }
}

class LectureTile extends StatelessWidget {
  const LectureTile({
    super.key,
    required this.lecture,
    required this.subjectName,
    this.onTap,
    this.onLongPress,
  });

  final Lecture lecture;
  final String subjectName;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      if (lecture.hall.trim().isNotEmpty) lecture.hall.trim(),
      if (lecture.note.trim().isNotEmpty) lecture.note.trim(),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    timeLabel(lecture.startMin),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    timeLabel(lecture.endMin),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        details,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.store, required this.task});

  final AppStore store;
  final Task task;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.horizontal,
      background: const _DeleteBackground(alignment: Alignment.centerRight),
      secondaryBackground: const _DeleteBackground(
        alignment: Alignment.centerLeft,
      ),
      onDismissed: (_) {
        final removed = store.removeTask(task.id);
        showUndoSnackBar(
          context,
          'اتمسحت: ${task.title}',
          () => store.restoreTask(removed.task, removed.index),
        );
      },
      child: CheckboxListTile(
        value: task.done,
        onChanged: (value) => store.setTaskDone(task.id, value ?? false),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          task.title,
          style: TextStyle(
            decoration: task.done ? TextDecoration.lineThrough : null,
            color: task.done
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : null,
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.delete_outline,
        color: Theme.of(context).colorScheme.onErrorContainer,
      ),
    );
  }
}

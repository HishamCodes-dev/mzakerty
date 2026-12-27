import 'package:material_ui/material_ui.dart';

import '../clock.dart';
import '../data/store.dart';
import '../format.dart';
import '../logic/stats.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'forms.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.store, required this.clock});

  final AppStore store;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final stats = StudyStats(data.sessions, clock.now());
    final overall = ProgressInfo.overall(data);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'التقدم',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'الخلاصة',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${overall.percent}%',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${overall.done} من ${overall.total} نقطة',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: overall.ratio,
                  minHeight: 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'إحصائيات المذاكرة',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'دقايق النهاردة',
                      value: '${stats.minutesToday}',
                      icon: Icons.today_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'دقايق الأسبوع',
                      value: '${stats.minutesThisWeek}',
                      icon: Icons.date_range_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'أيام متواصلة',
                      value: '${stats.streakDays}',
                      icon: Icons.local_fire_department_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _WeekChart(values: stats.weekBars),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'دقايق لكل مادة',
          child: Builder(
            builder: (context) {
              final perSubject = stats.minutesPerSubject;
              if (perSubject.isEmpty) {
                return const EmptyState(
                  icon: Icons.timer_outlined,
                  title: 'لسه مفيش جلسات مذاكرة',
                  subtitle: 'ابدأ جلسة من مؤقت المذاكرة وهتلاقي حسابها هنا',
                );
              }
              final entries = perSubject.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              return Column(
                children: [
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              data.subjectName(
                                entry.key.isEmpty ? null : entry.key,
                              ),
                            ),
                          ),
                          Text(
                            minutesLabel(entry.value),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'المواد والنقط',
          child: data.subjects.isEmpty
              ? const EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'لسه مفيش مواد',
                  subtitle: 'ضيف محاضرة أو نقطة واسم المادة هيتسجل لوحده',
                )
              : Column(
                  children: [
                    for (final subject in data.subjects)
                      _SubjectBlock(
                        store: store,
                        subjectId: subject.id,
                        name: subject.name,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _SubjectBlock extends StatelessWidget {
  const _SubjectBlock({
    required this.store,
    required this.subjectId,
    required this.name,
  });

  final AppStore store;
  final String subjectId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = store.data;
    final info = ProgressInfo.forSubject(data, subjectId);
    final topics = data.topics.where((t) => t.subjectId == subjectId).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${info.percent}%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: kAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: info.ratio, minHeight: 8),
          ),
          const SizedBox(height: 4),
          for (final topic in topics)
            Row(
              children: [
                Checkbox(
                  value: topic.done,
                  onChanged: (v) => store.setTopicDone(topic.id, v ?? false),
                ),
                Expanded(
                  child: Text(
                    topic.title,
                    style: TextStyle(
                      decoration: topic.done ? TextDecoration.lineThrough : null,
                      color: topic.done
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                ),
                if (topic.dueDate != null)
                  Text(
                    shortDate(topic.dueDate!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                IconButton(
                  onPressed: () => showTopicForm(
                    context,
                    store,
                    topic: topic,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'تعديل',
                ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showTopicForm(
                context,
                store,
                subjectId: subjectId,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('نقطة'),
            ),
          ),
          Divider(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = values.fold<int>(0, (a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 132,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          values[i] == 0 ? '' : '${values[i]}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: maxValue == 0
                              ? 4
                              : 4 + (62 * values[i] / maxValue),
                          decoration: BoxDecoration(
                            color: values[i] == 0
                                ? theme.colorScheme.surfaceContainerHighest
                                : kAccent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kDayShort[i],
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

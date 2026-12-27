import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../format.dart';
import '../widgets/common.dart';
import 'forms.dart';
import 'today_screen.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'الجدول',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, height: 1.35),
        ),
        const SizedBox(height: 4),
        Text(
          'اضغط على المحاضرة تعدّلها، وامسك فيها تحذفها',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        for (var day = 0; day < 7; day++) ...[
          SectionCard(
            title: kDayNames[day],
            child: Builder(
              builder: (context) {
                final lectures = data.lecturesForDay(day);
                if (lectures.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'مفيش محاضرات',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final lecture in lectures)
                      LectureTile(
                        lecture: lecture,
                        subjectName: data.subjectName(lecture.subjectId),
                        onTap: () => showLectureForm(
                          context,
                          store,
                          lecture: lecture,
                        ),
                        onLongPress: () => _delete(context, lecture.id),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  void _delete(BuildContext context, String lectureId) {
    final removed = store.removeLecture(lectureId);
    showUndoSnackBar(
      context,
      'اتشالت محاضرة ${store.data.subjectName(removed.lecture.subjectId)}',
      () => store.restoreLecture(removed.lecture, removed.index),
    );
  }
}

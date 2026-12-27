import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../clock.dart';
import '../data/backup.dart';
import '../data/store.dart';
import '../format.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'forms.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.clock,
    required this.scheduler,
  });

  final AppStore store;
  final Clock clock;
  final ReminderScheduler scheduler;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final now = widget.clock.now();
      final contents = BackupService.encode(widget.store.data, now);
      final uri = await FilePicker.saveFile(
        fileName: BackupService.suggestedFileName(now),
        bytes: utf8.encode(contents),
        mimeType: 'application/json',
        dialogTitle: 'احفظ النسخة الاحتياطية',
      );
      if (!mounted) return;
      if (uri != null) _toast('اتحفظت النسخة الاحتياطية');
    } catch (_) {
      if (mounted) _toast('معرفتش أحفظ الملف، جرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'اختار ملف النسخة الاحتياطية',
      );
      if (files.isEmpty) return;
      final bytes = await files.first.xFile.readAsBytes();
      final raw = utf8.decode(bytes, allowMalformed: true);

      final BackupPreview preview;
      try {
        preview = BackupService.preview(raw);
      } on BackupException catch (e) {
        if (mounted) _toast(e.message);
        return;
      }

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('الملف فيه'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(preview.summary),
              if (preview.exportedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  'اتعملت في ${dateLabel(preview.exportedAt!.toLocal())}',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              const Text('الاسترجاع هيمسح البيانات الحالية ويحط مكانها اللي في الملف.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('استرجع'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final restored = BackupService.decode(raw);
      await widget.store.replaceAll(restored);
      await widget.scheduler.syncLectures(
        widget.store.data,
        widget.store.data.settings,
      );
      if (mounted) _toast('تم استرجاع النسخة الاحتياطية');
    } on BackupException catch (e) {
      if (mounted) _toast(e.message);
    } catch (_) {
      if (mounted) _toast('معرفتش أقرا الملف ده');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await confirmClearAll(context);
    if (!confirmed) return;
    await widget.store.clearAll();
    await widget.scheduler.syncLectures(
      widget.store.data,
      widget.store.data.settings,
    );
    if (mounted) _toast('اتمسحت كل البيانات');
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.store.data.settings;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'الإعدادات',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'التذكيرات',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.remindersOn,
                onChanged: (value) async {
                  await widget.store.updateSettings(
                    (s) => s.remindersOn = value,
                  );
                  await widget.scheduler.syncLectures(
                    widget.store.data,
                    widget.store.data.settings,
                  );
                },
                title: const Text('تنبيهات المحاضرات'),
                subtitle: const Text('تنبيه قبل المحاضرة بالمدة اللي تختارها'),
              ),
              const SizedBox(height: 6),
              Text('التذكير قبل المحاضرة بـ', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final lead in kLeadChoices)
                    ChoiceChip(
                      label: Text('$lead دقيقة'),
                      selected: settings.leadMinutes == lead,
                      onSelected: (selected) async {
                        if (!selected) return;
                        await widget.store.updateSettings(
                          (s) => s.leadMinutes = lead,
                        );
                        await widget.scheduler.syncLectures(
                          widget.store.data,
                          widget.store.data.settings,
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'الشكل',
          child: RadioGroup<String>(
            groupValue: settings.themeMode,
            onChanged: (value) {
              if (value == null) return;
              widget.store.updateSettings((s) => s.themeMode = value);
            },
            child: Column(
              children: [
                for (final option in const [
                  ('system', 'زي النظام', Icons.brightness_auto_outlined),
                  ('light', 'فاتح', Icons.light_mode_outlined),
                  ('dark', 'غامق', Icons.dark_mode_outlined),
                ])
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: option.$1,
                    title: Text(option.$2),
                    secondary: Icon(option.$3),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'نسخة احتياطية',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'صدّر كل بياناتك في ملف واحد، أو ارجعها من ملف صدّرته قبل كده.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _export,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('تصدير'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _restore,
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('استرجاع'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'البيانات',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'امسح كل المحاضرات والمهام والتقدم وإحصائيات المذاكرة.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _clearAll,
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('امسح كل البيانات'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter_gms_demo/features/signatures/presentation/signature_pad_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/app_responsive_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/signature_preview.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/student_records.dart';
import 'package:flutter_gms_demo/core/models/user_account.dart';
import 'package:flutter_gms_demo/core/models/user_profile.dart';
import 'package:flutter_gms_demo/features/auth/providers/auth_notifier.dart';
import 'package:flutter_gms_demo/features/notifications/providers/notifications_notifier.dart';
import 'package:flutter_gms_demo/features/student_records/providers/student_records_notifier.dart';
import 'package:flutter_gms_demo/features/user_accounts/providers/user_accounts_notifier.dart';

Future<StudentAnecdotal?> showWriteAnecdotalDialog(
  BuildContext context, {
  required UserAccount student,
}) {
  return showResponsiveDialog<StudentAnecdotal>(
    context: context,
    mobileMode: MobileDialogMode.fullScreen,
    maxWidth: 560,
    maxHeight: 720,
    builder: (_, _) => _WriteAnecdotalDialog(student: student),
  );
}

class _WriteAnecdotalDialog extends HookConsumerWidget {
  const _WriteAnecdotalDialog({required this.student});

  final UserAccount student;

  static const categories = [
    'Behavior',
    'Academic',
    'Achievement',
    'Attendance',
    'Other',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserAccount? me = ref.watch(authProvider);
    final List<UserAccount> allUsers = ref.watch(userAccountsProvider);

    final ValueNotifier<String> category = useState<String>(categories.first);
    final ValueNotifier<DateTime> observedAt = useState<DateTime>(
      DateTime.now(),
    );
    final TextEditingController narrativeCtrl = useTextEditingController();
    final ValueNotifier<Map<String, String>> errors =
        useState<Map<String, String>>(const {});
    final ValueNotifier<bool> submitting = useState(false);
    final ValueNotifier<String?> authorSignature = useState<String?>(null);

    Future<void> submit() async {
      final e = <String, String>{};
      if (narrativeCtrl.text.trim().isEmpty) {
        e['narrative'] = 'Narrative is required.';
      }
      if (authorSignature.value == null) {
        e['signature'] = 'You must sign this entry before saving.';
      }
      if (me == null) e['_auth'] = 'Not logged in.';
      if (e.isNotEmpty) {
        errors.value = e;
        return;
      }
      errors.value = const {};
      submitting.value = true;

      final entry = StudentAnecdotal(
        id: 'anec-${DateTime.now().microsecondsSinceEpoch}',
        studentId: student.id,
        authorUserId: me!.id,
        authorFullName: me.fullName,
        observedAt: observedAt.value,
        category: category.value,
        narrative: narrativeCtrl.text.trim(),
        authorSignatureDataUrl: authorSignature.value,
      );

      await ref.read(studentAnecdotalsProvider.notifier).add(entry);

      // Notify: the student and their parents.
      final recipients = <String>{student.id};

      // Parents of this student.
      for (final u in allUsers) {
        final UserProfile p = u.profile;
        if (p is ParentProfile && p.childIds.contains(student.id)) {
          recipients.add(u.id);
        }
      }

      // Never notify the author.
      recipients.remove(me.id);

      if (recipients.isNotEmpty) {
        ref
            .read(appNotificationsProvider.notifier)
            .notifyMany(
              toUserIds: recipients,
              fromUserId: me.id,
              message:
                  'New ${entry.category.toLowerCase()} anecdotal entry '
                  'for ${student.fullName}.',
            );
      }

      submitting.value = false;
      if (context.mounted) Navigator.of(context).pop(entry);
    }

    final bool isCompact =
        AppResponsiveDialog.presentationOf(context) !=
        DialogPresentation.dialog;

    final Widget categoryField = _CategoryField(
      category: category,
      categories: categories,
    );

    final Widget observedOnField = _ObservedOnField(observedAt: observedAt);

    return AppResponsiveDialog(
      title: 'Write anecdotal entry',
      subtitle: student.fullName,
      actions: [
        TextButton(
          onPressed: submitting.value
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: submitting.value ? null : submit,
          child: submitting.value
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save entry'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isCompact) ...[
            categoryField,
            const SizedBox(height: 12),
            observedOnField,
          ] else
            Row(
              children: [
                Expanded(child: categoryField),
                const SizedBox(width: 12),
                Expanded(child: observedOnField),
              ],
            ),
          const SizedBox(height: 12),
          TextField(
            controller: narrativeCtrl,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: 'Narrative',
              hintText:
                  'What did you observe? What was the context, '
                  'and what action did you take?',
              alignLabelWithHint: true,
              errorText: errors.value['narrative'],
            ),
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: InputDecoration(
              errorText: errors.value['signature'],
              contentPadding: EdgeInsets.zero,
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Author signature',
                          style: context.textTheme.titleSmall,
                        ),
                        Text(
                          authorSignature.value == null
                              ? 'Not signed yet.'
                              : 'Signed.',
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (authorSignature.value == null)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final String? dataUrl = await showSignatureDialog(
                          context,
                        );
                        if (dataUrl != null) {
                          authorSignature.value = dataUrl;
                          // Clear the signature error if it was set.
                          if (errors.value['signature'] != null) {
                            final Map<String, String> next = {...errors.value}
                              ..remove('signature');
                            errors.value = next;
                          }
                        }
                      },
                      icon: const Icon(Icons.draw_rounded, size: 18),
                      label: const Text('Sign'),
                    )
                  else
                    Row(
                      children: [
                        SignaturePreview(
                          dataUrl: authorSignature.value!,
                          width: 96,
                          height: 36,
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => authorSignature.value = null,
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ObservedOnField extends StatelessWidget {
  const _ObservedOnField({required this.observedAt});

  final ValueNotifier<DateTime> observedAt;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: observedAt.value,
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (picked != null) observedAt.value = picked;
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Observed on',
          prefixIcon: Icon(Icons.event_rounded),
        ),
        child: Text(_fmtDate(observedAt.value)),
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({required this.category, required this.categories});

  final ValueNotifier<String> category;
  final List<String> categories;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: category.value,
      decoration: const InputDecoration(
        labelText: 'Category',
        prefixIcon: Icon(Icons.label_outline_rounded),
      ),
      items: [
        for (final c in categories) DropdownMenuItem(value: c, child: Text(c)),
      ],
      onChanged: (v) {
        if (v != null) category.value = v;
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/guidance_program.dart';

Future<GuidanceScheduleTag?> showScheduleTagForm(
  BuildContext context, {
  GuidanceScheduleTag? existing,
}) {
  final bool isSmall = MediaQuery.sizeOf(context).width < 720;
  if (isSmall) {
    return showModalBottomSheet<GuidanceScheduleTag>(
      context: context,
      isScrollControlled: true, // Allows sheet to sit cleanly above keyboard
      useSafeArea: true,
      backgroundColor: context.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ScheduleTagFormDialog(existing: existing, isSheet: true),
    );
  }

  return showDialog<GuidanceScheduleTag>(
    context: context,
    builder: (_) => _ScheduleTagFormDialog(existing: existing),
  );
}

class _ScheduleTagFormDialog extends HookWidget {
  const _ScheduleTagFormDialog({this.existing, this.isSheet = false});

  final GuidanceScheduleTag? existing;
  final bool isSheet;

  static const List<String> _palette = [
    '#4CAF50',
    '#2196F3',
    '#F44336',
    '#9C27B0',
    '#FF9800',
    '#795548',
    '#607D8B',
  ];

  @override
  Widget build(BuildContext context) {
    final TextEditingController nameCtrl = useTextEditingController(
      text: existing?.tagName ?? '',
    );
    final ValueNotifier<String> color = useState<String>(
      existing?.color ?? _palette.first,
    );
    final ValueNotifier<String?> error = useState<String?>(null);

    void submit() {
      final String name = nameCtrl.text.trim();
      if (name.isEmpty) {
        error.value = 'Tag name is required.';
        return;
      }
      Navigator.of(context).pop(
        GuidanceScheduleTag(
          id: existing?.id ?? 'gtag-${DateTime.now().microsecondsSinceEpoch}',
          tagName: name,
          color: color.value,
        ),
      );
    }

    final Widget formFields = _FormFields(
      nameCtrl: nameCtrl,
      error: error,
      palette: _palette,
      color: color,
    );

    if (isSheet) {
      return _FormSheet(
        existing: existing,
        formFields: formFields,
        submit: submit,
      );
    }

    return AlertDialog(
      title: Text(existing == null ? 'Add tag' : 'Edit tag'),
      content: formFields,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: submit,
          child: Text(existing == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

class _FormSheet extends StatelessWidget {
  const _FormSheet({
    required this.existing,
    required this.formFields,
    required this.submit,
  });

  final GuidanceScheduleTag? existing;
  final Widget formFields;
  final VoidCallback submit;

  @override
  Widget build(BuildContext context) {
    final double keyboardPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardPadding),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min, // Hugs content when space permits
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag Handle
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.4,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      existing == null ? 'Add Tag' : 'Edit Tag',
                      style: context.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: context.colorScheme.outlineVariant),

            // Form Content: Flexible + SingleChildScrollView prevents any pixel overflow!
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: formFields,
              ),
            ),

            Divider(height: 1, color: context.colorScheme.outlineVariant),

            // Action Buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: submit,
                    child: Text(existing == null ? 'Add' : 'Save'),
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

class _FormFields extends StatelessWidget {
  const _FormFields({
    required this.nameCtrl,
    required this.error,
    required this.palette,
    required this.color,
  });

  final TextEditingController nameCtrl;
  final ValueNotifier<String?> error;
  final List<String> palette;
  final ValueNotifier<String> color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: nameCtrl,
          autofocus: false, // Prevents immediate keyboard squeeze on sheet open
          decoration: InputDecoration(
            labelText: 'Tag name',
            hintText: 'e.g. Guidance Meeting, Assembly',
            errorText: error.value,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Tag Color',
          style: context.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final hex in palette)
              GestureDetector(
                onTap: () => color.value = hex,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _parse(hex),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: color.value == hex
                          ? context.colorScheme.onSurface
                          : Colors.transparent,
                      width: color.value == hex ? 2 : 0,
                    ),
                    boxShadow: color.value == hex
                        ? [
                            BoxShadow(
                              color: _parse(hex).withValues(alpha: 0.4),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: color.value == hex
                      ? const Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }

  static Color _parse(String hex) {
    final String h = hex.replaceFirst('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }
}

import 'package:flutter_gms_demo/shared/widgets/app_responsive_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/guidance_program.dart';

Future<GuidanceScheduleTag?> showScheduleTagForm(
  BuildContext context, {
  GuidanceScheduleTag? existing,
}) {
  return showResponsiveDialog<GuidanceScheduleTag>(
    context: context,
    mobileMode: MobileDialogMode.bottomSheet,
    maxWidth: 440,
    builder: (_, _) => _ScheduleTagFormDialog(existing: existing),
  );
}

class _ScheduleTagFormDialog extends HookWidget {
  const _ScheduleTagFormDialog({this.existing});

  final GuidanceScheduleTag? existing;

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

    return AppResponsiveDialog(
      title: existing == null ? 'Add tag' : 'Edit tag',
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
      child: _FormFields(
        nameCtrl: nameCtrl,
        error: error,
        palette: _palette,
        color: color,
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

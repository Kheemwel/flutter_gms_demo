import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_gms_demo/shared/widgets/app_responsive_dialog.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';

/// Opens a signature pad and returns the resulting data URL
/// (`data:image/png;base64,...`), or `null` if the user cancels.
Future<String?> showSignatureDialog(BuildContext context) async {
  return showResponsiveDialog<String>(
    context: context,
    mobileMode: MobileDialogMode.fullScreen,
    maxWidth: 640,
    maxHeight: 560,
    barrierDismissible: false,
    builder: (_, _) => const _SignaturePadDialog(),
  );
}

class _SignaturePadDialog extends HookWidget {
  const _SignaturePadDialog();

  @override
  Widget build(BuildContext context) {
    final SignatureController controller = useMemoized(
      () => SignatureController(
        penStrokeWidth: 3,
        penColor: context.colorScheme.onSurface,
        exportBackgroundColor: Colors.transparent,
      ),
      [context.colorScheme.onSurface],
    );

    useEffect(() {
      return () => controller.dispose();
    }, [controller]);

    final ValueNotifier<bool> isEmpty = useState(true);
    // Track ink changes to know when the "Save" button should enable.
    useEffect(() {
      void listener() => isEmpty.value = controller.isEmpty;
      controller.addListener(listener);
      return () => controller.removeListener(listener);
    }, [controller]);

    Future<void> save() async {
      if (controller.isEmpty) return;
      final Uint8List? bytes = await controller.toPngBytes();
      if (bytes == null) return;
      final dataUrl = 'data:image/png;base64,${base64Encode(bytes)}';
      if (context.mounted) Navigator.of(context).pop(dataUrl);
    }

    final DialogPresentation presentation = AppResponsiveDialog.presentationOf(
      context,
    );

    final Widget padBox = _PadBox(controller: controller);

    final List<Widget> actionButtons = [
      TextButton.icon(
        onPressed: isEmpty.value ? null : () => controller.clear(),
        icon: const Icon(Icons.undo_rounded),
        label: const Text('Clear'),
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: isEmpty.value ? null : save,
        child: const Text('Save signature'),
      ),
    ];

    if (presentation == DialogPresentation.fullScreen) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
          title: const Text('Sign here'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Draw your signature below with your finger.',
                style: context.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Expanded(child: padBox),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                actionButtons[0],
                const Spacer(),
                actionButtons[1],
                const SizedBox(width: 8),
                actionButtons[2],
              ],
            ),
          ),
        ),
      );
    }

    // Desktop dialog layout
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Sign here', style: context.textTheme.titleLarge),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(
            'Draw your signature below with your finger or mouse.',
            style: context.textTheme.bodySmall,
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: Padding(padding: const EdgeInsets.all(16), child: padBox),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              actionButtons[0],
              const SizedBox(width: 8),
              actionButtons[1],
              const SizedBox(width: 8),
              actionButtons[2],
            ],
          ),
        ),
      ],
    );
  }
}

class _PadBox extends StatelessWidget {
  const _PadBox({required this.controller});

  final SignatureController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.25,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Signature(
        controller: controller,
        backgroundColor: Colors.transparent,
      ),
    );
  }
}

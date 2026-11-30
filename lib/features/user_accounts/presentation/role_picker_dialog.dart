import 'package:flutter_gms_demo/shared/widgets/app_responsive_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/extensions/user_role_x.dart';
import 'package:flutter_gms_demo/core/models/user_role.dart';

/// Shows the role picker; returns the chosen kind, or null on cancel.
Future<RoleKind?> showRolePicker(BuildContext context) {
  return showResponsiveDialog<RoleKind>(
    context: context,
    mobileMode: MobileDialogMode.bottomSheet,
    maxWidth: 480,
    builder: (_, _) => const _RolePickerDialog(),
  );
}

class _RolePickerDialog extends ConsumerWidget {
  const _RolePickerDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppResponsiveDialog(
      title: 'What kind of user?',
      subtitle: 'The role determines what fields you fill in next and what the account can do.',
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final kind in RoleKind.values)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: context.colorScheme.primaryContainer,
                child: Icon(
                  kind.icon,
                  color: context.colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(kind.label),
              subtitle: Text(_blurbFor(kind)),
              onTap: () => Navigator.of(context).pop(kind),
            ),
        ],
      ),
    );
  }

  String _blurbFor(RoleKind kind) => switch (kind) {
    RoleKind.admin => 'Full system access, manages roles and accounts.',
    RoleKind.guidance => 'Approves forms, manages student records.',
    RoleKind.student => 'Views own records, signs own forms.',
    RoleKind.parent => 'Views their children\'s records and forms.',
    RoleKind.teacher => 'Creates form requests for their students.',
    RoleKind.principal => 'Signs and reviews home visitation forms.',
  };
}

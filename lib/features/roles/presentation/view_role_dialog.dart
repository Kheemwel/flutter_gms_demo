import 'package:flutter_gms_demo/shared/widgets/app_responsive_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/privilege.dart';
import 'package:flutter_gms_demo/core/models/role.dart';

class ViewRoleDialog extends ConsumerWidget {
  const ViewRoleDialog({super.key, required this.role});

  final Role role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppResponsiveDialog(
      title: role.name,
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.category_rounded, size: 16),
                label: Text(role.kind.label),
              ),
              Chip(
                avatar: const Icon(Icons.key_rounded, size: 16),
                label: Text('${role.privileges.length} privileges'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final group in PrivilegeGroup.values)
            _GroupTile(group: group, privileges: role.privileges),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.privileges});

  final PrivilegeGroup group;
  final Set<Privilege> privileges;

  @override
  Widget build(BuildContext context) {
    final List<Privilege> members = Privilege.values
        .where((p) => p.group == group && privileges.contains(p))
        .toList();
    if (members.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.label, style: context.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final p in members)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 2),
              child: Row(
                children: [
                  const Icon(Icons.check_rounded, size: 16),
                  const SizedBox(width: 8),
                  Text(p.label, style: context.textTheme.bodyMedium),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

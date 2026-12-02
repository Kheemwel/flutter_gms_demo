import 'package:flutter_gms_demo/core/extensions/user_role_x.dart';
import 'package:flutter_gms_demo/core/models/role.dart';
import 'package:flutter_gms_demo/features/user_accounts/presentation/role_picker_dialog.dart';
import 'package:flutter_gms_demo/features/user_accounts/presentation/user_form_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/app_data_table.dart';
import 'package:flutter_gms_demo/shared/widgets/app_resource_toolbar.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/privilege_x.dart';
import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/privilege.dart';
import 'package:flutter_gms_demo/core/models/user_account.dart';
import 'package:flutter_gms_demo/core/models/user_role.dart';
import 'package:flutter_gms_demo/features/audit_trail/providers/audit_log_notifier.dart';
import 'package:flutter_gms_demo/features/auth/providers/auth_notifier.dart';
import 'package:flutter_gms_demo/features/roles/providers/role_providers.dart';
import 'package:flutter_gms_demo/features/user_accounts/presentation/view_user_dialog.dart';
import 'package:flutter_gms_demo/features/user_accounts/providers/user_accounts_providers.dart';
import 'package:flutter_gms_demo/features/user_accounts/providers/user_accounts_notifier.dart';
import 'package:flutter_gms_demo/shared/widgets/app_confirm_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/app_empty_state.dart';
import 'package:flutter_gms_demo/shared/widgets/app_page_scaffold.dart';
import 'package:flutter_gms_demo/shared/widgets/app_tabs.dart';

class UserAccountsPage extends ConsumerWidget {
  const UserAccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ({int active, int archived}) counts = ref.watch(userCountsProvider);
    final bool canManage =
        ref.can(Privilege.manageRoles) ||
        ref.can(Privilege.admin); // demo permission — adjust later

    return AppPageScaffold(
      title: 'User Accounts',
      subtitle:
          'All users in the system. Archive to hide without deleting; '
          'archived accounts can be restored at any time.',
      primaryAction: canManage
          ? AppPageAction(
              label: 'Add user',
              icon: Icons.person_add_alt_1_rounded,
              onPressed: () => _openAddFlow(context, ref),
            )
          : null,
      secondaryActions: canManage
          ? [
              AppPageAction(
                label: 'Import',
                icon: Icons.upload_file_rounded,
                onPressed: () => _showPlaceholder(context, 'Import CSV'),
              ),
            ]
          : const [],
      child: AppTabs(
        tabs: [
          AppTabSpec(label: 'Active', count: counts.active),
          AppTabSpec(label: 'Archived', count: counts.archived),
        ],
        children: const [
          _UserListView(tab: UserAccountTab.active),
          _UserListView(tab: UserAccountTab.archived),
        ],
      ),
    );
  }

  void _showPlaceholder(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label will land in a later batch.')),
    );
  }

  Future<void> _openAddFlow(BuildContext context, WidgetRef ref) async {
    final RoleKind? kind = await showRolePicker(context);
    if (kind == null || !context.mounted) return;
    final UserAccount? created = await showUserForm(context, kind: kind);
    if (created == null || !context.mounted) return;
    // Record in audit log
    final UserAccount? me = ref.read(authProvider);
    ref
        .read(auditLogsProvider.notifier)
        .log(
          userAccountId: me?.id ?? 'system',
          userFullName: me?.fullName,
          action: 'Create User',
          description:
              'Created ${created.roleId} account '
              '"${created.fullName}" (${created.email})',
        );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('"${created.fullName}" created.')));
  }
}

class _UserListView extends ConsumerStatefulWidget {
  const _UserListView({required this.tab});
  final UserAccountTab tab;

  @override
  ConsumerState<_UserListView> createState() => _UserListViewState();
}

class _UserListViewState extends ConsumerState<_UserListView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final List<UserAccount> users = ref.watch(usersForTabProvider(widget.tab));
    final String search = ref.watch(userAccountSearchProvider);
    final RoleKind? roleFilter = ref.watch(userAccountRoleFilterProvider);
    final bool canManage =
        ref.can(Privilege.manageRoles) || ref.can(Privilege.admin);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResourceToolbar(
          searchHint: 'Search by name or email…',
          initialSearch: search,
          onSearchChanged: (v) =>
              ref.read(userAccountSearchProvider.notifier).state = v,
          inlineFilters: [
            SizedBox(
              width: 200,
              child: _RoleFilterDropdown(
                value: roleFilter,
                onChanged: (v) =>
                    ref.read(userAccountRoleFilterProvider.notifier).state = v,
              ),
            ),
          ],
          activeFilters: [
            if (roleFilter != null)
              AppActiveFilterChip(
                label: 'Role: ${roleFilter.label}',
                onDeleted: () =>
                    ref.read(userAccountRoleFilterProvider.notifier).state =
                        null,
              ),
          ],
          mobileFilterSheetBuilder: (sheetContext) => _RoleFilterDropdown(
            value: roleFilter,
            onChanged: (v) {
              ref.read(userAccountRoleFilterProvider.notifier).state = v;
              Navigator.pop(sheetContext);
            },
          ),
        ),
        const SizedBox(height: 12),
        users.isEmpty
            ? AppEmptyState(
                icon: widget.tab == UserAccountTab.archived
                    ? Icons.archive_outlined
                    : Icons.people_outline_rounded,
                title: widget.tab == UserAccountTab.archived
                    ? 'No archived users'
                    : 'No users found',
                message: search.isEmpty
                    ? widget.tab == UserAccountTab.archived
                          ? 'Users you archive will appear here.'
                          : 'Create your first user to get started.'
                    : 'Try a different search or filter.',
              )
            : _UsersTable(
                users: users,
                isArchivedTab: widget.tab == UserAccountTab.archived,
                canManage: canManage,
              ),
      ],
    );
  }
}

class _RoleFilterDropdown extends StatelessWidget {
  const _RoleFilterDropdown({required this.value, required this.onChanged});

  final RoleKind? value;
  final ValueChanged<RoleKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<RoleKind?>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'Role',
        prefixIcon: Icon(Icons.filter_alt_outlined),
      ),
      items: [
        const DropdownMenuItem<RoleKind?>(
          value: null,
          child: Text('All roles'),
        ),
        for (final kind in RoleKind.values)
          DropdownMenuItem<RoleKind?>(value: kind, child: Text(kind.label)),
      ],
      onChanged: onChanged,
    );
  }
}

class _UsersTable extends ConsumerWidget {
  const _UsersTable({
    required this.users,
    required this.isArchivedTab,
    required this.canManage,
  });

  final List<UserAccount> users;
  final bool isArchivedTab;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppDataTable<UserAccount>(
      columns: [
        AppDataTableColumn(
          label: 'Name',
          sortBy: (u) => u.fullName.toLowerCase(),
        ),
        AppDataTableColumn(
          label: 'Email',
          sortBy: (u) => u.email.toLowerCase(),
        ),
        AppDataTableColumn(
          label: 'Role',
          sortBy: (u) =>
              (ref.read(roleByIdProvider(u.roleId))?.name ?? '').toLowerCase(),
        ),
        AppDataTableColumn(label: 'Last login', sortBy: (u) => u.lastLogin),
        const AppDataTableColumn(label: ''),
      ],
      onRowTap: (u) => _viewUser(context, u),
      mobileTileBuilder: (context, u) {
        final Role? role = ref.watch(roleByIdProvider(u.roleId));
        return ListTile(
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: context.colorScheme.primaryContainer,
            child: Text(
              _initials(u.fullName),
              style: context.textTheme.labelSmall?.copyWith(
                color: context.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(u.fullName),
          subtitle: Text(
            '${role?.name ?? '—'} • ${u.lastLogin == null ? 'Never' : _formatRelative(u.lastLogin!)}',
          ),
          trailing: _actionsMenu(context, ref, u),
        );
      },
      rows: [for (final u in users) _row(context, ref, u)],
    );
  }

  AppDataRow<UserAccount> _row(
    BuildContext context,
    WidgetRef ref,
    UserAccount u,
  ) {
    final Role? role = ref.watch(roleByIdProvider(u.roleId));
    return AppDataRow<UserAccount>(
      payload: u,
      cells: [
        Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: context.colorScheme.primaryContainer,
              child: Text(
                _initials(u.fullName),
                style: context.textTheme.labelSmall?.copyWith(
                  color: context.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(u.fullName),
          ],
        ),
        Text(u.email),
        Chip(
          avatar: Icon(role?.kind.icon ?? Icons.person_rounded, size: 14),
          label: Text(role?.name ?? '—'),
          visualDensity: VisualDensity.compact,
        ),
        Text(u.lastLogin == null ? 'Never' : _formatRelative(u.lastLogin!)),
        _actionsMenu(context, ref, u),
      ],
    );
  }

  Widget _actionsMenu(BuildContext context, WidgetRef ref, UserAccount u) {
    return PopupMenuButton<_RowAction>(
      onSelected: (a) => _handle(context, ref, u, a),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _RowAction.view,
          child: ListTile(
            leading: Icon(Icons.visibility_outlined),
            title: Text('View details'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (canManage) ...[
          const PopupMenuItem(
            value: _RowAction.edit,
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Edit'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          if (isArchivedTab)
            const PopupMenuItem(
              value: _RowAction.unarchive,
              child: ListTile(
                leading: Icon(Icons.unarchive_outlined),
                title: Text('Restore'),
                contentPadding: EdgeInsets.zero,
              ),
            )
          else
            const PopupMenuItem(
              value: _RowAction.archive,
              child: ListTile(
                leading: Icon(Icons.archive_outlined),
                title: Text('Archive'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          const PopupMenuItem(
            value: _RowAction.delete,
            child: ListTile(
              leading: Icon(Icons.delete_outline_rounded),
              title: Text('Delete'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    UserAccount user,
    _RowAction action,
  ) async {
    final UserAccounts notifier = ref.read(userAccountsProvider.notifier);
    final AuditLogsNotifier audit = ref.read(auditLogsProvider.notifier);
    final UserAccount? me = ref.read(authProvider);

    switch (action) {
      case _RowAction.view:
        await _viewUser(context, user);
        return;
      case _RowAction.edit:
        final UserAccount? created = await showUserForm(
          context,
          kind: _kindForUser(user, ref),
          existing: user,
        );
        if (created == null) return;
        audit.log(
          userAccountId: me?.id ?? 'system',
          userFullName: me?.fullName,
          action: 'Update User',
          description: 'Updated user "${created.fullName}" (${created.email})',
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${created.fullName}" updated.')),
          );
        }
        return;
      case _RowAction.archive:
        final bool ok = await appConfirm(
          context,
          title: 'Archive user?',
          message:
              'Archive "${user.fullName}"? They will not be able to log in '
              'but their records remain intact.',
          confirmLabel: 'Archive',
        );
        if (!ok) return;
        await notifier.archive(user.id);
        audit.log(
          userAccountId: me?.id ?? 'system',
          userFullName: me?.fullName,
          action: 'Archive User',
          description: 'Archived user "${user.fullName}" (${user.email})',
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${user.fullName}" archived.')),
          );
        }
        return;
      case _RowAction.unarchive:
        await notifier.unarchive(user.id);
        audit.log(
          userAccountId: me?.id ?? 'system',
          userFullName: me?.fullName,
          action: 'Restore User',
          description: 'Restored user "${user.fullName}" (${user.email})',
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${user.fullName}" restored.')),
          );
        }
        return;
      case _RowAction.delete:
        final bool ok = await appConfirm(
          context,
          title: 'Delete user?',
          message:
              'Permanently delete "${user.fullName}"? '
              'This cannot be undone. Consider archiving instead.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!ok) return;
        await notifier.delete(user.id);
        audit.log(
          userAccountId: me?.id ?? 'system',
          userFullName: me?.fullName,
          action: 'Delete User',
          description: 'Deleted user "${user.fullName}" (${user.email})',
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('"${user.fullName}" deleted.')),
          );
        }
        return;
    }
  }

  Future<void> _viewUser(BuildContext context, UserAccount user) {
    return showViewUserDialog(context, user: user);
  }

  String _initials(String fullName) {
    final List<String> parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  String _formatRelative(DateTime d) {
    final Duration diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  RoleKind _kindForUser(UserAccount user, WidgetRef ref) {
    final Role? role = ref.read(roleByIdProvider(user.roleId));
    return role?.kind ?? RoleKind.student;
  }
}

enum _RowAction { view, edit, archive, unarchive, delete }

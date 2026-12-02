import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/responsive/breakpoints.dart';
import 'package:flutter_gms_demo/shared/widgets/app_fab_menu.dart';
import 'package:material_ui/material_ui.dart';

class AppPageAction {
  const AppPageAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.primaryAction,
    this.primaryActions,
    this.secondaryActions = const <AppPageAction>[],
    this.actions = const <Widget>[], // kept for backward compatibility
    required this.child,
  });

  final String title;
  final String? subtitle;
  final AppPageAction? primaryAction;
  final List<AppPageAction>? primaryActions;
  final List<AppPageAction> secondaryActions;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final List<AppPageAction> effectivePrimary = [
      ?primaryAction,
      ...?primaryActions,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isMobile =
            constraints.maxWidth < AppBreakpoints.mobileMaxWidth;

        final Widget titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.textTheme.headlineSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        );

        final List<Widget> desktopActions = [
          for (final action in effectivePrimary)
            FilledButton.icon(
              onPressed: action.onPressed,
              icon: Icon(action.icon),
              label: Text(action.label),
            ),
          for (final action in secondaryActions)
            OutlinedButton.icon(
              onPressed: action.onPressed,
              icon: Icon(action.icon),
              label: Text(action.label),
            ),
          ...actions,
        ];

        final Widget? mobileOverflow = secondaryActions.isEmpty
            ? null
            : PopupMenuButton<int>(
                tooltip: 'More actions',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (index) => secondaryActions[index].onPressed(),
                itemBuilder: (context) => [
                  for (int i = 0; i < secondaryActions.length; i++)
                    PopupMenuItem<int>(
                      value: i,
                      child: ListTile(
                        leading: Icon(secondaryActions[i].icon),
                        title: Text(secondaryActions[i].label),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                ],
              );

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: !isMobile || effectivePrimary.isEmpty
              ? null
              : effectivePrimary.length == 1
              ? FloatingActionButton.extended(
                  onPressed: effectivePrimary.first.onPressed,
                  icon: Icon(effectivePrimary.first.icon),
                  label: Text(effectivePrimary.first.label),
                )
              : AppFabMenu(actions: effectivePrimary),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isMobile ? 16 : 24,
              isMobile ? 16 : 20,
              isMobile ? 16 : 24,
              isMobile && effectivePrimary.isNotEmpty ? 88 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titleBlock),
                    if (isMobile && mobileOverflow != null) ...[
                      const SizedBox(width: 8),
                      mobileOverflow,
                    ] else if (!isMobile && desktopActions.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      Wrap(spacing: 8, runSpacing: 8, children: desktopActions),
                    ],
                  ],
                ),
                if (isMobile && actions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: actions),
                ],
                SizedBox(height: isMobile ? 16 : 20),
                child,
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter_gms_demo/core/responsive/breakpoints.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_gms_demo/core/extensions/theme_x.dart';

class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    required this.child,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isNarrow =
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

        final Widget actionsBlock = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: actions,
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            isNarrow ? 16 : 24,
            isNarrow ? 16 : 20,
            isNarrow ? 16 : 24,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isNarrow) ...[
                titleBlock,
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  actionsBlock,
                ],
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titleBlock),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      actionsBlock,
                    ],
                  ],
                ),
              SizedBox(height: isNarrow ? 16 : 20),
              child,
            ],
          ),
        );
      },
    );
  }
}

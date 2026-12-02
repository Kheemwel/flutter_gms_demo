import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/responsive/breakpoints.dart';
import 'package:material_ui/material_ui.dart';

class AppActiveFilterChip {
  const AppActiveFilterChip({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;
}

class AppResourceToolbar extends StatelessWidget {
  const AppResourceToolbar({
    super.key,
    required this.searchHint,
    required this.onSearchChanged,
    this.initialSearch = '',
    this.inlineFilters = const <Widget>[],
    this.mobileFilterSheetBuilder,
    this.activeFilters = const <AppActiveFilterChip>[],
    this.trailingActions = const <Widget>[],
  });

  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final String initialSearch;

  /// Rendered inline on >= AppBreakpoints.compactMaxWidth (768).
  final List<Widget> inlineFilters;

  /// Rendered inside a modal bottom sheet on < AppBreakpoints.compactMaxWidth.
  final WidgetBuilder? mobileFilterSheetBuilder;

  /// Shown as removable InputChips below the search bar on narrow screens.
  final List<AppActiveFilterChip> activeFilters;

  /// Optional table-level icon buttons (e.g. column visibility).
  final List<Widget> trailingActions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact =
            constraints.maxWidth < AppBreakpoints.compactMaxWidth;

        final Widget searchField = TextFormField(
          initialValue: initialSearch,
          decoration: InputDecoration(
            hintText: searchHint,
            prefixIcon: const Icon(Icons.search_rounded),
          ),
          onChanged: onSearchChanged,
        );

        if (!isCompact) {
          return Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: searchField,
              ),
              if (inlineFilters.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: inlineFilters,
                  ),
                ),
              ] else
                const Spacer(),
              if (trailingActions.isNotEmpty) ...[
                const SizedBox(width: 12),
                Wrap(spacing: 8, children: trailingActions),
              ],
            ],
          );
        }

        // Compact (< 768): full-width search + bottom-sheet filter trigger
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: searchField),
                if (mobileFilterSheetBuilder != null) ...[
                  const SizedBox(width: 8),
                  Badge.count(
                    count: activeFilters.length,
                    isLabelVisible: activeFilters.isNotEmpty,
                    child: IconButton.filledTonal(
                      tooltip: 'Filters',
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => _openFilterSheet(context),
                    ),
                  ),
                ],
                for (final action in trailingActions) ...[
                  const SizedBox(width: 8),
                  action,
                ],
              ],
            ),
            if (activeFilters.isNotEmpty) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final chip in activeFilters) ...[
                      InputChip(
                        label: Text(chip.label),
                        onDeleted: chip.onDeleted,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  void _openFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filters', style: sheetContext.textTheme.titleMedium),
              const SizedBox(height: 16),
              mobileFilterSheetBuilder!(sheetContext),
            ],
          ),
        ),
      ),
    );
  }
}

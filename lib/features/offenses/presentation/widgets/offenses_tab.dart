import 'package:flutter_gms_demo/shared/widgets/app_resource_toolbar.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/models/offense.dart';
import 'package:flutter_gms_demo/features/offenses/providers/offense_providers.dart';
import 'package:flutter_gms_demo/features/offenses/providers/offenses_notifier.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/offense_form_dialog.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/view_offense_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/app_confirm_dialog.dart';
import 'package:flutter_gms_demo/shared/widgets/app_data_table.dart';
import 'package:flutter_gms_demo/shared/widgets/app_empty_state.dart';

class OffensesTab extends ConsumerWidget {
  const OffensesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Offense> offenses = ref.watch(filteredOffensesProvider);
    final Map<String, OffenseCategory> cats = ref.watch(
      offenseCategoryByIdProvider,
    );
    final Map<String, OffenseLevel> levels = ref.watch(
      offenseLevelByIdProvider,
    );
    final Map<String, DisciplinaryAction> actions = ref.watch(
      offenseActionByIdProvider,
    );

    final String? catFilter = ref.watch(offenseCategoryFilterProvider);
    final String? levelFilter = ref.watch(offenseLevelFilterProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResourceToolbar(
          searchHint: 'Search by name, category, description…',
          initialSearch: ref.watch(offenseSearchProvider),
          onSearchChanged: (v) =>
              ref.read(offenseSearchProvider.notifier).state = v,
          inlineFilters: [
            SizedBox(
              width: 190,
              child: _CategoryDropdown(
                value: catFilter,
                cats: cats,
                onChanged: (v) =>
                    ref.read(offenseCategoryFilterProvider.notifier).state = v,
              ),
            ),
            SizedBox(
              width: 170,
              child: _LevelDropdown(
                value: levelFilter,
                levels: levels,
                onChanged: (v) =>
                    ref.read(offenseLevelFilterProvider.notifier).state = v,
              ),
            ),
          ],
          activeFilters: [
            if (catFilter != null && cats.containsKey(catFilter))
              AppActiveFilterChip(
                label: cats[catFilter]!.name,
                onDeleted: () =>
                    ref.read(offenseCategoryFilterProvider.notifier).state =
                        null,
              ),
            if (levelFilter != null && levels.containsKey(levelFilter))
              AppActiveFilterChip(
                label: levels[levelFilter]!.name,
                onDeleted: () =>
                    ref.read(offenseLevelFilterProvider.notifier).state = null,
              ),
          ],
          mobileFilterSheetBuilder: (sheetContext) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CategoryDropdown(
                value: catFilter,
                cats: cats,
                onChanged: (v) =>
                    ref.read(offenseCategoryFilterProvider.notifier).state = v,
              ),
              const SizedBox(height: 12),
              _LevelDropdown(
                value: levelFilter,
                levels: levels,
                onChanged: (v) =>
                    ref.read(offenseLevelFilterProvider.notifier).state = v,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Apply'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        AppDataTable<Offense>(
          columns: [
            AppDataTableColumn(
              label: 'Offense',
              sortBy: (o) => o.name.toLowerCase(),
            ),
            AppDataTableColumn(
              label: 'Category',
              sortBy: (o) => (cats[o.categoryId]?.name ?? '').toLowerCase(),
            ),
            AppDataTableColumn(
              label: 'Level',
              sortBy: (o) => levels[o.levelId]?.severity ?? 0,
            ),
            AppDataTableColumn(
              label: 'Actions',
              numeric: true,
              sortBy: (o) => o.actionIds.length,
            ),
            const AppDataTableColumn(label: ''),
          ],
          onRowTap: (Offense o) {
            showViewOffenseDialog(context, o);
          },
          mobileTileBuilder: (context, o) => ListTile(
            title: Text(o.name),
            subtitle: Text(
              '${cats[o.categoryId]?.name ?? '—'} • ${levels[o.levelId]?.name ?? '—'} • ${o.actionIds.length} actions',
            ),
            trailing: _ActionsMenu(
              actions: actions,
              onView: () => showViewOffenseDialog(context, o),
              onEdit: () => showOffenseForm(context, existing: o),
              onDelete: () => _delete(context, ref, o, actions),
            ),
          ),
          emptyState: const AppEmptyState(
            icon: Icons.gavel_outlined,
            title: 'No offenses match',
            message: 'Try a different search or filter.',
          ),
          rows: [
            for (final o in offenses)
              AppDataRow<Offense>(
                payload: o,
                cells: [
                  Text(o.name),
                  Text(cats[o.categoryId]?.name ?? '—'),
                  _LevelChip(level: levels[o.levelId]),
                  Text('${o.actionIds.length}'),
                  _ActionsMenu(
                    actions: actions,
                    onView: () => showViewOffenseDialog(context, o),
                    onEdit: () => showOffenseForm(context, existing: o),
                    onDelete: () => _delete(context, ref, o, actions),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Offense o,
    Map<String, DisciplinaryAction> actions,
  ) async {
    // TODO(Batch 8): block if a ViolationForm references this offense.
    // For now, nothing references it because the Forms feature isn't
    // built yet — but the count check is wired so this can be extended
    // without touching this method.
    final bool ok = await appConfirm(
      context,
      title: 'Delete offense?',
      message:
          'Delete "${o.name}"? This cannot be undone. '
          'Existing violation forms will lose the offense reference.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) {
      await ref.read(offensesProvider.notifier).delete(o.id);
    }
  }
}

class _LevelDropdown extends StatelessWidget {
  const _LevelDropdown({
    required this.value,
    required this.levels,
    required this.onChanged,
  });

  final String? value;
  final Map<String, OffenseLevel> levels;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Offense Level',
        prefixIcon: Icon(Icons.filter_alt_outlined),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All  levels'),
        ),
        for (final level in levels.values)
          DropdownMenuItem<String?>(value: level.id, child: Text(level.name)),
      ],
      onChanged: onChanged,
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.value,
    required this.cats,
    required this.onChanged,
  });

  final String? value;
  final Map<String, OffenseCategory> cats;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Offense Category',
        prefixIcon: Icon(Icons.filter_alt_outlined),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All categories'),
        ),
        for (final cat in cats.values)
          DropdownMenuItem<String?>(value: cat.id, child: Text(cat.name)),
      ],
      onChanged: onChanged,
    );
  }
}

class _ActionsMenu extends StatelessWidget {
  const _ActionsMenu({
    required this.actions,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, DisciplinaryAction> actions;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'view':
            onView();
          case 'edit':
            onEdit();
          case 'delete':
            onDelete();
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'view',
          child: ListTile(
            leading: Icon(Icons.visibility_outlined),
            title: Text('View'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'edit',
          child: ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Edit'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            leading: Icon(Icons.delete_outline_rounded),
            title: Text('Delete'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});
  final OffenseLevel? level;

  @override
  Widget build(BuildContext context) {
    if (level == null) return const Text('—');
    final (Color, Color) colors = _colorsFor(context, level!.severity);
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: colors.$1,
      labelStyle: TextStyle(color: colors.$2),
      label: Text('${level!.name} · ${level!.severity}'),
    );
  }

  (Color, Color) _colorsFor(BuildContext context, int severity) {
    final ColorScheme scheme = context.colorScheme;
    if (severity >= 4) {
      return (
        scheme.errorContainer.withValues(alpha: 0.4),
        scheme.onErrorContainer,
      );
    }
    if (severity >= 3) {
      return (
        scheme.tertiaryContainer.withValues(alpha: 0.5),
        scheme.onTertiaryContainer,
      );
    }
    return (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
  }
}

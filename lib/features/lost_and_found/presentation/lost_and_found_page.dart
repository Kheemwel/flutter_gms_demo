import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/core/extensions/privilege_x.dart';
import 'package:flutter_gms_demo/core/models/lost_and_found.dart';
import 'package:flutter_gms_demo/core/models/privilege.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/dialogs/item_form_dialog.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/dialogs/item_tag_form_dialog.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/dialogs/item_type_form_dialog.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/widgets/item_table.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/widgets/tags_tab.dart';
import 'package:flutter_gms_demo/features/lost_and_found/presentation/widgets/types_tab.dart';
import 'package:flutter_gms_demo/features/lost_and_found/providers/lost_and_found_notifier.dart';
import 'package:flutter_gms_demo/features/lost_and_found/providers/lost_and_found_providers.dart';
import 'package:flutter_gms_demo/shared/widgets/app_page_scaffold.dart';
import 'package:flutter_gms_demo/shared/widgets/app_resource_toolbar.dart';
import 'package:flutter_gms_demo/shared/widgets/app_tabs.dart';

class LostAndFoundPage extends HookConsumerWidget {
  const LostAndFoundPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ({int claimed, int expired, int found}) counts = ref.watch(
      lostFoundCountsProvider,
    );
    final bool canAdmin = ref.can(Privilege.admin);
    final bool canAdd = ref.can(Privilege.addLostAndFound);

    final ValueNotifier<int> tabIndex = useState(0);
    final ValueNotifier<int> subTabIndex = useState(0);

    final AppPageAction? primaryAction = switch (tabIndex.value) {
      0 when canAdd => AppPageAction(
        label: 'Add item',
        icon: Icons.add_rounded,
        onPressed: () => showItemForm(context),
      ),
      3 when canAdmin && subTabIndex.value == 0 => AppPageAction(
        label: 'Add type',
        icon: Icons.add_rounded,
        onPressed: () async {
          final ItemType? created = await showItemTypeForm(context);
          if (created != null) {
            await ref.read(itemTypesProvider.notifier).add(created);
          }
        },
      ),
      3 when canAdmin && subTabIndex.value == 1 => AppPageAction(
        label: 'Add tag',
        icon: Icons.add_rounded,
        onPressed: () async {
          final ItemTag? created = await showItemTagForm(context);
          if (created != null) {
            await ref.read(itemTagsProvider.notifier).add(created);
          }
        },
      ),
      _ => null,
    };

    return AppPageScaffold(
      title: 'Lost & Found',
      subtitle:
          'Items found on campus. Items expire automatically based on '
          'their priority tag.',
      primaryAction: primaryAction,
      child: AppTabs(
        onTabChanged: (index) => tabIndex.value = index,
        tabs: [
          AppTabSpec(label: 'Found', count: counts.found),
          AppTabSpec(label: 'Claimed', count: counts.claimed),
          AppTabSpec(label: 'Expired', count: counts.expired),
          if (canAdmin) const AppTabSpec(label: 'Types & Tags'),
        ],
        children: [
          const _ItemsTabBody(tab: LostFoundTab.found),
          const _ItemsTabBody(tab: LostFoundTab.claimed),
          const _ItemsTabBody(tab: LostFoundTab.expired),
          if (canAdmin)
            _TypesAndTagsTabBody(
              onSubTabChanged: (index) => subTabIndex.value = index,
            ),
        ],
      ),
    );
  }
}

class _ItemsTabBody extends ConsumerWidget {
  const _ItemsTabBody({required this.tab});
  final LostFoundTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ItemType> types = ref.watch(itemTypesProvider);
    final String search = ref.watch(lostFoundSearchProvider);
    final String? typeFilter = ref.watch(lostFoundTypeFilterProvider);

    final String? selectedTypeName = typeFilter == null
        ? null
        : types.where((t) => t.id == typeFilter).firstOrNull?.itemType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResourceToolbar(
          searchHint: 'Search by item, location, or person…',
          initialSearch: search,
          onSearchChanged: (v) =>
              ref.read(lostFoundSearchProvider.notifier).state = v,
          inlineFilters: [
            SizedBox(
              width: 200,
              child: _TypeFilterDropdown(
                value: typeFilter,
                types: types,
                onChanged: (v) =>
                    ref.read(lostFoundTypeFilterProvider.notifier).state = v,
              ),
            ),
          ],
          activeFilters: [
            if (selectedTypeName != null)
              AppActiveFilterChip(
                label: 'Type: $selectedTypeName',
                onDeleted: () =>
                    ref.read(lostFoundTypeFilterProvider.notifier).state = null,
              ),
          ],
          mobileFilterSheetBuilder: (sheetContext) => _TypeFilterDropdown(
            value: typeFilter,
            types: types,
            onChanged: (v) {
              ref.read(lostFoundTypeFilterProvider.notifier).state = v;
              Navigator.pop(sheetContext);
            },
          ),
        ),
        const SizedBox(height: 12),
        ItemTable(tab: tab),
      ],
    );
  }
}

class _TypeFilterDropdown extends StatelessWidget {
  const _TypeFilterDropdown({
    required this.value,
    required this.types,
    required this.onChanged,
  });

  final String? value;
  final List<ItemType> types;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'Type',
        prefixIcon: Icon(Icons.filter_alt_outlined),
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('All types')),
        for (final t in types)
          DropdownMenuItem<String?>(value: t.id, child: Text(t.itemType)),
      ],
      onChanged: onChanged,
    );
  }
}

class _TypesAndTagsTabBody extends StatelessWidget {
  const _TypesAndTagsTabBody({required this.onSubTabChanged});

  final ValueChanged<int> onSubTabChanged;

  @override
  Widget build(BuildContext context) {
    return AppTabs(
      onTabChanged: onSubTabChanged,
      tabs: const [
        AppTabSpec(label: 'Types'),
        AppTabSpec(label: 'Priority tags'),
      ],
      children: const [TypesTab(), TagsTab()],
    );
  }
}

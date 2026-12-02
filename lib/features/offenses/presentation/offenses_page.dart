import 'package:flutter_gms_demo/core/models/offense.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/disciplinary_action_form_dialog.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/offense_category_form_dialog.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/offense_form_dialog.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/dialogs/offense_level_form_dialog.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_gms_demo/features/offenses/presentation/widgets/actions_tab.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/widgets/categories_tab.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/widgets/levels_tab.dart';
import 'package:flutter_gms_demo/features/offenses/presentation/widgets/offenses_tab.dart';
import 'package:flutter_gms_demo/features/offenses/providers/offenses_notifier.dart';
import 'package:flutter_gms_demo/shared/widgets/app_page_scaffold.dart';
import 'package:flutter_gms_demo/shared/widgets/app_tabs.dart';

class OffensesPage extends HookConsumerWidget {
  const OffensesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int offenseCount = ref.watch(offensesProvider).length;
    final int categoryCount = ref.watch(offenseCategoriesProvider).length;
    final int levelCount = ref.watch(offenseLevelsProvider).length;
    final int actionCount = ref.watch(disciplinaryActionsProvider).length;

    final ValueNotifier<int> tabIndex = useState(0);

    return AppPageScaffold(
      title: 'Offenses',
      subtitle:
          'Define offenses, their categories and severity levels, '
          'and the disciplinary actions that can be applied.',
      primaryAction: switch (tabIndex.value) {
        0 => AppPageAction(
          label: 'Add Offense',
          icon: Icons.add_rounded,
          onPressed: () => showOffenseForm(context),
        ),
        1 => AppPageAction(
          label: 'Add Category',
          icon: Icons.add_rounded,
          onPressed: () async {
            final OffenseCategory? created = await showOffenseCategoryForm(
              context,
            );
            if (created != null) {
              await ref.read(offenseCategoriesProvider.notifier).add(created);
            }
          },
        ),
        2 => AppPageAction(
          label: 'Add Level',
          icon: Icons.add_rounded,
          onPressed: () async {
            final OffenseLevel? created = await showOffenseLevelForm(context);
            if (created != null) {
              await ref.read(offenseLevelsProvider.notifier).add(created);
            }
          },
        ),
        3 => AppPageAction(
          label: 'Add Action',
          icon: Icons.add_rounded,
          onPressed: () async {
            final DisciplinaryAction? created =
                await showDisciplinaryActionForm(context);
            if (created != null) {
              await ref.read(disciplinaryActionsProvider.notifier).add(created);
            }
          },
        ),
        _ => null,
      },
      child: AppTabs(
        onTabChanged: (i) => tabIndex.value = i,
        tabs: [
          AppTabSpec(label: 'Offenses', count: offenseCount),
          AppTabSpec(label: 'Categories', count: categoryCount),
          AppTabSpec(label: 'Levels', count: levelCount),
          AppTabSpec(label: 'Disciplinary Actions', count: actionCount),
        ],
        children: const [
          OffensesTab(),
          CategoriesTab(),
          LevelsTab(),
          DisciplinaryActionsTab(),
        ],
      ),
    );
  }
}

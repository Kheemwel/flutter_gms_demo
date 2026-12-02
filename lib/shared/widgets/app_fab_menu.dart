import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/shared/widgets/app_page_scaffold.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

class AppFabMenu extends HookWidget {
  const AppFabMenu({super.key, required this.actions, this.tooltip = 'Create'});

  final List<AppPageAction> actions;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final ValueNotifier<bool> isOpen = useState(false);

    return TapRegion(
      onTapOutside: (_) {
        if (isOpen.value) isOpen.value = false;
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
                alignment: Alignment.bottomRight,
                child: child,
              ),
            ),
            child: isOpen.value
                ? Padding(
                    key: const ValueKey('open'),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          FloatingActionButton.extended(
                            heroTag: 'fab_menu_item_$i',
                            backgroundColor:
                                context.colorScheme.secondaryContainer,
                            foregroundColor:
                                context.colorScheme.onSecondaryContainer,
                            onPressed: () {
                              isOpen.value = false;
                              actions[i].onPressed();
                            },
                            icon: Icon(actions[i].icon),
                            label: Text(actions[i].label),
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('closed')),
          ),
          FloatingActionButton(
            heroTag: 'fab_menu_toggle',
            tooltip: isOpen.value ? 'Close' : tooltip,
            onPressed: () => isOpen.value = !isOpen.value,
            child: AnimatedRotation(
              turns: isOpen.value ? 0.125 : 0, // + rotates 45° into ×
              duration: const Duration(milliseconds: 180),
              child: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_gms_demo/core/extensions/theme_x.dart';
import 'package:flutter_gms_demo/core/responsive/breakpoints.dart';
import 'package:material_ui/material_ui.dart';

/// How a dialog should be presented on mobile (< AppBreakpoints.mobileMaxWidth).
enum MobileDialogMode { bottomSheet, fullScreen }

/// The actual presentation chosen at runtime by [showResponsiveDialog].
enum DialogPresentation { dialog, bottomSheet, fullScreen }

typedef ResponsiveDialogBuilder = Widget Function(
  BuildContext context,
  DialogPresentation presentation,
);

/// Presents [builder] as a centered [Dialog] on tablet/desktop, and either a
/// modal bottom sheet or a full-screen dialog on mobile.
Future<T?> showResponsiveDialog<T>({
  required BuildContext context,
  required ResponsiveDialogBuilder builder,
  MobileDialogMode mobileMode = MobileDialogMode.bottomSheet,
  double maxWidth = 560,
  double? maxHeight,
  bool barrierDismissible = true,
}) {
  if (!context.isMobile) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => _ResponsiveDialogScope(
        presentation: DialogPresentation.dialog,
        child: Dialog(
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: maxHeight ?? MediaQuery.sizeOf(ctx).height * 0.85,
            ),
            child: builder(ctx, DialogPresentation.dialog),
          ),
        ),
      ),
    );
  }

  switch (mobileMode) {
    case MobileDialogMode.fullScreen:
      return showDialog<T>(
        context: context,
        useSafeArea: false,
        barrierDismissible: false,
        builder: (ctx) => _ResponsiveDialogScope(
          presentation: DialogPresentation.fullScreen,
          child: Dialog.fullscreen(
            child: builder(ctx, DialogPresentation.fullScreen),
          ),
        ),
      );

    case MobileDialogMode.bottomSheet:
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: barrierDismissible,
        enableDrag: barrierDismissible,
        showDragHandle: true,
        backgroundColor: context.colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => _ResponsiveDialogScope(
          presentation: DialogPresentation.bottomSheet,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
              ),
              child: builder(ctx, DialogPresentation.bottomSheet),
            ),
          ),
        ),
      );
  }
}

class _ResponsiveDialogScope extends InheritedWidget {
  const _ResponsiveDialogScope({
    required this.presentation,
    required super.child,
  });

  final DialogPresentation presentation;

  @override
  bool updateShouldNotify(_ResponsiveDialogScope oldWidget) =>
      presentation != oldWidget.presentation;
}

/// Adaptive layout shell for [showResponsiveDialog].
///
/// Use [title], [subtitle], [leading], and [headerTrailing] for automatic
/// responsive headers, or pass [header] / [footer] for full custom control.
class AppResponsiveDialog extends StatelessWidget {
  const AppResponsiveDialog({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.headerTrailing,
    this.header,
    required this.child,
    this.actions,
    this.footer,
    this.appBarActions,
    this.contentPadding,
    this.showCloseButton = true,
  }) : assert(
         title != null || header != null,
         'Provide either title or a custom header widget.',
       );

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? headerTrailing;

  /// Optional full custom header (replaces [title], [subtitle], [leading], [headerTrailing]).
  final Widget? header;

  final Widget child;
  final List<Widget>? actions;

  /// Optional full custom footer (replaces [actions]).
  final Widget? footer;

  /// Optional actions shown in the top AppBar when in [DialogPresentation.fullScreen].
  final List<Widget>? appBarActions;

  final EdgeInsetsGeometry? contentPadding;
  final bool showCloseButton;

  static DialogPresentation presentationOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_ResponsiveDialogScope>()
            ?.presentation ??
        DialogPresentation.dialog;
  }

  @override
  Widget build(BuildContext context) {
    return switch (presentationOf(context)) {
      DialogPresentation.fullScreen => _buildFullScreen(context),
      DialogPresentation.bottomSheet => _buildBottomSheet(context),
      DialogPresentation.dialog => _buildDialog(context),
    };
  }

  Widget _buildTitleBlock(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) Text(title!, style: context.textTheme.titleLarge),
        if (subtitle != null)
          Text(subtitle!, style: context.textTheme.bodySmall),
      ],
    );
  }

  Widget? _buildFooterWidget(
    BuildContext context, {
    required bool expandActions,
    required EdgeInsetsGeometry padding,
  }) {
    if (footer != null) return footer;
    if (actions == null || actions!.isEmpty) return null;

    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: expandActions
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          for (var i = 0; i < actions!.length; i++) ...[
            if (i > 0) SizedBox(width: expandActions ? 12 : 8),
            if (expandActions) Expanded(child: actions![i]) else actions![i],
          ],
        ],
      ),
    );
  }

  Widget _buildFullScreen(BuildContext context) {
    final Widget? bottomBar = _buildFooterWidget(
      context,
      expandActions: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    );

    return Scaffold(
      appBar: header != null
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              leading: showCloseButton
                  ? IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              title: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null)
                          Text(title!, overflow: TextOverflow.ellipsis),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: context.textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: appBarActions,
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null) SafeArea(bottom: false, child: header!),
          // On narrow screens, show headerTrailing (like role chips) below the AppBar
          // so the title never gets squished.
          if (header == null && headerTrailing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: headerTrailing!,
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding:
                  contentPadding ?? const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: child,
            ),
          ),
        ],
      ),
      bottomNavigationBar: bottomBar != null
          ? SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: context.colorScheme.outlineVariant),
                  ),
                ),
                child: bottomBar,
              ),
            )
          : null,
    );
  }

  Widget _buildBottomSheet(BuildContext context) {
    final Widget? bottomBar = _buildFooterWidget(
      context,
      expandActions: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    );

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header ??
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 12),
                    ],
                    Expanded(child: _buildTitleBlock(context)),
                    if (headerTrailing != null) ...[
                      const SizedBox(width: 8),
                      headerTrailing!,
                    ],
                  ],
                ),
              ),
          Flexible(
            child: SingleChildScrollView(
              padding:
                  contentPadding ?? const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: child,
            ),
          ),
          ?bottomBar,
        ],
      ),
    );
  }

  Widget _buildDialog(BuildContext context) {
    final Widget? bottomBar = _buildFooterWidget(
      context,
      expandActions: false,
      padding: const EdgeInsets.all(16),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header ??
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 12),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(child: _buildTitleBlock(context)),
                  if (headerTrailing != null) ...[
                    const SizedBox(width: 8),
                    headerTrailing!,
                  ],
                  if (showCloseButton)
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
            ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: contentPadding ?? const EdgeInsets.all(24),
            child: child,
          ),
        ),
        if (bottomBar != null) ...[const Divider(height: 1), bottomBar],
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Asks for confirmation before popping when [isDirty] returns true.
class UnsavedChangesGuard extends StatelessWidget {
  const UnsavedChangesGuard({
    super.key,
    required this.isDirty,
    this.listenable,
    required this.child,
  });

  final bool Function() isDirty;
  final Listenable? listenable;
  final Widget child;

  Future<void> _confirmDiscard(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.discardChangesTitle),
        content: Text(t.discardChangesBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.discard),
          ),
        ],
      ),
    );
    if (discard == true && context.mounted) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final merged = listenable ?? Listenable.merge(const []);
    return ListenableBuilder(
      listenable: merged,
      builder: (context, inner) => PopScope(
        canPop: !isDirty(),
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _confirmDiscard(context);
        },
        child: inner!,
      ),
      child: child,
    );
  }
}

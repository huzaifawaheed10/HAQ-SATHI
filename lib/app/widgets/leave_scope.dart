import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/auth/presentation/authentication_controller.dart';
import '../router/route_access.dart';
import '../router/visited_screens.dart';
import 'haq_dialog.dart';

/// The forms now open, also those under another screen.
final _openFormsProvider = Provider((ref) => <_UnsavedEntriesState>{});

/// Makes Back return to the screen before. A screen opened over another one
/// closes; a screen opened in place of another one, as a bottom tab does,
/// opens that one again. Only the home screen closes the app.
class LeaveScope extends ConsumerWidget {
  const LeaveScope({super.key, this.backInside, required this.child});

  /// Goes back inside this screen, from one of its own tabs to the tab
  /// before. Null while there is nothing to go back to inside it.
  final VoidCallback? backInside;
  final Widget child;

  /// Does what the Back button of the phone does.
  static Future<void> back(BuildContext context) async {
    final form = _formOn(context);
    if (form != null && !await form._mayLeave()) return;
    if (context.mounted) _goBack(context);
  }

  /// Asks before every open screen is left at once. False when the user wants
  /// to keep what they typed. [signingOut] does not wait for a save.
  static Future<bool> confirm(
    BuildContext context, {
    bool signingOut = false,
  }) async {
    final forms = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(_openFormsProvider);
    for (final form in [...forms]) {
      if (form.widget.busy && signingOut) continue;
      if (!await form._mayLeave()) return false;
    }
    return true;
  }

  /// Opens a bottom tab, unless the user wants to keep what they typed.
  static Future<void> openTab(BuildContext context, String path) async {
    final alreadyThere =
        (ModalRoute.of(context)?.isFirst ?? false) &&
        GoRouterState.of(context).uri.path == path;
    if (alreadyThere || !await confirm(context) || !context.mounted) return;
    context.go(path);
  }

  static _UnsavedEntriesState? _formOn(BuildContext context) {
    final route = ModalRoute.of(context);
    return ProviderScope.containerOf(context, listen: false)
        .read(_openFormsProvider)
        .where((form) => form.mounted && ModalRoute.of(form.context) == route)
        .firstOrNull;
  }

  static void _goBack(BuildContext context) {
    if (!(ModalRoute.of(context)?.isFirst ?? false)) {
      return Navigator.of(context).pop();
    }
    final scope = ProviderScope.containerOf(context, listen: false);
    final opensAnother = _opensAnother(
      context,
      () => homePath(
        scope.read(accountResolutionProvider),
        scope.read(authenticationControllerProvider),
      ),
    );
    if (opensAnother) {
      context.go(scope.read(visitedScreensProvider).leave());
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  /// Whether Back opens another screen in place of this one: nothing is under
  /// this screen, and it is not the home screen.
  static bool _opensAnother(BuildContext context, String Function() home) {
    if (!(ModalRoute.of(context)?.isFirst ?? false) ||
        GoRouter.maybeOf(context) == null) {
      return false;
    }
    final path = GoRouterState.of(context).uri.path;
    return path != '/' && path != home();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opensAnother = _opensAnother(
      context,
      () => homePath(
        ref.watch(accountResolutionProvider),
        ref.watch(authenticationControllerProvider),
      ),
    );
    return PopScope<Object?>(
      canPop: !opensAnother && backInside == null,
      onPopInvokedWithResult: (didPop, _) {
        // A form on this screen asks first, and then goes back itself.
        if (didPop || _formOn(context) != null) return;
        if (backInside case final inside?) {
          inside();
        } else if (opensAnother) {
          _goBack(context);
        }
      },
      child: child,
    );
  }
}

/// Wraps a form, so that what was typed is not lost without a question: on
/// Back, on a bottom tab, on signing out and on a tap outside a sheet.
class UnsavedEntries extends ConsumerStatefulWidget {
  const UnsavedEntries({
    super.key,
    required this.hasEntries,
    required this.child,
    this.busy = false,
    this.question,
  });

  /// Whether something would be lost. Asked at the moment of leaving.
  final bool Function() hasEntries;

  /// True while the entries are on their way to the server. Nothing leaves
  /// then, so that the answer is seen.
  final bool busy;

  /// Replaces the general question.
  final String? question;
  final Widget child;

  @override
  ConsumerState<UnsavedEntries> createState() => _UnsavedEntriesState();
}

class _UnsavedEntriesState extends ConsumerState<UnsavedEntries> {
  late final Set<_UnsavedEntriesState> _open;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _open = ref.read(_openFormsProvider)..add(this);
  }

  @override
  void dispose() {
    _open.remove(this);
    super.dispose();
  }

  Future<bool> _mayLeave() async {
    if (widget.busy || _asking) return false;
    if (!widget.hasEntries()) return true;
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    _asking = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => HaqDialog(
        title: Text(
          widget.question ??
              (ur
                  ? 'درج کی ہوئی معلومات ترک کریں؟'
                  : 'Discard what you entered?'),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(ur ? 'ترمیم جاری رکھیں' : 'Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(ur ? 'ترک کریں' : 'Discard'),
          ),
        ],
      ),
    );
    _asking = false;
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(LeaveScope.back(context));
    },
    child: widget.child,
  );
}

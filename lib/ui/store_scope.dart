import 'package:flutter/widgets.dart';

import '../data/app_store.dart';

typedef WorkspaceChangeHandler = Future<void> Function(
  String? workspaceId, {
  bool movePersonalData,
});

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({
    super.key,
    required AppStore store,
    required super.child,
    this.onWorkspaceChanged,
  }) : super(notifier: store);

  final WorkspaceChangeHandler? onWorkspaceChanged;

  /// Rebuilds the caller whenever data changes.
  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// For use in callbacks; does not subscribe to changes.
  static AppStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static WorkspaceChangeHandler? workspaceChange(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()?.onWorkspaceChanged;
}

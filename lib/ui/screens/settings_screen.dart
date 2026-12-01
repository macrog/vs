import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/account.dart';
import '../../data/app_store.dart';
import '../../data/entitlements.dart';
import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../../models/team.dart';
import '../../voice/voice_button.dart';
import 'guide_screen.dart';
import '../store_scope.dart';
import '../widgets/dialogs.dart';
import '../widgets/stats_widgets.dart';
import '../widgets/workspaces_section.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editCategory(
    BuildContext context,
    AgeCategory? category,
  ) async {
    final store = StoreScope.read(context);
    final result = await showDialog<({String name, int minAge, int? maxAge})>(
      context: context,
      builder: (_) => _CategoryDialog(category: category),
    );
    if (result == null) return;
    if (category == null) {
      store.addCategory(
        name: result.name,
        minAge: result.minAge,
        maxAge: result.maxAge,
      );
    } else {
      store.updateCategory(
        category,
        name: result.name,
        minAge: result.minAge,
        maxAge: result.maxAge,
      );
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    AgeCategory category,
  ) async {
    final store = StoreScope.read(context);
    final ok = await confirmAction(
      context,
      title: S.deleteCategoryQ(category.name),
      body: S.deleteCategoryBody,
      action: S.delete,
      destructive: true,
    );
    if (ok) store.deleteCategory(category);
  }

  Future<void> _signOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmAction(
      context,
      title: S.signOutQ,
      body: S.signOutBody,
      action: S.signOut,
    );
    if (ok && !await Account.signOut()) {
      messenger.showSnackBar(SnackBar(content: Text(S.signOutPending)));
    }
  }

  Future<void> _sendEmail(
    BuildContext context,
    Future<void> Function() send,
    String done,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await send();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      debugPrint('Sending the email failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(S.sendFailed)));
    }
  }

  Future<String?> _askPassword(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.passwordRequired),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: S.password),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(S.delete),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await confirmAction(
      context,
      title: S.deleteAccountQ,
      body: S.deleteAccountBody,
      action: S.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    // Google accounts confirm with Google; email-only accounts type their password.
    String? password;
    if (!Account.usesGoogle) {
      password = await _askPassword(context);
      if (password == null || password.isEmpty || !context.mounted) return;
    }
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      ),
    );
    try {
      await Account.deleteAccount(password: password);
    } catch (e) {
      debugPrint('Account deletion failed: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is OwnedWorkspaceException
                ? S.workspaceOwnerDeleteBlocked
                : Account.isWrongPassword(e)
                ? S.wrongPassword
                : S.deleteAccountFailed,
          ),
        ),
      );
    }
    // After a successful deletion the app returns to the sign-in screen.
    if (navigator.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final selected = store.languageSetting;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (store.accountEmail case final email?) ...[
              SectionTitle(S.account),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.account_circle_outlined),
                      title: Text(email),
                      subtitle: Text(
                        '${S.signedInWith(google: Account.usesGoogle)} ${S.accountHint}',
                      ),
                    ),
                    if (Account.needsVerification)
                      ListTile(
                        leading: const Icon(Icons.mark_email_unread_outlined),
                        title: Text(S.confirmEmail),
                        subtitle: Text(S.confirmEmailHint(email)),
                        trailing: TextButton(
                          onPressed: () => _sendEmail(
                            context,
                            Account.resendVerification,
                            S.verificationSent,
                          ),
                          child: Text(S.resend),
                        ),
                      ),
                    if (Account.usesPassword)
                      ListTile(
                        leading: const Icon(Icons.password),
                        title: Text(S.changePassword),
                        subtitle: Text(S.changePasswordHint),
                        onTap: () => _sendEmail(
                          context,
                          () => Account.sendPasswordReset(email),
                          S.resetSent(email),
                        ),
                      ),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: Text(S.signOut),
                      onTap: () => _signOut(context),
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_forever_outlined),
                      iconColor: Theme.of(context).colorScheme.error,
                      textColor: Theme.of(context).colorScheme.error,
                      title: Text(S.deleteAccount),
                      onTap: () => _deleteAccount(context),
                    ),
                  ],
                ),
              ),
            ],
            if (store.accountUid != null)
              WorkspacesSection(
                key: ValueKey('${store.workspaceId}:${store.workspaceRole}'),
                store: store,
                onWorkspaceChanged: StoreScope.workspaceChange(context),
              ),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(S.homeGuideButton),
                subtitle: Text(S.guideSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const GuideScreen())),
              ),
            ),
            const SizedBox(height: 8),
            SectionTitle(S.language),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final option in <AppLanguage?>[
                    null,
                    ...AppLanguage.values,
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: ListTile(
                        leading: const Icon(Icons.language_outlined),
                        title: Text(
                          option == null
                              ? '${S.deviceLanguageLabel} (${S.languageName(deviceLanguage())})'
                              : S.languageName(option),
                        ),
                        trailing: option == selected
                            ? Icon(
                                Icons.check_circle_outline,
                                color: scheme.onSecondaryContainer,
                              )
                            : null,
                        selected: option == selected,
                        selectedColor: scheme.onSecondaryContainer,
                        selectedTileColor: scheme.secondaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onTap: () => store.setLanguage(option),
                      ),
                    ),
                ],
              ),
            ),
            SectionTitle(S.theme),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final option in AppThemeKind.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: ListTile(
                        leading: Icon(
                          option == AppThemeKind.dark
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                        ),
                        title: Text(S.themeName(option)),
                        trailing: option == store.theme
                            ? Icon(
                                Icons.check_circle_outline,
                                color: scheme.onSecondaryContainer,
                              )
                            : null,
                        selected: option == store.theme,
                        selectedColor: scheme.onSecondaryContainer,
                        selectedTileColor: scheme.secondaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onTap: () => store.setTheme(option),
                      ),
                    ),
                ],
              ),
            ),
            if (voiceSupported) ...[
              SectionTitle(S.voiceCommands),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        store.premium ? Icons.mic_none : Icons.lock_outline,
                      ),
                      title: Text(S.voiceRecognition),
                      subtitle: Text(
                        store.premium
                            ? S.voiceRecognitionHint
                            : S.voiceRecognitionLocked,
                      ),
                      value: store.voiceOn,
                      onChanged: store.premium ? store.setVoiceEnabled : null,
                    ),
                    if (store.voiceOn)
                      SwitchListTile(
                        title: Text(S.voiceAllowOnline),
                        subtitle: Text(S.voiceAllowOnlineHint),
                        value: store.onlineVoice,
                        onChanged: store.setOnlineVoice,
                      ),
                  ],
                ),
              ),
            ],
            SectionTitle(S.premium),
            _PremiumCard(store: store),
            if (store.canManageCategories) ...[
              SectionTitle(S.categories),
              Text(
                S.categoriesHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final c in store.club.sortedCategories)
                      ListTile(
                        title: Text(c.name),
                        subtitle: Text(S.yearsRange(c.ageLabel)),
                        onTap: () => _editCategory(context, c),
                        trailing: PopupMenuButton<bool>(
                          onSelected: (edit) => edit
                              ? _editCategory(context, c)
                              : _deleteCategory(context, c),
                          itemBuilder: (_) => [
                            PopupMenuItem(value: true, child: Text(S.edit)),
                            PopupMenuItem(value: false, child: Text(S.delete)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _editCategory(context, null),
                icon: const Icon(Icons.add),
                label: Text(S.addCategory),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What Premium includes and whether this account has it.
class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final active = store.premium;
    final price = store.premiumPrice;
    final benefits = <({IconData icon, String label})>[
      if (voiceSupported) (icon: Icons.mic_none, label: S.premiumVoice),
      (icon: Icons.show_chart, label: S.premiumProgress),
      (icon: Icons.insights_outlined, label: S.premiumInsights),
      (
        icon: Icons.groups_outlined,
        label: S.premiumTeams(AppStore.freeTeams, AppStore.freePlayersPerTeam),
      ),
    ];
    Widget benefit(IconData icon, String label) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
        ],
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(S.premium, style: text.titleMedium)),
                Icon(
                  active ? Icons.check_circle : Icons.lock_outline,
                  size: 20,
                  color: active ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  active ? S.premiumActive : S.premiumInactive,
                  style: text.labelLarge,
                ),
              ],
            ),
            for (final item in benefits) benefit(item.icon, item.label),
            if (store.isClubWorkspace) ...[
              const SizedBox(height: 12),
              Text(
                store.clubPremium
                    ? S.premiumClubActive
                    : store.isWorkspaceOwner
                    ? S.premiumClubOwnerInfo
                    : S.premiumClubMemberInfo,
                style: text.bodySmall,
              ),
            ],
            if (!active && store.canOfferPremiumPurchase) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      store.canBuyPremium && !store.premiumPurchasePending
                      ? store.buyPremium
                      : null,
                  icon: store.premiumPurchasePending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    price != null
                        ? store.isClubWorkspace
                              ? S.premiumBuyClub(price)
                              : S.premiumBuy(price)
                        : store.loadingPremiumProduct
                        ? S.premiumLoadingPrice
                        : S.premiumPriceUnavailable,
                  ),
                ),
              ),
              if (store.premiumPurchasePending)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(S.premiumPurchasePending, style: text.bodySmall),
                ),
              if (price == null && store.premiumPurchaseIssue != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: store.loadingPremiumProduct
                        ? null
                        : store.retryPremiumProductLookup,
                    child: Text(S.premiumRetry),
                  ),
                ),
            ],
            if (store.premiumPurchaseIssue case final issue?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(switch (issue) {
                  PremiumPurchaseIssue.storeUnavailable =>
                    S.premiumStoreUnavailable,
                  PremiumPurchaseIssue.productUnavailable =>
                    S.premiumProductUnavailable,
                  PremiumPurchaseIssue.purchaseNotStarted =>
                    S.premiumPurchaseNotStarted,
                  PremiumPurchaseIssue.purchaseFailed =>
                    S.premiumPurchaseFailed,
                }, style: text.bodySmall?.copyWith(color: scheme.error)),
              ),
            if (active && fakeBilling) ...[
              const SizedBox(height: 12),
              Text(S.premiumTestBuild, style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.category});

  final AgeCategory? category;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _min = TextEditingController(
    text: widget.category?.minAge.toString(),
  );
  late final _max = TextEditingController(
    text: widget.category?.maxAge?.toString(),
  );

  @override
  void dispose() {
    _name.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (
      name: _name.text.trim(),
      minAge: int.parse(_min.text),
      maxAge: int.tryParse(_max.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final digits = [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ];
    return AlertDialog(
      title: Text(widget.category == null ? S.addCategory : S.editCategory),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: S.categoryName),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? S.nameRequired : null,
            ),
            TextFormField(
              controller: _min,
              keyboardType: TextInputType.number,
              inputFormatters: digits,
              decoration: InputDecoration(labelText: S.minAge),
              validator: (v) =>
                  int.tryParse(v ?? '') == null ? S.ageInvalid : null,
            ),
            TextFormField(
              controller: _max,
              keyboardType: TextInputType.number,
              inputFormatters: digits,
              decoration: InputDecoration(labelText: S.maxAge),
              validator: (v) {
                if (v == null || v.isEmpty) return null;
                final max = int.tryParse(v);
                final min = int.tryParse(_min.text);
                if (max == null) return S.ageInvalid;
                return min != null && max < min ? S.ageRangeInvalid : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(S.save)),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/app_store.dart';
import '../../data/firestore_backend.dart';
import '../../data/workspaces.dart';
import '../../l10n/strings.dart';
import '../store_scope.dart';
import 'dialogs.dart';
import 'stats_widgets.dart';

class WorkspacesSection extends StatefulWidget {
  const WorkspacesSection({
    super.key,
    required this.store,
    required this.onWorkspaceChanged,
  });

  final AppStore store;
  final WorkspaceChangeHandler? onWorkspaceChanged;

  @override
  State<WorkspacesSection> createState() => _WorkspacesSectionState();
}

class _WorkspacesSectionState extends State<WorkspacesSection> {
  List<ClubWorkspace> _workspaces = [];
  List<ClubMember> _members = [];
  List<ClubInvitation> _invitations = [];
  bool _loading = true;
  bool _loaded = false;
  bool _busy = false;

  Workspaces get _service => Workspaces(widget.store.accountUid!);

  ClubWorkspace? get _active => _workspaces
      .where((workspace) => workspace.id == widget.store.workspaceId)
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  @override
  void didUpdateWidget(covariant WorkspacesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store.workspaceId != widget.store.workspaceId ||
        oldWidget.store.accountUid != widget.store.accountUid ||
        oldWidget.store.workspaceRole != widget.store.workspaceRole) {
      unawaited(_reload());
    }
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final workspaces = await _service.list();
      final active = workspaces
          .where((workspace) => workspace.id == widget.store.workspaceId)
          .firstOrNull;
      final members = active == null
          ? <ClubMember>[]
          : await _service.members(active.id);
      final invitations = active?.isOwner ?? false
          ? await _service.pendingInvitations(active!.id)
          : <ClubInvitation>[];
      if (!mounted) return;
      setState(() {
        _workspaces = workspaces;
        _members = members;
        _invitations = invitations;
        _loading = false;
        _loaded = true;
      });
    } catch (e) {
      debugPrint('Could not load workspaces: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _loaded = false;
        });
      }
    }
  }

  Future<void> _run(
    Future<void> Function() task, {
    String Function(Object error)? messageForError,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
      if (mounted) await _reload();
    } catch (e) {
      debugPrint('Workspace action failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              messageForError?.call(e) ?? S.workspaceOperationFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switchTo(String? workspaceId) => _run(() async {
    await widget.onWorkspaceChanged?.call(workspaceId);
  });

  Future<void> _createWorkspace() async {
    final name = await showTextInputDialog(
      context,
      title: S.createWorkspace,
      initial: '',
    );
    if (!mounted) return;
    if (name == null) return;
    if (name.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.workspaceNameRequired)));
      return;
    }

    var moveData = false;
    final hasPersonalData =
        widget.store.workspaceId == null &&
        (widget.store.club.players.isNotEmpty ||
            widget.store.club.teams.isNotEmpty ||
            widget.store.matches.isNotEmpty);
    if (hasPersonalData) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(S.workspaceMoveDataTitle(name)),
          content: Text(S.workspaceMoveDataHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.cancel),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(S.workspaceStartEmpty),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(S.workspaceMoveData),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (choice == null) return;
      moveData = choice;
    }

    await _run(() async {
      final id = await _service.create(name.trim());
      await widget.onWorkspaceChanged?.call(id, movePersonalData: moveData);
    });
  }

  Future<void> _joinWorkspace() async {
    final code = await showTextInputDialog(
      context,
      title: S.workspaceInvitation,
      initial: '',
    );
    if (code == null || code.trim().isEmpty) return;
    await _run(
      () async {
        final workspace = await _service.acceptInvitation(code);
        await widget.onWorkspaceChanged?.call(workspace.id);
      },
      messageForError: (error) =>
          error is FormatException || error is InvalidInvitationException
          ? S.workspaceCodeInvalid
          : S.workspaceOperationFailed,
    );
  }

  Future<void> _createInvitation(ClubWorkspace workspace) async {
    await _run(() async {
      final code = await _service.createInvitation(
        workspace.id,
        workspace.name,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(S.workspaceInviteCreated),
          content: SelectableText(code),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(S.workspaceCopy),
            ),
            FilledButton.icon(
              onPressed: () async {
                await SharePlus.instance.share(
                  ShareParams(
                    text: S.workspaceInviteShare(workspace.name, code),
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.share),
              label: Text(S.workspaceShare),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _shareInvitation(
    ClubWorkspace workspace,
    ClubInvitation invite,
  ) async {
    final code = '${workspace.id}:${invite.id}';
    await SharePlus.instance.share(
      ShareParams(text: S.workspaceInviteShare(workspace.name, code)),
    );
  }

  Future<void> _revokeInvitation(
    ClubWorkspace workspace,
    ClubInvitation invite,
  ) async {
    final ok = await confirmAction(
      context,
      title: S.workspaceRevokeInvite,
      action: S.delete,
      destructive: true,
    );
    if (!ok) return;
    await _run(() => _service.revokeInvitation(workspace.id, invite.id));
  }

  Future<void> _removeMember(ClubWorkspace workspace, ClubMember member) async {
    final label = member.displayName ?? member.email ?? member.uid;
    final ok = await confirmAction(
      context,
      title: S.workspaceRemoveMemberQ(label),
      action: S.workspaceRemoveMember,
      destructive: true,
    );
    if (!ok) return;
    await _run(() => _service.removeMember(workspace.id, member.uid));
  }

  Future<void> _transferOwnership(
    ClubWorkspace workspace,
    ClubMember member,
  ) async {
    final label = member.displayName ?? member.email ?? member.uid;
    final ok = await confirmAction(
      context,
      title: S.workspaceTransferOwnershipQ(label),
      body: S.workspaceTransferOwnershipBody,
      action: S.workspaceTransferOwnership,
    );
    if (!ok) return;
    await _run(() => _service.transferOwnership(workspace.id, member.uid));
  }

  Future<void> _leaveWorkspace(ClubWorkspace workspace) async {
    final ok = await confirmAction(
      context,
      title: S.workspaceLeaveQ,
      body: S.workspaceLeaveBody,
      action: S.workspaceLeave,
      destructive: true,
    );
    if (!ok) return;
    await _run(() async {
      if (!await FirestoreBackend.flush()) {
        throw StateError('Pending changes have not synced.');
      }
      await _service.removeMember(workspace.id, widget.store.accountUid!);
      await widget.onWorkspaceChanged?.call(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final hasOwnedWorkspace = _workspaces.any((workspace) => workspace.isOwner);
    final hasMemberWorkspace = _workspaces.any(
      (workspace) => !workspace.isOwner,
    );
    final canCreateWorkspace =
        _loaded &&
        (_workspaces.isEmpty ||
            active?.isOwner == true ||
            widget.store.workspaceId == null && hasOwnedWorkspace);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.workspaces),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(S.personalWorkspace),
                subtitle: Text(S.personalWorkspaceHint),
                selected: widget.store.workspaceId == null,
                trailing: widget.store.workspaceId == null
                    ? const Icon(Icons.check)
                    : null,
                onTap: _busy || widget.store.workspaceId == null
                    ? null
                    : () => _switchTo(null),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                )
              else
                for (final workspace in _workspaces)
                  ListTile(
                    leading: Icon(
                      workspace.isOwner
                          ? Icons.shield_outlined
                          : Icons.groups_outlined,
                    ),
                    title: Text(workspace.name),
                    subtitle: Text(S.workspaceRole(workspace.role)),
                    selected: workspace.id == widget.store.workspaceId,
                    trailing: workspace.id == widget.store.workspaceId
                        ? const Icon(Icons.check)
                        : null,
                    onTap: _busy || workspace.id == widget.store.workspaceId
                        ? null
                        : () => _switchTo(workspace.id),
                  ),
              const Divider(height: 1),
              if (canCreateWorkspace)
                ListTile(
                  leading: const Icon(Icons.add_business_outlined),
                  title: Text(S.createWorkspace),
                  enabled: !_busy,
                  onTap: _busy ? null : _createWorkspace,
                ),
              if (_loaded && !hasMemberWorkspace)
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: Text(S.joinWorkspace),
                  subtitle: Text(S.workspaceInvitationHint),
                  enabled: !_busy,
                  onTap: _busy ? null : _joinWorkspace,
                ),
            ],
          ),
        ),
        if (active != null) ...[
          const SizedBox(height: 8),
          SectionTitle(S.workspaceMembers),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final member in _members)
                  ListTile(
                    leading: Icon(
                      member.role == 'owner'
                          ? Icons.shield_outlined
                          : Icons.account_circle_outlined,
                    ),
                    title: Text(
                      member.displayName ?? member.email ?? member.uid,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      member.email == null
                          ? S.workspaceRole(member.role)
                          : '${member.email} · ${S.workspaceRole(member.role)}',
                    ),
                    trailing:
                        active.isOwner && member.uid != widget.store.accountUid
                        ? Wrap(
                            spacing: 0,
                            children: [
                              if (member.role == 'member')
                                IconButton(
                                  tooltip: S.workspaceTransferOwnership,
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                            _transferOwnership(active, member),
                                  icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                  ),
                                ),
                              IconButton(
                                tooltip: S.workspaceRemoveMember,
                                onPressed: _busy
                                    ? null
                                    : () => _removeMember(active, member),
                                icon: const Icon(Icons.person_remove_outlined),
                              ),
                            ],
                          )
                        : null,
                  ),
                if (active.isOwner)
                  ListTile(
                    leading: const Icon(Icons.person_add_alt_1),
                    title: Text(S.workspaceInvite),
                    enabled: !_busy,
                    onTap: _busy ? null : () => _createInvitation(active),
                  )
                else
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text(S.workspaceLeave),
                    enabled: !_busy,
                    onTap: _busy ? null : () => _leaveWorkspace(active),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              S.workspaceCollaborationHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (active.isOwner && _invitations.isNotEmpty) ...[
            const SizedBox(height: 8),
            SectionTitle(S.workspacePendingInvites),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final invite in _invitations)
                    ListTile(
                      title: SelectableText('${active.id}:${invite.id}'),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: S.workspaceShare,
                            onPressed: _busy
                                ? null
                                : () => _shareInvitation(active, invite),
                            icon: const Icon(Icons.share_outlined),
                          ),
                          IconButton(
                            tooltip: S.workspaceRevokeInvite,
                            onPressed: _busy
                                ? null
                                : () => _revokeInvitation(active, invite),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

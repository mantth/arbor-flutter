import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../sidebar/terminal_panel.dart';
import 'agent_avatar.dart';
import 'app_components.dart';
import 'code_doc_viewer.dart';
import 'file_preview_modal.dart';
import 'manage_dialogs.dart';
import 'markdown_view.dart';
import 'run_log_timeline.dart';
import 'session_settings_dialog.dart';

class ChatView extends ConsumerStatefulWidget {
  const ChatView({
    super.key,
    this.leadingMenuButton,
    this.onToggleSidebar,
  });

  final Widget? leadingMenuButton;
  final VoidCallback? onToggleSidebar;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  String _fileName(WorkspaceState ws, String id) {
    for (final f in ws.files) {
      if (f.id == id) return f.name;
    }
    return id;
  }

  final _inputCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _inputFocus = FocusNode();
  bool _hasInput = false;

  String _sendKind = 'task';
  String _targetType = 'team';
  final Set<String> _selectedAgentIds = {};
  String _targetRole = '';
  String _title = '';
  bool _showTitle = false;
  bool _forceApproval = false;
  String _approverScope = 'human_or_agent';
  final List<String> _attachedFileIds = [];
  bool _uploading = false;
  bool _dmTerminalMode = false;

  ChatMessage? _replyTo;
  String? _mentionQuery;
  int _mentionIndex = 0;
  int _lastMsgCount = 0;
  String _lastChannelKey = '';
  bool _stickToBottom = true;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _titleCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      final target = _scrollCtrl.position.maxScrollExtent;
      if (animate) {
        _scrollCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      } else {
        _scrollCtrl.jumpTo(target);
      }
    });
  }

  void _onInputChanged(String val) {
    final match = RegExp(r'(^|[^\w@])@([^\s@]*)$').firstMatch(val);
    final next = match?.group(2)?.toLowerCase();
    final hasInput = val.trim().isNotEmpty;
    if (next != _mentionQuery || hasInput != _hasInput) {
      setState(() {
        _mentionQuery = next;
        _mentionIndex = 0;
        _hasInput = hasInput;
      });
    }
  }

  void _insertMention(String name) {
    final current = _inputCtrl.text;
    final replaced = current.replaceFirst(
      RegExp(r'(^|[^\w@])@([^\s@]*)$'),
      '\$1@$name ',
    );
    if (replaced != current) {
      _inputCtrl.text = replaced;
    } else {
      final sep = current.isNotEmpty && !current.endsWith(' ') ? ' ' : '';
      _inputCtrl.text = '$current$sep@$name ';
    }
    _inputCtrl.selection = TextSelection.collapsed(offset: _inputCtrl.text.length);
    setState(() {
      _mentionQuery = null;
      _mentionIndex = 0;
      _hasInput = _inputCtrl.text.trim().isNotEmpty;
    });
    _inputFocus.requestFocus();
  }

  Future<void> _handleSend() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    final ws = ref.read(workspaceProvider);
    final parentId = _replyTo?.id;
    final title = _title.trim();
    final kind = _sendKind;
    final targetType = _targetType;
    final targetAgents = _selectedAgentIds.toList();
    final targetRole = _targetRole;
    final fileIds = [..._attachedFileIds];
    final approval = _forceApproval ? _approverScope : null;
    _inputCtrl.clear();
    setState(() {
      _replyTo = null;
      _mentionQuery = null;
      _hasInput = false;
      _attachedFileIds.clear();
      if (!_showTitle) {
        _title = '';
        _titleCtrl.clear();
      }
    });
    try {
      await ref.read(workspaceProvider.notifier).sendMessage(
            text,
            kind: kind,
            parentId: parentId,
            targetType: targetType,
            targetAgentIds: targetAgents,
            targetRole: targetRole.isEmpty ? null : targetRole,
            title: title,
            fileIds: fileIds,
            forceApprovalScope: approval,
            projectOverride: ws.activeProjectKey.isEmpty ? null : ws.activeProjectKey,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
    if (ws.selectedTeamId != null) _scrollToBottom();
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    final bytes = picked.bytes;
    if (bytes == null) return;
    setState(() => _uploading = true);
    try {
      final uploaded = await ref.read(workspaceProvider.notifier).uploadFile(
            filename: picked.name,
            bytes: bytes,
            description: '',
          );
      if (!mounted || uploaded == null) return;
      setState(() {
        _attachedFileIds.add(uploaded.id);
        _uploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showVaultPicker() async {
    final s = ref.read(stringsProvider);
    final files = ref.read(workspaceProvider).files;
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final c = ArborColors.of(ctx);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppModalHeader(
                title: s.t('attachExistingFile'),
                icon: Icons.folder_copy_outlined,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    if (files.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          s.t('noFilesYet'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                      ),
                    for (final f in files)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: AppCard(
                          color: _attachedFileIds.contains(f.id) ? c.accentSoft : c.controlBg,
                          radius: AppRadius.lg,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          onTap: () {
                            setModalState(() {
                              if (_attachedFileIds.contains(f.id)) {
                                _attachedFileIds.remove(f.id);
                              } else {
                                _attachedFileIds.add(f.id);
                              }
                            });
                            setState(() {});
                          },
                          child: Row(
                            children: [
                              Icon(
                                _attachedFileIds.contains(f.id)
                                    ? Icons.check_circle_rounded
                                    : Icons.insert_drive_file_outlined,
                                size: 15,
                                color: _attachedFileIds.contains(f.id)
                                    ? c.accent
                                    : c.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  f.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontFamily: ArborFonts.mono,
                                    fontFamilyFallback: ArborFonts.monoFallback,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showCreateDmSession(Agent agent, String? projectKey) async {
    final s = ref.read(stringsProvider);
    final c = ArborColors.of(context);
    final titleCtrl = TextEditingController();
    final dirCtrl = TextEditingController(text: agent.workingDir);
    var worktree = agent.worktreeEnabled;
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final dir = dirCtrl.text.trim();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppModalHeader(
                title: s.newDmSession,
                icon: Icons.add_comment_outlined,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: s.t('dmSessionDefaultName', {'n': 1}),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: dirCtrl,
                      decoration: InputDecoration(
                        hintText: agent.workingDir.isNotEmpty
                            ? agent.workingDir
                            : s.workingDir,
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: dir.isEmpty
                          ? null
                          : () => setModalState(() => worktree = !worktree),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: c.controlBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.account_tree_outlined,
                              size: 15,
                              color: dir.isEmpty ? c.textMuted : c.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.t('diffWorktree'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: dir.isEmpty ? c.textMuted : c.textPrimary,
                                ),
                              ),
                            ),
                            Switch.adaptive(
                              value: dir.isNotEmpty && worktree,
                              onChanged: dir.isEmpty
                                  ? null
                                  : (v) => setModalState(() => worktree = v),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppButton(
                          label: s.cancel,
                          tone: AppButtonTone.ghost,
                          compact: true,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: s.t('dmNewSession'),
                          compact: true,
                          onPressed: () async {
                            await ref.read(workspaceProvider.notifier).createDmSession(
                                  agent.id,
                                  title: titleCtrl.text.trim(),
                                  workingDir: dir,
                                  worktreeEnabled: dir.isNotEmpty && worktree,
                                );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    titleCtrl.dispose();
    dirCtrl.dispose();
  }

  Future<void> _showComposerOptions() async {
    final s = ref.read(stringsProvider);
    final ws = ref.read(workspaceProvider);
    final c = ArborColors.of(context);
    final isDm = ws.dmAgentId != null;
    final isChatroom = ws.dmAgentId == null && ws.activeGroupId == null;
    final memberQueryCtrl = TextEditingController();
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final query = memberQueryCtrl.text.trim().toLowerCase();
          final agents = ws.agents.where((a) {
            if (query.isEmpty) return true;
            return a.name.toLowerCase().contains(query) ||
                a.role.toLowerCase().contains(query);
          }).toList();
          final roles = <String>{
            ...kRolePresetPermissions.keys,
            ...ws.roles.map((r) => r.name),
          }.toList();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppModalHeader(
                title: s.t('sendOptions'),
                icon: Icons.tune_rounded,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isChatroom) ...[
                        Text(
                          s.t('sendTarget'),
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final item in const [
                              (value: 'team', labelKey: 'targetAllTeam'),
                              (value: 'agent', labelKey: 'targetAgent'),
                              (value: 'role', labelKey: 'targetRole'),
                            ])
                              _pickChip(
                                ctx,
                                label: s.t(item.labelKey),
                                selected: _targetType == item.value,
                                onTap: () {
                                  setModalState(() => _targetType = item.value);
                                  setState(() {});
                                },
                              ),
                          ],
                        ),
                        if (_targetType == 'agent') ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: memberQueryCtrl,
                            onChanged: (_) => setModalState(() {}),
                            decoration: InputDecoration(
                              hintText: s.t('rosterSearchAgent'),
                              prefixIcon: const Icon(Icons.search_rounded, size: 16),
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final a in agents)
                            InkWell(
                              onTap: () {
                                setModalState(() {
                                  if (_selectedAgentIds.contains(a.id)) {
                                    _selectedAgentIds.remove(a.id);
                                  } else {
                                    _selectedAgentIds.add(a.id);
                                  }
                                });
                                setState(() {});
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  children: [
                                    AgentAvatar(
                                      name: a.name,
                                      id: a.id,
                                      role: a.role,
                                      online: a.online,
                                      size: 22,
                                      showStatus: false,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${a.name} · ${a.role}',
                                        style: TextStyle(fontSize: 12, color: c.textPrimary),
                                      ),
                                    ),
                                    Icon(
                                      _selectedAgentIds.contains(a.id)
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 16,
                                      color: _selectedAgentIds.contains(a.id) ? c.accent : c.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                        if (_targetType == 'role') ...[
                          const SizedBox(height: 8),
                          AppSelect<String>(
                            value: roles.contains(_targetRole) ? _targetRole : roles.first,
                            options: [
                              for (final role in roles)
                                AppSelectOption(value: role, label: role),
                            ],
                            onChanged: (v) {
                              setModalState(() => _targetRole = v);
                              setState(() {});
                            },
                          ),
                        ],
                        const SizedBox(height: 12),
                      ],
                      Text(
                        s.t('messageKind'),
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final kind in kMessageKinds)
                            _pickChip(
                              ctx,
                              label: s.kindLabel(kind),
                              selected: _sendKind == kind,
                              onTap: () {
                                setModalState(() => _sendKind = kind);
                                setState(() {});
                              },
                            ),
                        ],
                      ),
                      if (!isDm) ...[
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            setModalState(() => _showTitle = !_showTitle);
                            setState(() {});
                          },
                          child: Row(
                            children: [
                              Icon(
                                _showTitle ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                size: 16,
                                color: _showTitle ? c.accent : c.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(s.t('messageTitleLabel'), style: TextStyle(fontSize: 12, color: c.textPrimary)),
                            ],
                          ),
                        ),
                        if (_showTitle) ...[
                          const SizedBox(height: 6),
                          TextField(
                            controller: _titleCtrl,
                            onChanged: (v) => _title = v,
                            decoration: InputDecoration(hintText: s.t('messageTitlePlaceholder')),
                          ),
                        ],
                      ],
                      if (ws.projects.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          s.t('projects'),
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        AppSelect<String>(
                          value: ws.activeProjectKey.isNotEmpty
                              ? ws.activeProjectKey
                              : ws.projects.first.key,
                          options: [
                            for (final p in ws.projects)
                              AppSelectOption(value: p.key, label: p.name),
                          ],
                          onChanged: (v) {
                            ref.read(workspaceProvider.notifier).selectProject(v);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton(
                            label: s.close,
                            compact: true,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pickChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final c = ArborColors.of(context);
    return Material(
      color: selected ? c.accentSoft : c.controlBg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? c.accentSoftText : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editMessage(ChatMessage msg) async {
    final s = ref.read(stringsProvider);
    final titleCtrl = TextEditingController(text: msg.title);
    final bodyCtrl = TextEditingController(text: msg.body);
    var requeue = false;
    final canRequeue = msg.deliveries.any(
      (d) => d.status == 'delivered' || d.status == 'acked',
    );
    final needsResubmit = msg.deliveries.any((d) => d.status == 'changes_requested');
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final c = ArborColors.of(ctx);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppModalHeader(
                title: s.edit,
                icon: Icons.edit_outlined,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(hintText: s.t('messageTitlePlaceholder')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bodyCtrl,
                      minLines: 3,
                      maxLines: 8,
                      decoration: InputDecoration(hintText: s.t('messageBodyPlaceholder')),
                    ),
                    if (canRequeue) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => setModalState(() => requeue = !requeue),
                        child: Row(
                          children: [
                            Icon(
                              requeue ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                              size: 16,
                              color: requeue ? c.accent : c.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(s.t('requeueAfterSave'), style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                    if (needsResubmit)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          s.t('resubmitAfterSave'),
                          style: TextStyle(fontSize: 10.5, color: c.amber),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppButton(
                          label: s.cancel,
                          tone: AppButtonTone.ghost,
                          compact: true,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: s.save,
                          compact: true,
                          onPressed: () async {
                            await ref.read(workspaceProvider.notifier).updateMessage(
                                  msg.id,
                                  title: titleCtrl.text.trim(),
                                  body: bodyCtrl.text,
                                  requeue: requeue,
                                );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  Future<void> _deleteMessage(ChatMessage msg) async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('deleteMessage'),
      message: s.confirmDelete(msg.title.isNotEmpty ? msg.title : msg.body),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (ok) {
      await ref.read(workspaceProvider.notifier).deleteMessage(msg.id);
    }
  }

  Future<void> _feedbackMessage(ChatMessage msg) async {
    final s = ref.read(stringsProvider);
    final ctrl = TextEditingController();
    var kind = 'suggestion';
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppModalHeader(
                title: s.t('addFeedback'),
                icon: Icons.chat_bubble_outline_rounded,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSelect<String>(
                      value: kind,
                      options: [
                        for (final k in kFeedbackKinds)
                          AppSelectOption(value: k, label: s.t('fb_$k')),
                      ],
                      onChanged: (v) => setModalState(() => kind = v),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      minLines: 2,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: s.t('feedbackPlaceholder'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppButton(
                          label: s.cancel,
                          tone: AppButtonTone.ghost,
                          compact: true,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: s.t('submitBtn'),
                          compact: true,
                          onPressed: () async {
                            final content = ctrl.text.trim();
                            if (content.isEmpty) return;
                            await ref.read(workspaceProvider.notifier).createFeedback(
                                  messageId: msg.id,
                                  kind: kind,
                                  content: content,
                                );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();
  }

  KeyEventResult _handleComposerKey(
    KeyEvent event,
    List<Agent> mentionCandidates,
    bool sendOnEnter,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (_mentionQuery != null && mentionCandidates.isNotEmpty) {
      if (key == LogicalKeyboardKey.arrowDown) {
        setState(() => _mentionIndex = (_mentionIndex + 1).clamp(0, mentionCandidates.length - 1));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        setState(() => _mentionIndex = (_mentionIndex - 1).clamp(0, mentionCandidates.length - 1));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        _insertMention(mentionCandidates[_mentionIndex.clamp(0, mentionCandidates.length - 1)].name);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape) {
        setState(() {
          _mentionQuery = null;
          _mentionIndex = 0;
        });
        return KeyEventResult.handled;
      }
    }
    final isEnter = key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    final shift = kb.isShiftPressed;
    final ctrlOrMeta = kb.isControlPressed || kb.isMetaPressed;
    if (_inputCtrl.value.composing.isValid) return KeyEventResult.ignored;
    final shouldSend = sendOnEnter
        ? (!shift && !ctrlOrMeta)
        : (ctrlOrMeta && !shift);
    if (shouldSend) {
      _handleSend();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildChannelTitleBar(
    BuildContext context,
    ArborColors c,
    S s,
    WorkspaceState ws,
    String? sessionBadge,
    WorkspaceNotifier notifier,
  ) {
    if (ws.dmAgent != null) {
      final agent = ws.dmAgent!;
      final terminalAvailable = agent.isLocalRuntime || agent.terminalCommand.trim().isNotEmpty;
      return Row(
        children: [
          AgentAvatar(
            name: agent.name,
            id: agent.id,
            role: agent.role,
            online: agent.online,
            size: 32,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        agent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (sessionBadge != null) ...[
                      const SizedBox(width: 6),
                      PillBadge(text: sessionBadge, color: c.controlBg, textColor: c.textSecondary),
                    ],
                    const SizedBox(width: 4),
                    AppIconButton(
                      icon: Icons.add_comment_outlined,
                      tooltip: s.newDmSession,
                      size: 20,
                      iconSize: 14,
                      radius: 6,
                      onTap: () => _showCreateDmSession(agent, ws.activeProjectKey),
                    ),
                    const SizedBox(width: 2),
                    PopupMenuButton<String>(
                      tooltip: s.t('dmModeTerminal'),
                      padding: EdgeInsets.zero,
                      onSelected: (v) {
                        if (v == 'terminal' && !terminalAvailable) return;
                        setState(() => _dmTerminalMode = v == 'terminal');
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'chat',
                          height: 34,
                          child: Text(s.t('dmModeChat'), style: const TextStyle(fontSize: 12)),
                        ),
                        PopupMenuItem(
                          value: 'terminal',
                          height: 34,
                          enabled: terminalAvailable,
                          child: Text(
                            s.t('dmModeTerminal'),
                            style: TextStyle(
                              fontSize: 12,
                              color: terminalAvailable ? null : c.textMuted,
                            ),
                          ),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: _dmTerminalMode ? c.accentSoft : c.controlBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _dmTerminalMode ? Icons.terminal_rounded : Icons.chat_bubble_outline_rounded,
                              size: 12,
                              color: _dmTerminalMode ? c.accentSoftText : c.textSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              _dmTerminalMode ? s.t('dmModeTerminal') : s.t('dmModeChat'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _dmTerminalMode ? c.accentSoftText : c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    PillBadge(text: s.t('dmPrivateTag'), color: c.accentSoft, textColor: c.accentSoftText),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: agent.online ? c.emerald : c.textMuted,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '${agent.online ? s.online : s.offlineLegacy}${agent.role.isNotEmpty ? ' · ${agent.role}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: c.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (ws.activeGroup != null) {
      final group = ws.activeGroup!;
      final memberAgents = ws.agents
          .where((a) => group.memberAgentIds.contains(a.id))
          .toList();
      return Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.groups_rounded, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (sessionBadge != null) ...[
                      const SizedBox(width: 6),
                      PillBadge(text: sessionBadge, color: c.controlBg, textColor: c.textSecondary),
                    ],
                    const SizedBox(width: 4),
                    AppIconButton(
                      icon: Icons.add_comment_outlined,
                      tooltip: s.newGroupSession,
                      size: 20,
                      iconSize: 14,
                      radius: 6,
                      onTap: () async {
                        await notifier.createGroupSession(group.id);
                      },
                    ),
                    const SizedBox(width: 4),
                    PillBadge(text: s.t('groupTag'), color: c.accentSoft, textColor: c.accentSoftText),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      s.t('groupMemberCount', {'n': group.memberAgentIds.length}),
                      style: TextStyle(fontSize: 11, color: c.textMuted),
                    ),
                    if (group.description.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '· ${group.description}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: c.textMuted),
                        ),
                      ),
                    ],
                    if (memberAgents.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      for (final a in memberAgents.take(5))
                        Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: AgentAvatar(
                            name: a.name,
                            id: a.id,
                            role: a.role,
                            online: a.online,
                            size: 16,
                            showStatus: false,
                          ),
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    final agents = ws.activeChannelAgents;
    final onlineCount = agents.where((a) => a.online).length;
    return Row(
      children: [
        Icon(Icons.people_outline_rounded, size: 15, color: c.textSecondary),
        const SizedBox(width: 5),
        Text(
          '${s.t('navAgents')} $onlineCount/${agents.length}',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final a in agents) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () {
                      setState(() {
                        if (_targetType == 'agent') {
                          if (_selectedAgentIds.contains(a.id)) {
                            _selectedAgentIds.remove(a.id);
                          } else {
                            _selectedAgentIds.add(a.id);
                          }
                        }
                      });
                      _insertMention(a.name);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: _targetType == 'agent' && _selectedAgentIds.contains(a.id)
                            ? c.accent
                            : c.controlBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: a.online ? c.emerald : c.textMuted,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            a.name,
                            style: TextStyle(
                              fontSize: 11,
                              color: _targetType == 'agent' && _selectedAgentIds.contains(a.id)
                                  ? Colors.white
                                  : c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryHeader(
    ArborColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
  ) {
    if (ws.visibleMessages.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Center(
        child: ws.loadingMore
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : ws.hasMoreMessages
                ? InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () async {
                      final before = _scrollCtrl.hasClients ? _scrollCtrl.position.maxScrollExtent : 0.0;
                      await notifier.loadOlderMessages();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!_scrollCtrl.hasClients) return;
                        final after = _scrollCtrl.position.maxScrollExtent;
                        _scrollCtrl.jumpTo(after - before);
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.keyboard_arrow_up_rounded, size: 14, color: c.accent),
                          const SizedBox(width: 3),
                          Text(
                            s.loadOlder,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: c.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Text(
                    s.beginningOfChat,
                    style: TextStyle(fontSize: 10.5, color: c.textMuted),
                  ),
      ),
    );
  }

  String? _activeSessionBadge(WorkspaceState ws, S s) {
    if (ws.dmAgentId != null) {
      final list = ws.dmSessionsFor(ws.dmAgentId!);
      if (list.length <= 1) return null;
      final active = ws.activeDmSession;
      if (active == null) return null;
      final idx = list.indexWhere((x) => x.id == active.id);
      return active.title.isNotEmpty ? active.title : s.defaultSessionName(idx + 1);
    }
    if (ws.activeGroupId != null) {
      final list = ws.groupSessionsFor(ws.activeGroupId!);
      if (list.length <= 1) return null;
      final active = ws.activeGroupSession;
      if (active == null) return null;
      final idx = list.indexWhere((x) => x.id == active.id);
      return active.title.isNotEmpty ? active.title : s.defaultSessionName(idx + 1);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final screenWidth = MediaQuery.sizeOf(context).width;

    final channelKey =
        '${ws.selectedTeamId}|${ws.activeProjectKey}|${ws.activeGroupId}|${ws.activeGroupSessionId}|${ws.dmAgentId}|${ws.activeDmSessionId}';
    if (channelKey != _lastChannelKey) {
      _lastChannelKey = channelKey;
      _searchCtrl.clear();
      _replyTo = null;
      _mentionQuery = null;
      _showTitle = false;
      _title = '';
      _titleCtrl.clear();
      _dmTerminalMode = false;
      _attachedFileIds.clear();
      _selectedAgentIds.clear();
      _targetType = 'team';
      _lastMsgCount = ws.visibleMessages.length;
      _stickToBottom = true;
      _scrollToBottom(animate: false);
    }

    final msgs = ws.visibleMessages;
    final msgById = {for (final m in ws.messages) m.id: m};
    final runningRuns = ws.activeChannelRunningRuns;

    if (msgs.length != _lastMsgCount) {
      final grew = msgs.length > _lastMsgCount;
      _lastMsgCount = msgs.length;
      if (grew && _stickToBottom) _scrollToBottom();
    }

    final sessionBadge = _activeSessionBadge(ws, s);
    final channelAgents = ws.activeChannelAgents;
    final mentionCandidates = _mentionQuery == null
        ? const <Agent>[]
        : channelAgents
            .where((a) =>
                _mentionQuery!.isEmpty ||
                a.name.toLowerCase().contains(_mentionQuery!) ||
                a.role.toLowerCase().contains(_mentionQuery!))
            .take(6)
            .toList();
    final attachedFiles = [
      for (final id in _attachedFileIds)
        {
          'id': id,
          'name': _fileName(ws, id),
        },
    ];
    final isDm = ws.dmAgent != null;
    final isGroup = ws.activeGroup != null;
    final sendOnEnter = settings.sendOnEnter;
    final c = ArborColors.of(context);

    final titleBar = _buildChannelTitleBar(context, c, s, ws, sessionBadge, notifier);
    final composerOptionsActive = _sendKind != 'task' ||
        _title.trim().isNotEmpty ||
        _showTitle ||
        (!isGroup && _targetType != 'team');
    final headerH = screenWidth >= 700 ? 20.0 : 12.0;
    final headerV = screenWidth >= 700 ? 12.0 : 10.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: headerH, vertical: headerV),
          decoration: BoxDecoration(color: c.surface),
          child: Row(
            children: [
              ?widget.leadingMenuButton,
              Expanded(child: titleBar),
              const SizedBox(width: 6),
              if (screenWidth >= 700)
                SizedBox(
                  width: screenWidth >= 1100 ? 208 : 176,
                  height: 38,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: notifier.setSearchQuery,
                    style: TextStyle(fontSize: 12.5, color: c.textPrimary),
                    decoration: InputDecoration(
                      hintText: isGroup
                          ? s.t('searchGroup')
                          : isDm
                              ? s.t('searchDm')
                              : s.t('searchChat'),
                      hintStyle: TextStyle(fontSize: 12.5, color: c.textMuted),
                      prefixIcon: Icon(Icons.search_rounded, size: 16, color: c.textMuted),
                      prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 38),
                      suffixIcon: ws.searchQuery.isNotEmpty
                          ? InkWell(
                              onTap: () {
                                _searchCtrl.clear();
                                notifier.setSearchQuery('');
                              },
                              child: Icon(Icons.close_rounded, size: 15, color: c.textMuted),
                            )
                          : null,
                      suffixIconConstraints: const BoxConstraints(minWidth: 28, minHeight: 38),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      filled: true,
                      fillColor: c.controlBg,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: c.accent.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              PopupMenuButton<String>(
                tooltip: s.filterKind,
                initialValue: ws.searchKind,
                onSelected: notifier.setSearchKind,
                padding: EdgeInsets.zero,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: ws.searchKind != 'all' ? c.accentSoft : c.controlBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.filter_list_rounded,
                    size: 17,
                    color: ws.searchKind != 'all' ? c.accentSoftText : c.textSecondary,
                  ),
                ),
                itemBuilder: (_) => [
                  for (final k in ['all', ...kMessageKinds])
                    PopupMenuItem(
                      value: k,
                      height: 34,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.kindLabel(k),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          if (ws.searchKind == k)
                            Icon(Icons.check_rounded, size: 14, color: c.accent),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
              AppIconButton(
                icon: Icons.settings_outlined,
                tooltip: isGroup ? s.t('groupEditTitle') : s.sessionSettings,
                size: 38,
                iconSize: 17,
                radius: 10,
                background: isDark ? c.controlBg : Colors.transparent,
                onTap: () {
                  if (isGroup) {
                    showChatGroupDialog(context, editing: ws.activeGroup);
                  } else {
                    showSessionSettingsDialog(context);
                  }
                },
              ),
              if (widget.onToggleSidebar != null) ...[
                const SizedBox(width: 4),
                AppIconButton(
                  icon: Icons.view_sidebar_outlined,
                  tooltip: s.t('openSidebarPanel'),
                  size: 38,
                  iconSize: 17,
                  radius: 10,
                  background: isDark ? c.controlBg : Colors.transparent,
                  onTap: widget.onToggleSidebar!,
                ),
              ],
            ],
          ),
        ),
        if (ws.error != null && ws.error!.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(headerH, 8, headerH, 0),
            child: ErrorBanner(
              message: '${s.t('apiErrorPrefix')}${ws.error}',
              onRetry: () => notifier.refreshAll(),
              retryLabel: s.refresh,
            ),
          ),
        if (_dmTerminalMode && ws.dmAgent != null)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: TerminalPanel(
                teamId: ws.selectedTeamId ?? '',
                agentId: ws.dmAgent!.id,
                agent: ws.dmAgent,
                compact: true,
              ),
            ),
          )
        else ...[
          Expanded(
            child: Container(
              color: c.canvas,
              child: ws.loading && msgs.isEmpty
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  : (msgs.isEmpty && runningRuns.isEmpty)
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ws.dmAgent != null)
                                AgentAvatar(
                                  name: ws.dmAgent!.name,
                                  id: ws.dmAgent!.id,
                                  role: ws.dmAgent!.role,
                                  online: ws.dmAgent!.online,
                                  size: 42,
                                )
                              else
                                Icon(
                                  isGroup ? Icons.groups_outlined : Icons.smart_toy_outlined,
                                  size: 32,
                                  color: c.textMuted.withValues(alpha: 0.6),
                                ),
                              const SizedBox(height: 10),
                              Text(
                                isGroup
                                    ? s.t('groupEmptyTitle')
                                    : isDm
                                        ? s.t('dmEmptyTitle')
                                        : s.noMessages,
                                style: TextStyle(fontSize: 12.5, color: c.textMuted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isGroup
                                    ? s.t('groupEmptyHint')
                                    : isDm
                                        ? s.t('dmEmptyHint')
                                        : s.t('chatroomEmptyHint'),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, color: c.textMuted),
                              ),
                            ],
                          ),
                        )
                      : NotificationListener<ScrollNotification>(
                          onNotification: (n) {
                            if (n is ScrollUpdateNotification && n.metrics.hasContentDimensions) {
                              final m = n.metrics;
                              _stickToBottom = (m.maxScrollExtent - m.pixels) < 80;
                              if (m.pixels <= 48 && ws.hasMoreMessages && !ws.loadingMore) {
                                notifier.loadOlderMessages();
                              }
                            }
                            return false;
                          },
                          child: ListView.builder(
                            controller: _scrollCtrl,
                            padding: screenWidth >= 700
                                ? const EdgeInsets.symmetric(horizontal: 20, vertical: 20)
                                : const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                            itemCount: 1 + msgs.length + runningRuns.length,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _buildHistoryHeader(c, s, ws, notifier);
                              }
                              final msgIdx = index - 1;
                              if (msgIdx < msgs.length) {
                                final msg = msgs[msgIdx];
                                final parent = msg.parentId.isNotEmpty ? msgById[msg.parentId] : null;
                                return _MessageItem(
                                  message: msg,
                                  parentMessage: parent,
                                  strings: s,
                                  onReply: () {
                                    setState(() => _replyTo = msg);
                                    _inputFocus.requestFocus();
                                  },
                                  onFeedback: () => _feedbackMessage(msg),
                                  onEdit: () => _editMessage(msg),
                                  onDelete: () => _deleteMessage(msg),
                                  onPreviewFile: (f) => showFilePreview(context, f),
                                  onDownloadFile: (f) => downloadArtifactFile(context, ref, f),
                                );
                              }
                              final run = runningRuns[msgIdx - msgs.length];
                              final live = ws.liveLogs[run.id] ?? const [];
                              return _LiveRunCard(
                                run: run,
                                chunks: live,
                                strings: s,
                                onCancel: () {
                                  notifier.cancelRun(run.id);
                                },
                              );
                            },
                          ),
                        ),
            ),
          ),
          if (_mentionQuery != null && !isDm && mentionCandidates.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < mentionCandidates.length; i++)
                    InkWell(
                      onTap: () => _insertMention(mentionCandidates[i].name),
                      child: Container(
                        color: i == _mentionIndex ? c.accentSoft : Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '@${mentionCandidates[i].name}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.accentSoftText,
                                ),
                              ),
                            ),
                            Text(
                              mentionCandidates[i].role,
                              style: TextStyle(fontSize: 10.5, color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Container(
            color: c.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  screenWidth >= 700 ? 16 : 12,
                  10,
                  screenWidth >= 700 ? 16 : 12,
                  12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_replyTo != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.accentSoft.withValues(alpha: isDark ? 0.35 : 0.6),
                          borderRadius: BorderRadius.circular(8),
                          border: Border(left: BorderSide(color: c.accent, width: 2)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${s.replyingTo} ${_replyTo!.senderName}:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: c.accentSoftText,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' ${_replyTo!.title.isNotEmpty ? _replyTo!.title : _replyTo!.body.replaceAll('\n', ' ')}',
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: c.textSecondary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () => setState(() => _replyTo = null),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(Icons.close_rounded, size: 14, color: c.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _buildTargetSummaries(context, s, c),
                    if (attachedFiles.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final f in attachedFiles)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: c.accentSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.attach_file_rounded, size: 12, color: c.accentSoftText),
                                    const SizedBox(width: 3),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 140),
                                      child: Text(
                                        '${f['name']}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontFamily: ArborFonts.mono,
                                          fontFamilyFallback: ArborFonts.monoFallback,
                                          color: c.accentSoftText,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => setState(() => _attachedFileIds.remove(f['id'])),
                                      child: Icon(Icons.close_rounded, size: 12, color: c.accentSoftText),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (!isDm && _showTitle)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: _titleCtrl,
                          onChanged: (v) => setState(() => _title = v),
                          style: TextStyle(fontSize: 12, color: c.textPrimary),
                          decoration: InputDecoration(
                            hintText: s.t('messageTitlePlaceholder'),
                            hintStyle: TextStyle(fontSize: 12, color: c.textMuted),
                            filled: true,
                            fillColor: c.controlBg,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: c.accent.withValues(alpha: 0.45)),
                            ),
                          ),
                        ),
                      ),
                    if (isGroup && ws.activeGroup != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          s.t('groupSendScope'),
                          style: TextStyle(fontSize: 10.5, color: c.textMuted),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PopupMenuButton<String>(
                                tooltip: s.t('approvalOptions'),
                                initialValue: _forceApproval ? _approverScope : '__none__',
                                padding: EdgeInsets.zero,
                                onSelected: (v) {
                                  setState(() {
                                    if (v == '__none__') {
                                      _forceApproval = false;
                                      _approverScope = '';
                                    } else {
                                      _forceApproval = true;
                                      _approverScope = v;
                                    }
                                  });
                                },
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: _forceApproval
                                        ? c.amber.withValues(alpha: isDark ? 0.22 : 0.12)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        Icons.gpp_maybe_outlined,
                                        size: 16,
                                        color: _forceApproval ? c.amber : c.textMuted,
                                      ),
                                      if (_forceApproval)
                                        Positioned(
                                          right: 5,
                                          top: 5,
                                          child: Container(
                                            width: 4,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: c.amber,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                itemBuilder: (_) => [
                                  for (final item in [
                                    ('__none__', s.t('approvalDefault')),
                                    for (final scope in kApproverScopes)
                                      (scope, s.t('scope_${scope}_label')),
                                  ])
                                    PopupMenuItem(
                                      value: item.$1,
                                      height: 34,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.$2,
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                          if ((_forceApproval ? _approverScope : '__none__') == item.$1)
                                            Icon(Icons.check_rounded, size: 14, color: c.amber),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              if (!isDm) ...[
                                SizedBox(width: 4),
                                _ComposerIconButton(
                                  icon: Icons.tune_rounded,
                                  tooltip: s.t('sendOptions'),
                                  onTap: _showComposerOptions,
                                  active: composerOptionsActive,
                                  activeColor: c.accentSoft,
                                  activeIconColor: c.accentSoftText,
                                  dotColor: c.accent,
                                  radius: 12,
                                  size: 32,
                                  iconSize: 16,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Focus(
                                canRequestFocus: false,
                                skipTraversal: true,
                                onKeyEvent: (_, event) =>
                                    _handleComposerKey(event, mentionCandidates, sendOnEnter),
                                child: TextField(
                                  controller: _inputCtrl,
                                  focusNode: _inputFocus,
                                  minLines: 1,
                                  maxLines: 6,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: c.textPrimary,
                                  ),
                                  textInputAction: TextInputAction.newline,
                                  onChanged: _onInputChanged,
                                  decoration: InputDecoration(
                                    hintText: isGroup && ws.activeGroup != null
                                        ? s.t('groupPlaceholder', {'name': ws.activeGroup!.name})
                                        : isDm && ws.dmAgent != null
                                            ? s.t('dmPlaceholder', {'name': ws.dmAgent!.name})
                                            : s.t('chatPlaceholder'),
                                    hintStyle: TextStyle(fontSize: 13.5, color: c.textMuted),
                                    filled: true,
                                    fillColor: c.controlBg,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.fromLTRB(14, 10, 44, 10),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: _buildAttachButton(context, s, ws, c),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: (ws.sending || !_hasInput) ? null : _handleSend,
                          style: FilledButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: c.accent.withValues(alpha: 0.5),
                            disabledForegroundColor: Colors.white,
                            minimumSize: const Size(0, 40),
                            padding: EdgeInsets.symmetric(
                              horizontal: screenWidth >= 640 ? 16 : 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ws.sending)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                const Icon(Icons.send_rounded, size: 14),
                              if (screenWidth >= 640) ...[
                                const SizedBox(width: 6),
                                Text(
                                  s.send,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),        ],
      ],
    );
  }

  Widget _buildAttachButton(
    BuildContext context,
    S s,
    WorkspaceState ws,
    ArborColors c,
  ) {
    if (_uploading) {
      return const SizedBox(
        width: 28,
        height: 28,
        child: Center(
          child: SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (ws.files.isEmpty) {
      return _ComposerIconButton(
        icon: Icons.add_rounded,
        tooltip: s.t('uploadLocalFile'),
        onTap: _pickAndUpload,
        size: 28,
        iconSize: 14,
        radius: 8,
      );
    }
    return PopupMenuButton<String>(
      tooltip: s.t('addAttachment'),
      padding: EdgeInsets.zero,
      onSelected: (v) {
        if (v == 'upload') _pickAndUpload();
        if (v == 'vault') _showVaultPicker();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'upload',
          height: 34,
          child: Text(s.t('uploadLocalFile'), style: const TextStyle(fontSize: 12)),
        ),
        PopupMenuItem(
          value: 'vault',
          height: 34,
          child: Text(s.t('attachExistingFile'), style: const TextStyle(fontSize: 12)),
        ),
      ],
      child: SizedBox(
        width: 28,
        height: 28,
        child: Icon(Icons.add_rounded, size: 14, color: c.textMuted),
      ),
    );
  }

  Widget _buildTargetSummaries(BuildContext context, S s, ArborColors c) {
    final ws = ref.read(workspaceProvider);
    final items = <Widget>[];
    final isChatroom = ws.dmAgentId == null && ws.activeGroupId == null;
    if (isChatroom &&
        (_targetType != 'team' || _selectedAgentIds.isNotEmpty || _targetRole.isNotEmpty)) {
      final label = _targetType == 'agent'
          ? (_selectedAgentIds.isEmpty
              ? s.t('targetAgent')
              : s.t('selectedMembers', {'n': _selectedAgentIds.length}))
          : _targetType == 'role'
              ? '${s.t('targetRole')}: ${_targetRole.isEmpty ? '-' : _targetRole}'
              : s.t('targetAllTeam');
      items.add(_summaryChip(context, Icons.group_outlined, label, _showComposerOptions));
    }
    if (_sendKind != 'task') {
      items.add(_summaryChip(
        context,
        Icons.label_outline_rounded,
        s.kindLabel(_sendKind),
        _showComposerOptions,
      ));
    }
    if (!_showTitle && _title.trim().isNotEmpty) {
      items.add(_summaryChip(
        context,
        Icons.title_rounded,
        _title.trim(),
        () => setState(() => _showTitle = true),
      ));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 6, runSpacing: 4, children: items),
    );
  }

  Widget _summaryChip(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    final c = ArborColors.of(context);
    return Material(
      color: c.controlBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        hoverColor: c.subtleHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: c.textMuted),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: c.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerIconButton extends StatefulWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    this.activeColor,
    this.activeIconColor,
    this.dotColor,
    this.size = 32,
    this.iconSize = 16,
    this.radius = 12,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  final Color? activeColor;
  final Color? activeIconColor;
  final Color? dotColor;
  final double size;
  final double iconSize;
  final double radius;

  @override
  State<_ComposerIconButton> createState() => _ComposerIconButtonState();
}

class _ComposerIconButtonState extends State<_ComposerIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final bg = widget.active
        ? (widget.activeColor ?? c.accentSoft)
        : (_hovered ? c.subtleHover : Colors.transparent);
    final fg = widget.active
        ? (widget.activeIconColor ?? c.accentSoftText)
        : (_hovered ? c.textSecondary : c.textMuted);
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          onTap: widget.onTap,
          onHover: (value) {
            if (_hovered != value) setState(() => _hovered = value);
          },
          hoverColor: Colors.transparent,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(widget.icon, size: widget.iconSize, color: fg),
                if (widget.active)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.dotColor ?? c.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageItem extends StatelessWidget {
  const _MessageItem({
    required this.message,
    required this.parentMessage,
    required this.strings,
    required this.onReply,
    required this.onFeedback,
    required this.onEdit,
    required this.onDelete,
    required this.onPreviewFile,
    required this.onDownloadFile,
  });

  final ChatMessage message;
  final ChatMessage? parentMessage;
  final S strings;
  final VoidCallback onReply;
  final VoidCallback onFeedback;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<ArtifactFile> onPreviewFile;
  final ValueChanged<ArtifactFile> onDownloadFile;

  static final _timeFmt = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);

    if (message.senderType == 'system') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.memory_rounded, size: 12.5, color: c.textMuted),
                    const SizedBox(width: 5),
                    Text(
                      message.title.isNotEmpty ? message.title : strings.kindLabel(message.kind),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                    ),
                  ],
                ),
                if (message.body.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    message.body,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: c.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final isHuman = message.senderType == 'human';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final name = message.senderName.isNotEmpty ? message.senderName : message.senderId;
    final files = message.files.isNotEmpty
        ? message.files
        : <ArtifactFile>[]; // file list is embedded by API when present

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isHuman ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isHuman) ...[
            AgentAvatar(
              name: name,
              id: message.senderId,
              role: message.senderRole,
              showStatus: false,
              size: 30,
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment:
                    isHuman ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 2, right: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        if (message.senderRole.isNotEmpty && !isHuman) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: c.controlBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              message.senderRole,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        if (message.project.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: c.emerald.withValues(alpha: dark ? 0.18 : 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              message.project,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: c.emerald,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        if (message.createdAt != null) ...[
                          Text(
                            _timeFmt.format(message.createdAt!),
                            style: TextStyle(fontSize: 10, color: c.textMuted),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (message.editedAt != null)
                          Text(
                            '(${strings.t('edited')})',
                            style: TextStyle(fontSize: 10, color: c.textMuted),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isHuman
                          ? (dark ? const Color(0xFF343434) : const Color(0xFFE5E5E5))
                          : c.surface,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isHuman ? 16 : 4),
                        topRight: Radius.circular(isHuman ? 4 : 16),
                        bottomLeft: const Radius.circular(16),
                        bottomRight: const Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (parentMessage != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: c.controlBg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border(left: BorderSide(color: c.accent, width: 2.5)),
                            ),
                            child: Text(
                              '${parentMessage!.senderName}: ${parentMessage!.title.isNotEmpty ? parentMessage!.title : parentMessage!.body.replaceAll('\n', ' ')}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: c.textSecondary),
                            ),
                          ),
                        if (message.title.isNotEmpty || message.kind != 'update') ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: isHuman
                                        ? (dark
                                            ? Colors.white.withValues(alpha: 0.1)
                                            : Colors.black.withValues(alpha: 0.06))
                                        : c.accentSoft,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    strings.kindLabel(message.kind).toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: isHuman
                                          ? (dark ? c.textSecondary : c.textSecondary)
                                          : c.accentSoftText,
                                    ),
                                  ),
                                ),
                                if (message.title.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      message.title,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        MarkdownView(data: message.body),
                        if (files.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final f in files)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: c.controlBg,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.attach_file_rounded, size: 12, color: c.textSecondary),
                                      const SizedBox(width: 4),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 150),
                                        child: Text(
                                          f.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textPrimary),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: () => onPreviewFile(f),
                                        child: Icon(Icons.visibility_outlined, size: 13, color: c.textSecondary),
                                      ),
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: () => onDownloadFile(f),
                                        child: Icon(Icons.download_rounded, size: 13, color: c.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (message.deliveries.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final d in message.deliveries)
                                _DeliveryChip(delivery: d, strings: strings),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (message.feedbacks.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final fb in message.feedbacks)
                            Container(
                              margin: const EdgeInsets.only(bottom: 3),
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PillBadge(
                                    text: strings.t('fb_${fb.kind}'),
                                    color: c.accentSoft,
                                    textColor: c.accentSoftText,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '${fb.authorName}: ${fb.content}',
                                      style: TextStyle(fontSize: 10.5, color: c.textSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _actionBtn(c, Icons.reply_rounded, strings.reply, onReply),
                        _actionBtn(c, Icons.chat_bubble_outline_rounded, strings.t('addFeedback'), onFeedback),
                        _actionBtn(c, Icons.edit_outlined, strings.edit, onEdit),
                        _actionBtn(c, Icons.delete_outline_rounded, strings.delete, onDelete, danger: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isHuman) ...[
            const SizedBox(width: 10),
            AgentAvatar(
              name: name,
              id: message.senderId,
              human: true,
              showStatus: false,
              size: 30,
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionBtn(
    ArborColors c,
    IconData icon,
    String tooltip,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            icon,
            size: 13.5,
            color: danger ? c.rose.withValues(alpha: 0.75) : c.textMuted,
          ),
        ),
      ),
    );
  }
}

class _DeliveryChip extends StatelessWidget {
  const _DeliveryChip({required this.delivery, required this.strings});

  final Delivery delivery;
  final S strings;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final color = switch (delivery.status) {
      'acked' || 'delivered' => c.emerald,
      'awaiting_approval' => c.amber,
      'rejected' || 'changes_requested' => c.rose,
      _ => c.accent,
    };
    final label = '${delivery.recipientName.isNotEmpty ? '${delivery.recipientName} · ' : ''}${strings.deliveryLabel(delivery.status)}';
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: color),
      ),
    );
    if (delivery.ackNote.isEmpty) return chip;
    return Tooltip(message: delivery.ackNote, child: chip);
  }
}

class _LiveRunCard extends StatefulWidget {
  const _LiveRunCard({
    required this.run,
    required this.chunks,
    required this.strings,
    required this.onCancel,
  });

  final AgentRun run;
  final List<RunLogChunk> chunks;
  final S strings;
  final VoidCallback onCancel;

  @override
  State<_LiveRunCard> createState() => _LiveRunCardState();
}

class _LiveRunCardState extends State<_LiveRunCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final run = widget.run;
    final name = run.agentName.isNotEmpty ? run.agentName : run.agentId;
    final chunks = widget.chunks;
    final expanded = _expanded;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AgentAvatar(name: name, id: run.agentId, online: true, size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            run.status,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: c.accentSoftText,
                            ),
                          ),
                        ),
                        AppIconButton(
                          icon: expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          tooltip: expanded
                              ? widget.strings.t('runLogCollapse')
                              : widget.strings.t('runLogExpand'),
                          size: 24,
                          iconSize: 15,
                          onTap: () => setState(() => _expanded = !_expanded),
                        ),
                        AppIconButton(
                          icon: Icons.stop_circle_outlined,
                          tooltip: widget.strings.t('runCancel'),
                          size: 24,
                          iconSize: 15,
                          color: c.rose,
                          onTap: widget.onCancel,
                        ),
                      ],
                    ),
                    if (chunks.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: expanded ? 420 : 180),
                        child: SingleChildScrollView(
                          child: RunLogTimeline(
                            chunks: chunks,
                            strings: widget.strings,
                            compact: !expanded,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

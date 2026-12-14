import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';
import 'run_log_timeline.dart';
import 'session_settings_dialog.dart';

const _filterKinds = [
  'all',
  'task',
  'handoff',
  'doc_sync',
  'question',
  'update',
];

class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _inputCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _inputFocus = FocusNode();

  String _sendKind = 'task';
  ChatMessage? _replyTo;
  String? _mentionQuery;
  int _lastMsgCount = 0;
  String _lastChannelKey = '';

  @override
  void dispose() {
    _inputCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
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
    setState(() {
      _mentionQuery = match?.group(2)?.toLowerCase();
    });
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
    setState(() => _mentionQuery = null);
    _inputFocus.requestFocus();
  }

  Future<void> _handleSend() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    final parentId = _replyTo?.id;
    _inputCtrl.clear();
    setState(() {
      _replyTo = null;
      _mentionQuery = null;
    });
    await ref
        .read(workspaceProvider.notifier)
        .sendMessage(text, kind: _sendKind, parentId: parentId);
    _scrollToBottom();
  }

  String? _activeSessionBadge(
    WorkspaceState ws,
    String Function(int) defaultName,
  ) {
    if (ws.dmAgentId != null) {
      final list = ws.dmSessionsFor(ws.dmAgentId!);
      if (list.length <= 1) return null;
      final active = ws.activeDmSession;
      if (active == null) return null;
      final idx = list.indexWhere((x) => x.id == active.id);
      return active.title.isNotEmpty ? active.title : defaultName(idx + 1);
    }
    if (ws.activeGroupId != null) {
      final list = ws.groupSessionsFor(ws.activeGroupId!);
      if (list.length <= 1) return null;
      final active = ws.activeGroupSession;
      if (active == null) return null;
      final idx = list.indexWhere((x) => x.id == active.id);
      return active.title.isNotEmpty ? active.title : defaultName(idx + 1);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ATeamColors.of(context);

    final channelKey =
        '${ws.selectedTeamId}|${ws.activeProjectKey}|${ws.activeGroupId}|${ws.activeGroupSessionId}|${ws.dmAgentId}|${ws.activeDmSessionId}';
    if (channelKey != _lastChannelKey) {
      _lastChannelKey = channelKey;
      _searchCtrl.clear();
      _replyTo = null;
      _mentionQuery = null;
      _lastMsgCount = ws.visibleMessages.length;
      _scrollToBottom(animate: false);
    }

    final msgs = ws.visibleMessages;
    final msgById = {for (final m in ws.messages) m.id: m};
    final runningRuns = ws.activeChannelRunningRuns;

    if (msgs.length != _lastMsgCount) {
      final grew = msgs.length > _lastMsgCount;
      _lastMsgCount = msgs.length;
      if (grew) _scrollToBottom();
    }

    final sessionBadge = _activeSessionBadge(ws, s.defaultSessionName);
    final channelAgents = ws.activeChannelAgents;
    final mentionCandidates = _mentionQuery == null
        ? const <Agent>[]
        : channelAgents
            .where(
              (a) =>
                  _mentionQuery!.isEmpty ||
                  a.name.toLowerCase().contains(_mentionQuery!) ||
                  a.role.toLowerCase().contains(_mentionQuery!),
            )
            .take(6)
            .toList();

    return Column(
      children: [
        // Top Channel Header (aligned with Web CollaborationFeed.tsx)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Row(
            children: [
              ?widget.leadingMenuButton,
              Expanded(
                child: _buildChannelTitleBar(context, c, s, ws, sessionBadge, notifier),
              ),
              const SizedBox(width: 8),
              // Compact search box on wider screens
              if (MediaQuery.sizeOf(context).width >= 640)
                SizedBox(
                  width: 170,
                  height: 32,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: notifier.setSearchQuery,
                    style: TextStyle(fontSize: 12, color: c.textPrimary),
                    decoration: InputDecoration(
                      hintText: s.searchMessages,
                      hintStyle: TextStyle(fontSize: 12, color: c.textMuted),
                      prefixIcon: Icon(Icons.search_rounded, size: 15, color: c.textMuted),
                      prefixIconConstraints: const BoxConstraints(minWidth: 30),
                      suffixIcon: ws.searchQuery.isNotEmpty
                          ? InkWell(
                              onTap: () {
                                _searchCtrl.clear();
                                notifier.setSearchQuery('');
                              },
                              child: Icon(Icons.close_rounded, size: 14, color: c.textMuted),
                            )
                          : null,
                      suffixIconConstraints: const BoxConstraints(minWidth: 26),
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              // Message kind filter (Web IconSelect style)
              PopupMenuButton<String>(
                tooltip: s.filterKind,
                initialValue: ws.searchKind,
                onSelected: notifier.setSearchKind,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: ws.searchKind != 'all' ? c.accentSoft : c.controlBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.filter_list_rounded,
                        size: 16,
                        color: ws.searchKind != 'all'
                            ? c.accentSoftText
                            : c.textSecondary,
                      ),
                    ),
                    if (ws.searchKind != 'all')
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                itemBuilder: (_) => _filterKinds
                    .map(
                      (k) => PopupMenuItem(
                        value: k,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.kindLabel(k),
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                            if (ws.searchKind == k)
                              Icon(Icons.check_rounded, size: 14, color: c.accent),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(width: 6),
              // Session settings gear button right next to filter
              Tooltip(
                message: s.sessionSettings,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => showSessionSettingsDialog(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: c.controlBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.settings_outlined,
                      size: 16,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Error banner
        if (ws.error != null && ws.error!.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: c.rose.withValues(alpha: 0.12),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 15, color: c.rose),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ws.error!,
                    style: TextStyle(fontSize: 12, color: c.rose),
                  ),
                ),
                TextButton(
                  onPressed: () => notifier.refreshAll(),
                  child: Text(s.refresh, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

        // Message stream (Web bg-slate-50 / dark:bg-slate-950)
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
                                online: ws.dmAgent!.online,
                                size: 42,
                              )
                            else
                              Icon(
                                ws.activeGroup != null
                                    ? Icons.groups_outlined
                                    : Icons.smart_toy_outlined,
                                size: 32,
                                color: c.textMuted.withValues(alpha: 0.6),
                              ),
                            const SizedBox(height: 10),
                            Text(
                              s.noMessages,
                              style: TextStyle(fontSize: 12.5, color: c.textMuted),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        itemCount: 1 + msgs.length + runningRuns.length,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _buildHistoryHeader(c, s, ws, notifier);
                          }
                          final msgIdx = index - 1;
                          if (msgIdx < msgs.length) {
                            final msg = msgs[msgIdx];
                            final parent = msg.parentId.isNotEmpty
                                ? msgById[msg.parentId]
                                : null;
                            return _MessageItem(
                              message: msg,
                              parentMessage: parent,
                              strings: s,
                              onReply: () {
                                setState(() => _replyTo = msg);
                                _inputFocus.requestFocus();
                              },
                            );
                          }
                          final run = runningRuns[msgIdx - msgs.length];
                          final live = ws.liveLogs[run.id] ?? const [];
                          return _LiveRunCard(
                            run: run,
                            chunks: live,
                            strings: s,
                          );
                        },
                      ),
          ),
        ),

        // @Mention Autocomplete Bar (if active)
        if (_mentionQuery != null &&
            ws.dmAgentId == null &&
            mentionCandidates.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final agent in mentionCandidates) ...[
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      avatar: AgentAvatar(
                        name: agent.name,
                        online: agent.online,
                        size: 18,
                      ),
                      label: Text(
                        '@${agent.name}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onPressed: () => _insertMention(agent.name),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ),

        // Composer (Web bg-white / dark:bg-slate-900 with tonal fill textarea)
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_replyTo != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.controlBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.reply_rounded,
                          size: 14,
                          color: c.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${s.replyingTo} ${_replyTo!.senderName}: ${_replyTo!.body.replaceAll('\n', ' ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _replyTo = null),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: s.filterKind,
                      initialValue: _sendKind,
                      onSelected: (v) => setState(() => _sendKind = v),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: c.controlBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          s.kindLabel(_sendKind),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      itemBuilder: (_) => _filterKinds
                          .where((k) => k != 'all')
                          .map(
                            (k) => PopupMenuItem(
                              value: k,
                              child: Text(
                                s.kindLabel(k),
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        focusNode: _inputFocus,
                        minLines: 1,
                        maxLines: 5,
                        style: TextStyle(fontSize: 13, color: c.textPrimary),
                        textInputAction: TextInputAction.send,
                        onChanged: _onInputChanged,
                        onSubmitted: (_) => _handleSend(),
                        decoration: InputDecoration(
                          hintText: s.sendPlaceholder,
                          hintStyle: TextStyle(fontSize: 12.5, color: c.textMuted),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 38,
                      child: FilledButton(
                        onPressed: ws.sending ? null : _handleSend,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: ws.sending
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChannelTitleBar(
    BuildContext context,
    ATeamColors c,
    S s,
    WorkspaceState ws,
    String? sessionBadge,
    WorkspaceNotifier notifier,
  ) {
    if (ws.dmAgent != null) {
      final agent = ws.dmAgent!;
      return Row(
        children: [
          AgentAvatar(name: agent.name, online: agent.online, size: 28),
          const SizedBox(width: 9),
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
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (sessionBadge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: c.subtleHover,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          sessionBadge,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Tooltip(
                      message: s.newDmSession,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => notifier.createDmSession(agent.id),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            Icons.add_comment_outlined,
                            size: 15,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        s.privateTag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: c.accentSoftText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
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
                    Text(
                      '${agent.online ? s.online : s.offline}${agent.role.isNotEmpty ? ' · ${agent.role}' : ''}',
                      style: TextStyle(fontSize: 11, color: c.textMuted),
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
      return Row(
        children: [
          Icon(Icons.groups_rounded, size: 18, color: c.accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ),
          if (sessionBadge != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: c.subtleHover,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                sessionBadge,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
          Tooltip(
            message: s.newGroupSession,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => notifier.createGroupSession(group.id),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(
                  Icons.add_comment_outlined,
                  size: 15,
                  color: c.textMuted,
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Chatroom: Click-to-mention member strip (matching Web)
    final agents = ws.activeChannelAgents;
    final onlineCount = agents.where((a) => a.online).length;
    return Row(
      children: [
        Icon(Icons.people_outline_rounded, size: 15, color: c.textSecondary),
        const SizedBox(width: 5),
        Text(
          '${s.members} $onlineCount/${agents.length}',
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
                    onTap: () => _insertMention(a.name),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: c.subtleHover,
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
                              color: c.textSecondary,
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
    ATeamColors c,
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
                    onTap: notifier.loadOlderMessages,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 14,
                            color: c.accent,
                          ),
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
}

class _MessageItem extends StatelessWidget {
  const _MessageItem({
    required this.message,
    required this.parentMessage,
    required this.strings,
    required this.onReply,
  });

  final ChatMessage message;
  final ChatMessage? parentMessage;
  final S strings;
  final VoidCallback onReply;

  static final _timeFmt = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    final theme = Theme.of(context);

    // Centered system notice (matching Web)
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
                      message.title.isNotEmpty
                          ? message.title
                          : strings.kindLabel(message.kind),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isHuman ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isHuman) ...[
            AgentAvatar(
              name: message.senderName.isNotEmpty
                  ? message.senderName
                  : message.senderId,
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
                  // Sender meta header
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 2, right: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message.senderName.isNotEmpty
                              ? message.senderName
                              : message.senderType,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: c.subtleHover,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            strings.kindLabel(message.kind),
                            style: TextStyle(
                              fontSize: 10,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        if (message.createdAt != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            _timeFmt.format(message.createdAt!),
                            style: TextStyle(fontSize: 10.5, color: c.textMuted),
                          ),
                        ],
                        const SizedBox(width: 4),
                        Tooltip(
                          message: strings.reply,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(5),
                            onTap: onReply,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                Icons.reply_rounded,
                                size: 13.5,
                                color: c.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bubble card (Web borderless clean tonal/surface card)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isHuman ? c.accentSoft : c.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (parentMessage != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: c.controlBg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border(
                                left: BorderSide(color: c.accent, width: 2.5),
                              ),
                            ),
                            child: Text(
                              '${parentMessage!.senderName}: ${parentMessage!.body.replaceAll('\n', ' ')}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        if (message.title.isNotEmpty) ...[
                          Text(
                            message.title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        MarkdownBody(
                          data: message.body,
                          selectable: true,
                          styleSheet: MarkdownStyleSheet(
                            p: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5,
                              height: 1.55,
                              color: c.textPrimary,
                            ),
                            code: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: c.textPrimary,
                              backgroundColor: c.controlBg,
                            ),
                            codeblockDecoration: BoxDecoration(
                              color: c.controlBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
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
                ],
              ),
            ),
          ),
        ],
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
    final c = ATeamColors.of(context);
    final color = switch (delivery.status) {
      'acked' => c.emerald,
      'awaiting_approval' => c.amber,
      'rejected' => c.rose,
      _ => c.accent,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${delivery.recipientName.isNotEmpty ? '${delivery.recipientName} · ' : ''}${strings.deliveryLabel(delivery.status)}',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

class _LiveRunCard extends StatelessWidget {
  const _LiveRunCard({
    required this.run,
    required this.chunks,
    required this.strings,
  });

  final AgentRun run;
  final List<RunLogChunk> chunks;
  final S strings;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    final name = run.agentName.isNotEmpty ? run.agentName : run.agentId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AgentAvatar(name: name, online: true, size: 30),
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.accent,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          run.status,
                          style: TextStyle(fontSize: 11, color: c.accent),
                        ),
                      ],
                    ),
                    if (chunks.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      RunLogTimeline(
                        chunks: chunks,
                        strings: strings,
                        compact: true,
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

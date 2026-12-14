import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';
import 'session_settings_dialog.dart';

const _messageKinds = [
  'all',
  'task',
  'update',
  'question',
  'decision',
  'artifact',
  'handoff',
];

class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  String _sendKind = 'task';
  int _lastMsgCount = 0;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSend() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    await ref
        .read(workspaceProvider.notifier)
        .sendMessage(text, kind: _sendKind);
    _scrollToBottom();
  }

  String _channelTitle(WorkspaceState ws, String chatroomLabel) {
    if (ws.dmAgent != null) return ws.dmAgent!.name;
    if (ws.activeGroup != null) return ws.activeGroup!.name;
    if (ws.activeProjectKey.isNotEmpty) {
      for (final p in ws.projects) {
        if (p.key == ws.activeProjectKey) return '$chatroomLabel · ${p.name}';
      }
    }
    return chatroomLabel;
  }

  String? _activeSessionBadge(WorkspaceState ws, String Function(int) defaultName) {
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
    final msgs = ws.visibleMessages;
    final runningRuns = ws.activeChannelRunningRuns;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (msgs.length != _lastMsgCount) {
      final grew = msgs.length > _lastMsgCount;
      _lastMsgCount = msgs.length;
      if (grew) _scrollToBottom();
    }

    final sessionBadge = _activeSessionBadge(ws, s.defaultSessionName);

    return Column(
      children: [
        // Top Channel Header
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: Row(
            children: [
              ?widget.leadingMenuButton,
              if (ws.dmAgent != null) ...[
                AgentAvatar(
                  name: ws.dmAgent!.name,
                  online: ws.dmAgent!.online,
                  size: 28,
                ),
                const SizedBox(width: 10),
              ] else if (ws.activeGroup != null) ...[
                Icon(Icons.groups_rounded, size: 20, color: cs.primary),
                const SizedBox(width: 8),
              ] else ...[
                Icon(Icons.forum_rounded, size: 20, color: cs.primary),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        _channelTitle(ws, s.chatroom),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (sessionBadge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          sessionBadge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (ws.dmAgentId != null)
                IconButton(
                  tooltip: s.newDmSession,
                  icon: const Icon(Icons.add_comment_outlined, size: 19),
                  onPressed: () => notifier.createDmSession(ws.dmAgentId!),
                ),
              if (ws.activeGroupId != null)
                IconButton(
                  tooltip: s.newGroupSession,
                  icon: const Icon(Icons.add_comment_outlined, size: 19),
                  onPressed: () => notifier.createGroupSession(ws.activeGroupId!),
                ),
              // Message kind filter
              PopupMenuButton<String>(
                tooltip: s.filterKind,
                initialValue: ws.searchKind,
                onSelected: notifier.setSearchKind,
                icon: Icon(
                  Icons.filter_list_rounded,
                  size: 20,
                  color: ws.searchKind == 'all'
                      ? cs.onSurfaceVariant
                      : cs.primary,
                ),
                itemBuilder: (_) => _messageKinds
                    .map(
                      (k) => PopupMenuItem(
                        value: k,
                        child: Text(k == 'all' ? s.allKinds : k),
                      ),
                    )
                    .toList(),
              ),
              // Session settings button right next to message kind filter
              IconButton(
                tooltip: s.sessionSettings,
                icon: const Icon(Icons.tune_rounded, size: 20),
                onPressed: () => showSessionSettingsDialog(context),
              ),
            ],
          ),
        ),

        // Error banner
        if (ws.error != null && ws.error!.isNotEmpty)
          MaterialBanner(
            content: Text(ws.error!),
            backgroundColor: cs.errorContainer,
            actions: [
              TextButton(
                onPressed: () => notifier.refreshAll(),
                child: Text(s.refresh),
              ),
            ],
          ),

        // Message list
        Expanded(
          child: ws.loading && msgs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : msgs.isEmpty
                  ? Center(
                      child: Text(
                        s.noMessages,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: msgs.length + (ws.hasMoreMessages ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (ws.hasMoreMessages && index == 0) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TextButton(
                                onPressed: ws.loadingMore
                                    ? null
                                    : notifier.loadOlderMessages,
                                child: ws.loadingMore
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(s.loadOlder),
                              ),
                            ),
                          );
                        }
                        final msg = msgs[ws.hasMoreMessages ? index - 1 : index];
                        return _MessageBubble(message: msg);
                      },
                    ),
        ),

        // Live running indicator
        if (runningRuns.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: cs.primary.withValues(alpha: 0.08),
            child: Row(
              children: [
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    runningRuns
                        .map((r) => r.agentName.isNotEmpty ? r.agentName : r.agentId)
                        .join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Composer
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                PopupMenuButton<String>(
                  tooltip: s.filterKind,
                  initialValue: _sendKind,
                  onSelected: (v) => setState(() => _sendKind = v),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: cs.outlineVariant),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _sendKind,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  itemBuilder: (_) => _messageKinds
                      .where((k) => k != 'all')
                      .map((k) => PopupMenuItem(value: k, child: Text(k)))
                      .toList(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _handleSend(),
                    decoration: InputDecoration(
                      hintText: s.sendPlaceholder,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: ws.sending ? null : _handleSend,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: ws.sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  static final _timeFmt = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final isHuman = message.senderType == 'human';
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isHuman
                      ? cs.primary.withValues(alpha: 0.12)
                      : cs.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isHuman
                        ? cs.primary.withValues(alpha: 0.25)
                        : cs.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message.senderName.isNotEmpty
                              ? message.senderName
                              : message.senderType,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isHuman ? cs.primary : cs.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            message.kind,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (message.createdAt != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            _timeFmt.format(message.createdAt!),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (message.title.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        message.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    MarkdownBody(
                      data: message.body,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet(
                        p: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                        code: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          backgroundColor: cs.surfaceContainerHighest,
                        ),
                      ),
                    ),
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

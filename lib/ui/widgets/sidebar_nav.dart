import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';

class SidebarNav extends ConsumerStatefulWidget {
  const SidebarNav({super.key, this.onNavigate});

  final VoidCallback? onNavigate;

  @override
  ConsumerState<SidebarNav> createState() => _SidebarNavState();
}

class _SidebarNavState extends ConsumerState<SidebarNav> {
  final Set<String> _expandedGroups = {};
  final Set<String> _expandedDms = {};

  Future<void> _confirmDeleteSession({
    required String title,
    required Future<void> Function() onDelete,
  }) async {
    final s = ref.read(stringsProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.removeSession),
        content: Text(s.removeSessionConfirm(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.remove),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final profile = ref.watch(serverStoreProvider.select((st) => st.activeProfile));
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      color: cs.surface,
      child: Column(
        children: [
          // Header: Server + WS Status + Team dropdown
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.hub_rounded, color: cs.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        profile?.name ?? s.appTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: ws.wsConnected ? s.connected : s.reconnecting,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ws.wsConnected
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: s.refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      onPressed: () => notifier.refreshAll(),
                    ),
                  ],
                ),
                if (ws.teams.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: ws.selectedTeamId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: ws.teams
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(
                              t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id != null) notifier.selectTeam(id);
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          // Scrollable navigation body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              children: [
                // Chatroom
                _NavTile(
                  selected: ws.activeTab == WorkspaceTab.chat &&
                      ws.activeGroupId == null &&
                      ws.dmAgentId == null,
                  leading: const Icon(Icons.forum_outlined, size: 18),
                  title: s.chatroom,
                  onTap: () {
                    notifier.openChatroom();
                    widget.onNavigate?.call();
                  },
                ),
                // Projects (optional filter chips under chatroom)
                if (ws.projects.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 6, 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in ws.projects)
                          ChoiceChip(
                            label: Text(p.name, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            selected: ws.activeTab == WorkspaceTab.chat &&
                                ws.activeGroupId == null &&
                                ws.dmAgentId == null &&
                                ws.activeProjectKey == p.key,
                            onSelected: (_) {
                              notifier.selectProject(
                                ws.activeProjectKey == p.key ? '' : p.key,
                              );
                              widget.onNavigate?.call();
                            },
                          ),
                      ],
                    ),
                  ),

                // Approvals & Runs
                _NavTile(
                  selected: ws.activeTab == WorkspaceTab.approvals,
                  leading: const Icon(Icons.verified_user_outlined, size: 18),
                  title: s.approvals,
                  badge: ws.pendingApprovalCount > 0
                      ? '${ws.pendingApprovalCount}'
                      : null,
                  onTap: () {
                    notifier.setTab(WorkspaceTab.approvals);
                    widget.onNavigate?.call();
                  },
                ),
                _NavTile(
                  selected: ws.activeTab == WorkspaceTab.runs,
                  leading: const Icon(Icons.terminal_rounded, size: 18),
                  title: s.runs,
                  onTap: () {
                    notifier.setTab(WorkspaceTab.runs);
                    widget.onNavigate?.call();
                  },
                ),

                // Chat Groups section
                if (ws.chatGroups.isNotEmpty) ...[
                  _SectionHeader(label: s.groups),
                  for (final group in ws.chatGroups)
                    _buildGroupItem(context, s, ws, notifier, group),
                ],

                // Direct Messages section
                if (ws.agents.isNotEmpty) ...[
                  _SectionHeader(label: s.directMessages),
                  for (final agent in ws.agents)
                    _buildDmItem(context, s, ws, notifier, agent),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          // Footer: Lang, Theme, Switch Server
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: settings.lang == AppLang.zh ? 'English' : '中文',
                  icon: const Icon(Icons.translate_rounded, size: 18),
                  onPressed: () =>
                      ref.read(appSettingsProvider.notifier).toggleLang(),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: settings.themeMode.name,
                  icon: Icon(
                    switch (settings.themeMode) {
                      ThemeMode.light => Icons.light_mode_rounded,
                      ThemeMode.dark => Icons.dark_mode_rounded,
                      ThemeMode.system => Icons.brightness_auto_rounded,
                    },
                    size: 18,
                  ),
                  onPressed: () =>
                      ref.read(appSettingsProvider.notifier).cycleThemeMode(),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      ref.read(serverStoreProvider.notifier).disconnect(),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: Text(s.disconnect, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupItem(
    BuildContext context,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    ChatGroup group,
  ) {
    final sessions = ws.groupSessionsFor(group.id);
    final hasMultiple = sessions.length > 1;
    final isGroupActive =
        ws.activeTab == WorkspaceTab.chat && ws.activeGroupId == group.id;
    final expanded = _expandedGroups.contains(group.id) ||
        (hasMultiple && isGroupActive);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NavTile(
          selected: isGroupActive && !hasMultiple,
          leading: hasMultiple
              ? GestureDetector(
                  onTap: () => setState(() {
                    if (expanded) {
                      _expandedGroups.remove(group.id);
                    } else {
                      _expandedGroups.add(group.id);
                    }
                  }),
                  child: Icon(
                    expanded
                        ? Icons.expand_more_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                  ),
                )
              : const Icon(Icons.groups_outlined, size: 18),
          title: group.name,
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: s.newGroupSession,
            icon: const Icon(Icons.add_rounded, size: 16),
            onPressed: () async {
              setState(() => _expandedGroups.add(group.id));
              await notifier.createGroupSession(group.id);
              widget.onNavigate?.call();
            },
          ),
          onTap: () {
            if (hasMultiple) {
              setState(() => _expandedGroups.add(group.id));
            }
            notifier.openGroup(group.id);
            widget.onNavigate?.call();
          },
        ),
        if (hasMultiple && expanded)
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Column(
              children: [
                for (var i = 0; i < sessions.length; i++)
                  _SessionSubTile(
                    title: sessions[i].title.isNotEmpty
                        ? sessions[i].title
                        : s.defaultSessionName(i + 1),
                    selected: isGroupActive &&
                        ws.activeGroupSession?.id == sessions[i].id,
                    removeTooltip: s.removeSession,
                    onTap: () {
                      notifier.openGroup(group.id, sessionId: sessions[i].id);
                      widget.onNavigate?.call();
                    },
                    onRemove: () => _confirmDeleteSession(
                      title: sessions[i].title.isNotEmpty
                          ? sessions[i].title
                          : s.defaultSessionName(i + 1),
                      onDelete: () => notifier.deleteGroupSession(sessions[i].id),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDmItem(
    BuildContext context,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    Agent agent,
  ) {
    final sessions = ws.dmSessionsFor(agent.id);
    final hasMultiple = sessions.length > 1;
    final isDmActive =
        ws.activeTab == WorkspaceTab.chat && ws.dmAgentId == agent.id;
    final expanded =
        _expandedDms.contains(agent.id) || (hasMultiple && isDmActive);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NavTile(
          selected: isDmActive && !hasMultiple,
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasMultiple)
                GestureDetector(
                  onTap: () => setState(() {
                    if (expanded) {
                      _expandedDms.remove(agent.id);
                    } else {
                      _expandedDms.add(agent.id);
                    }
                  }),
                  child: Icon(
                    expanded
                        ? Icons.expand_more_rounded
                        : Icons.chevron_right_rounded,
                    size: 16,
                  ),
                ),
              AgentAvatar(name: agent.name, online: agent.online, size: 24),
            ],
          ),
          title: agent.name,
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: s.newDmSession,
            icon: const Icon(Icons.add_rounded, size: 16),
            onPressed: () async {
              setState(() => _expandedDms.add(agent.id));
              await notifier.createDmSession(agent.id);
              widget.onNavigate?.call();
            },
          ),
          onTap: () {
            if (hasMultiple) {
              setState(() => _expandedDms.add(agent.id));
            }
            notifier.openDm(agent.id);
            widget.onNavigate?.call();
          },
        ),
        if (hasMultiple && expanded)
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Column(
              children: [
                for (var i = 0; i < sessions.length; i++)
                  _SessionSubTile(
                    title: sessions[i].title.isNotEmpty
                        ? sessions[i].title
                        : s.defaultSessionName(i + 1),
                    selected:
                        isDmActive && ws.activeDmSession?.id == sessions[i].id,
                    removeTooltip: s.removeSession,
                    onTap: () {
                      notifier.openDm(agent.id, sessionId: sessions[i].id);
                      widget.onNavigate?.call();
                    },
                    onRemove: () => _confirmDeleteSession(
                      title: sessions[i].title.isNotEmpty
                          ? sessions[i].title
                          : s.defaultSessionName(i + 1),
                      onDelete: () => notifier.deleteDmSession(sessions[i].id),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 4),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.selected,
    required this.leading,
    required this.title,
    this.badge,
    this.trailing,
    required this.onTap,
  });

  final bool selected;
  final Widget leading;
  final String title;
  final String? badge;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              IconTheme(
                data: IconThemeData(
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                child: leading,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? cs.primary : cs.onSurface,
                  ),
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: cs.error,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionSubTile extends StatelessWidget {
  const _SessionSubTile({
    required this.title,
    required this.selected,
    required this.removeTooltip,
    required this.onTap,
    required this.onRemove,
  });

  final String title;
  final bool selected;
  final String removeTooltip;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary.withValues(alpha: 0.1) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 13,
                color: selected ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                tooltip: removeTooltip,
                icon: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

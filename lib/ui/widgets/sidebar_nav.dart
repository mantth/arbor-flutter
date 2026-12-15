import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';
import 'manage_dialogs.dart';

class SidebarNav extends ConsumerStatefulWidget {
  const SidebarNav({
    super.key,
    this.onNavigate,
    this.onCollapse,
  });

  final VoidCallback? onNavigate;
  final VoidCallback? onCollapse;

  @override
  ConsumerState<SidebarNav> createState() => _SidebarNavState();
}

class _SidebarNavState extends ConsumerState<SidebarNav> {
  final Set<String> _collapsedTeams = {};
  final Set<String> _collapsedProjects = {};
  final Set<String> _expandedGroups = {};
  final Set<String> _expandedDms = {};

  Future<void> _confirmDeleteSession({
    required String title,
    required Future<void> Function() onDelete,
  }) async {
    final s = ref.read(stringsProvider);
    final c = ATeamColors.of(context);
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
            style: FilledButton.styleFrom(backgroundColor: c.rose),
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
    final profile =
        ref.watch(serverStoreProvider.select((st) => st.activeProfile));
    final c = ATeamColors.of(context);

    return Container(
      color: c.surface,
      child: Column(
        children: [
          // Brand Header (mirrors Web: icon + ATeam Hub + Live dot + collapse)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.hub_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    s.appTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Tooltip(
                  message: ws.wsConnected ? s.connected : s.reconnecting,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ws.wsConnected ? c.emerald : c.textMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ws.wsConnected ? s.live : s.offline,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _IconBtn(
                  icon: Icons.refresh_rounded,
                  tooltip: s.refresh,
                  onTap: () => notifier.refreshAll(),
                ),
                if (widget.onCollapse != null)
                  _IconBtn(
                    icon: Icons.keyboard_double_arrow_left_rounded,
                    tooltip: s.close,
                    onTap: widget.onCollapse!,
                  ),
              ],
            ),
          ),

          // Scrollable Teams & Channels Tree
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 2, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s.teams.toUpperCase()} (${ws.teams.length})',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => showTeamDialog(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_rounded, size: 13, color: c.accent),
                              const SizedBox(width: 2),
                              Text(
                                s.createBtn,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: c.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (ws.teams.isEmpty && !ws.loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: Text(
                      s.noTeams,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ),
                for (final team in ws.teams)
                  _buildTeamBranch(context, c, s, ws, notifier, team),
              ],
            ),
          ),

          // Footer: Server profile + Lang + Theme + Switch Server
          Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                _IconBtn(
                  icon: Icons.settings_outlined,
                  tooltip: s.t('navSettings'),
                  onTap: () {
                    notifier.setTab(WorkspaceTab.settings);
                    widget.onNavigate?.call();
                  },
                ),
                const SizedBox(width: 2),
                Icon(Icons.dns_outlined, size: 14, color: c.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    profile?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                _IconBtn(
                  icon: Icons.translate_rounded,
                  tooltip: settings.lang == AppLang.zh ? 'English' : '中文',
                  onTap: () =>
                      ref.read(appSettingsProvider.notifier).toggleLang(),
                ),
                _IconBtn(
                  icon: switch (settings.themeMode) {
                    ThemeMode.light => Icons.light_mode_outlined,
                    ThemeMode.dark => Icons.dark_mode_outlined,
                    ThemeMode.system => Icons.brightness_auto_outlined,
                  },
                  tooltip: settings.themeMode.name,
                  onTap: () =>
                      ref.read(appSettingsProvider.notifier).cycleThemeMode(),
                ),
                _IconBtn(
                  icon: Icons.swap_horiz_rounded,
                  tooltip: s.disconnect,
                  onTap: () =>
                      ref.read(serverStoreProvider.notifier).disconnect(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamBranch(
    BuildContext context,
    ATeamColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    Team team,
  ) {
    final isSelected = team.id == ws.selectedTeamId;
    final isExpanded = isSelected && !_collapsedTeams.contains(team.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Team header row
          Material(
            color: isSelected ? c.subtleHover : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                if (isSelected) {
                  setState(() {
                    if (_collapsedTeams.contains(team.id)) {
                      _collapsedTeams.remove(team.id);
                    } else {
                      _collapsedTeams.add(team.id);
                    }
                  });
                } else {
                  setState(() => _collapsedTeams.remove(team.id));
                  notifier.selectTeam(team.id);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    Icon(
                      Icons.groups_2_outlined,
                      size: 15,
                      color: isSelected ? c.accent : c.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        team.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected ? c.textPrimary : c.textSecondary,
                        ),
                      ),
                    ),
                    if (team.pendingApprovals > 0) ...[
                      _PillBadge(
                        text: '${team.pendingApprovals}',
                        color: c.amber,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '${team.agentCount}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontFamily: ATeamFonts.mono,
                        fontFamilyFallback: ATeamFonts.monoFallback,
                        color: c.textMuted,
                      ),
                    ),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 15,
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        size: 14,
                        color: c.textMuted,
                      ),
                      onSelected: (action) async {
                        if (action == 'edit') {
                          await showTeamDialog(context, editing: team);
                        } else if (action == 'delete') {
                          if (await showDeleteConfirmDialog(
                            context,
                            ref,
                            name: team.name,
                          )) {
                            await notifier.deleteTeam(team.id);
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(s.editTeam, style: const TextStyle(fontSize: 12.5)),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            s.delete,
                            style: TextStyle(fontSize: 12.5, color: c.rose),
                          ),
                        ),
                      ],
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.keyboard_arrow_right_rounded,
                      size: 15,
                      color: c.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Expanded team contents with Web-style left guide line
          if (isExpanded)
            Container(
              margin: const EdgeInsets.only(left: 12, top: 4),
              padding: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: c.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ws.projects.isNotEmpty) ...[
                    _TreeLabel(
                      label: s.projects,
                      active: ws.activeTab == WorkspaceTab.projects,
                      onLabelTap: () {
                        notifier.setTab(WorkspaceTab.projects);
                        widget.onNavigate?.call();
                      },
                      onAddTap: () => showProjectDialog(context),
                      addTooltip: s.newProject,
                    ),
                    for (final project in ws.projects)
                      _buildProjectBranch(context, c, s, ws, notifier, project),
                  ] else ...[
                    _buildChannelItems(
                      context,
                      c,
                      s,
                      ws,
                      notifier,
                      projectKey: '',
                      projectActive: true,
                      rowAgents: ws.agents,
                      rowGroups: ws.chatGroups,
                    ),
                  ],
                  const SizedBox(height: 6),
                  _TeamTabRow(
                    icon: Icons.smart_toy_outlined,
                    label: s.members,
                    selected: ws.activeTab == WorkspaceTab.agents,
                    onTap: () {
                      notifier.setTab(WorkspaceTab.agents);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.verified_user_outlined,
                    label: s.approvals,
                    selected: ws.activeTab == WorkspaceTab.approvals,
                    badge: ws.pendingApprovalCount > 0
                        ? _PillBadge(
                            text: '${ws.pendingApprovalCount}',
                            color: c.amber,
                          )
                        : null,
                    onTap: () {
                      notifier.setTab(WorkspaceTab.approvals);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.folder_copy_outlined,
                    label: s.files,
                    selected: ws.activeTab == WorkspaceTab.files,
                    onTap: () {
                      notifier.setTab(WorkspaceTab.files);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.terminal_rounded,
                    label: s.runs,
                    selected: ws.activeTab == WorkspaceTab.runs,
                    badge: ws.runningCount > 0
                        ? _PillBadge(
                            text: '${ws.runningCount}',
                            color: c.accent,
                          )
                        : null,
                    onTap: () {
                      notifier.setTab(WorkspaceTab.runs);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.settings_outlined,
                    label: s.t('navSettings'),
                    selected: ws.activeTab == WorkspaceTab.settings,
                    onTap: () {
                      notifier.setTab(WorkspaceTab.settings);
                      widget.onNavigate?.call();
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProjectBranch(
    BuildContext context,
    ATeamColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    Project project,
  ) {
    final activeProjectKey = ws.activeProjectKey.isNotEmpty
        ? ws.activeProjectKey
        : (ws.projects.isNotEmpty ? ws.projects.first.key : '');
    final projectActive = project.key == activeProjectKey;
    final expanded =
        projectActive && !_collapsedProjects.contains(project.key);

    final rowAgents = ws.agents
        .where((a) => a.project == project.key || a.project.isEmpty)
        .toList();
    final rowAgentIds = rowAgents.map((a) => a.id).toSet();
    final rowGroups = ws.chatGroups
        .where((g) => g.memberAgentIds.any(rowAgentIds.contains))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: projectActive ? c.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              if (projectActive) {
                setState(() {
                  if (_collapsedProjects.contains(project.key)) {
                    _collapsedProjects.remove(project.key);
                  } else {
                    _collapsedProjects.add(project.key);
                  }
                });
              } else {
                setState(() => _collapsedProjects.remove(project.key));
                notifier.selectProject(project.key);
                widget.onNavigate?.call();
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6.5),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 14,
                    color: projectActive ? c.accentSoftText : c.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      project.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color:
                            projectActive ? c.accentSoftText : c.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    '${project.agentCount}',
                    style: TextStyle(
                      fontSize: 10,
                      fontFamily: ATeamFonts.mono,
                      fontFamilyFallback: ATeamFonts.monoFallback,
                      color: c.textMuted,
                    ),
                  ),
                  if (projectActive) ...[
                    const SizedBox(width: 2),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.keyboard_arrow_right_rounded,
                      size: 14,
                      color: c.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(left: 8, top: 3, bottom: 4),
            padding: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.border)),
            ),
            child: _buildChannelItems(
              context,
              c,
              s,
              ws,
              notifier,
              projectKey: project.key,
              projectActive: projectActive,
              rowAgents: rowAgents,
              rowGroups: rowGroups,
            ),
          ),
      ],
    );
  }

  Widget _buildChannelItems(
    BuildContext context,
    ATeamColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier, {
    required String projectKey,
    required bool projectActive,
    required List<Agent> rowAgents,
    required List<ChatGroup> rowGroups,
  }) {
    final isChatroomActive = ws.activeTab == WorkspaceTab.chat &&
        projectActive &&
        ws.activeGroupId == null &&
        ws.dmAgentId == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // # Chatroom
        _SolidActiveRow(
          selected: isChatroomActive,
          leading: const Icon(Icons.tag_rounded, size: 13.5),
          title: s.chatroom,
          onTap: () {
            if (projectKey.isNotEmpty) {
              notifier.selectProject(projectKey);
            } else {
              notifier.openChatroom();
            }
            widget.onNavigate?.call();
          },
        ),

        // Groups
        _TreeLabel(
          label: s.groups,
          onAddTap: () => showChatGroupDialog(context),
          addTooltip: s.newGroup,
        ),
        for (final group in rowGroups)
          _buildGroupItem(
            context,
            c,
            s,
            ws,
            notifier,
            group,
            projectKey: projectKey,
            projectActive: projectActive,
          ),

        // Direct Messages
        if (rowAgents.isNotEmpty) ...[
          _TreeLabel(label: s.directMessages),
          for (final agent in rowAgents)
            _buildDmItem(
              context,
              c,
              s,
              ws,
              notifier,
              agent,
              projectKey: projectKey,
              projectActive: projectActive,
            ),
        ],
      ],
    );
  }

  Widget _buildGroupItem(
    BuildContext context,
    ATeamColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    ChatGroup group, {
    required String projectKey,
    required bool projectActive,
  }) {
    final sessions = ws.groupSessionsFor(group.id);
    final hasMultiple = sessions.length > 1;
    final isGroupActive = ws.activeTab == WorkspaceTab.chat &&
        projectActive &&
        ws.activeGroupId == group.id;
    final expanded = hasMultiple &&
        (_expandedGroups.contains(group.id) || isGroupActive);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SolidActiveRow(
          selected: isGroupActive,
          softActive: hasMultiple,
          leading: const Icon(Icons.groups_outlined, size: 13.5),
          title: group.name,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniIconBtn(
                icon: Icons.add_rounded,
                tooltip: s.newGroupSession,
                inverted: isGroupActive && !hasMultiple,
                onTap: () async {
                  setState(() => _expandedGroups.add(group.id));
                  await notifier.createGroupSession(group.id);
                  widget.onNavigate?.call();
                },
              ),
              if (hasMultiple)
                _MiniIconBtn(
                  icon: expanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  tooltip: group.name,
                  inverted: false,
                  onTap: () => setState(() {
                    if (expanded) {
                      _expandedGroups.remove(group.id);
                    } else {
                      _expandedGroups.add(group.id);
                    }
                  }),
                ),
            ],
          ),
          onTap: () {
            if (hasMultiple && isGroupActive) {
              setState(() {
                if (expanded) {
                  _expandedGroups.remove(group.id);
                } else {
                  _expandedGroups.add(group.id);
                }
              });
              return;
            }
            if (hasMultiple) {
              setState(() => _expandedGroups.add(group.id));
            }
            notifier.openGroup(group.id, projectKey: projectKey);
            widget.onNavigate?.call();
          },
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
            padding: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.border)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < sessions.length; i++)
                  _SessionRow(
                    title: sessions[i].title.isNotEmpty
                        ? sessions[i].title
                        : s.defaultSessionName(i + 1),
                    selected: isGroupActive &&
                        ws.activeGroupSession?.id == sessions[i].id,
                    removeTooltip: s.removeSession,
                    onTap: () {
                      notifier.openGroup(
                        group.id,
                        sessionId: sessions[i].id,
                        projectKey: projectKey,
                      );
                      widget.onNavigate?.call();
                    },
                    onRemove: () => _confirmDeleteSession(
                      title: sessions[i].title.isNotEmpty
                          ? sessions[i].title
                          : s.defaultSessionName(i + 1),
                      onDelete: () =>
                          notifier.deleteGroupSession(sessions[i].id),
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
    ATeamColors c,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    Agent agent, {
    required String projectKey,
    required bool projectActive,
  }) {
    final sessions = ws.dmSessionsFor(agent.id);
    final hasMultiple = sessions.length > 1;
    final isDmActive = ws.activeTab == WorkspaceTab.chat &&
        projectActive &&
        ws.dmAgentId == agent.id;
    final expanded =
        hasMultiple && (_expandedDms.contains(agent.id) || isDmActive);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SolidActiveRow(
          selected: isDmActive,
          softActive: hasMultiple,
          leading: AgentAvatar(
            name: agent.name,
            id: agent.id,
            role: agent.role,
            online: agent.online,
            size: 20,
          ),
          title: agent.name,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniIconBtn(
                icon: Icons.add_rounded,
                tooltip: s.newDmSession,
                inverted: isDmActive && !hasMultiple,
                onTap: () async {
                  setState(() => _expandedDms.add(agent.id));
                  await notifier.createDmSession(agent.id);
                  widget.onNavigate?.call();
                },
              ),
              if (hasMultiple)
                _MiniIconBtn(
                  icon: expanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  tooltip: agent.name,
                  inverted: false,
                  onTap: () => setState(() {
                    if (expanded) {
                      _expandedDms.remove(agent.id);
                    } else {
                      _expandedDms.add(agent.id);
                    }
                  }),
                ),
            ],
          ),
          onTap: () {
            if (hasMultiple && isDmActive) {
              setState(() {
                if (expanded) {
                  _expandedDms.remove(agent.id);
                } else {
                  _expandedDms.add(agent.id);
                }
              });
              return;
            }
            if (hasMultiple) {
              setState(() => _expandedDms.add(agent.id));
            }
            notifier.openDm(agent.id, projectKey: projectKey);
            widget.onNavigate?.call();
          },
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
            padding: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.border)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < sessions.length; i++)
                  _SessionRow(
                    title: sessions[i].title.isNotEmpty
                        ? sessions[i].title
                        : s.defaultSessionName(i + 1),
                    selected:
                        isDmActive && ws.activeDmSession?.id == sessions[i].id,
                    removeTooltip: s.removeSession,
                    onTap: () {
                      notifier.openDm(
                        agent.id,
                        sessionId: sessions[i].id,
                        projectKey: projectKey,
                      );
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

class _TreeLabel extends StatelessWidget {
  const _TreeLabel({
    required this.label,
    this.active = false,
    this.onLabelTap,
    this.onAddTap,
    this.addTooltip,
  });

  final String label;
  final bool active;
  final VoidCallback? onLabelTap;
  final VoidCallback? onAddTap;
  final String? addTooltip;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 3),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onLabelTap,
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: active ? c.accent : c.textMuted,
                ),
              ),
            ),
          ),
          if (onAddTap != null)
            _MiniIconBtn(
              icon: Icons.add_rounded,
              tooltip: addTooltip ?? label,
              inverted: false,
              onTap: onAddTap!,
            ),
        ],
      ),
    );
  }
}

class _SolidActiveRow extends StatelessWidget {
  const _SolidActiveRow({
    required this.selected,
    this.softActive = false,
    required this.leading,
    required this.title,
    this.trailing,
    required this.onTap,
  });

  final bool selected;
  final bool softActive;
  final Widget leading;
  final String title;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    final bg = !selected
        ? Colors.transparent
        : (softActive ? c.accentSoft : c.accent);
    final fg = !selected
        ? c.textSecondary
        : (softActive ? c.accentSoftText : Colors.white);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconTheme(
                  data: IconThemeData(color: fg, size: 14),
                  child: leading,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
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
    final c = ATeamColors.of(context);
    final fg = selected ? Colors.white : c.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: selected ? c.accent : Colors.transparent,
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
                  size: 12,
                  color: fg.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
                _MiniIconBtn(
                  icon: Icons.delete_outline_rounded,
                  tooltip: removeTooltip,
                  inverted: selected,
                  onTap: onRemove,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamTabRow extends StatelessWidget {
  const _TeamTabRow({
    required this.icon,
    required this.label,
    required this.selected,
    this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Widget? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    final fg = selected ? Colors.white : c.textSecondary;
    return Material(
      color: selected ? c.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6.5),
          child: Row(
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
              ?badge,
            ],
          ),
        ),
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: SizedBox(
          width: 26,
          height: 26,
          child: Icon(icon, size: 16, color: c.textMuted),
        ),
      ),
    );
  }
}

class _MiniIconBtn extends StatelessWidget {
  const _MiniIconBtn({
    required this.icon,
    required this.tooltip,
    required this.inverted,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool inverted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: SizedBox(
          width: 20,
          height: 20,
          child: Icon(
            icon,
            size: 13.5,
            color: inverted ? Colors.white.withValues(alpha: 0.85) : c.textMuted,
          ),
        ),
      ),
    );
  }
}

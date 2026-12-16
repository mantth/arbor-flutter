import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';
import 'app_components.dart';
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
    final c = ArborColors.of(context);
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
    final c = ArborColors.of(context);

    return Container(
      color: c.surface,
      child: Column(
        children: [
          // Brand Header (mirrors Web: logo + Arbor Hub + Live dot + collapse)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
            child: Row(
              children: [
                Image.asset('assets/icon.png', width: 36, height: 36),
                const SizedBox(width: 10),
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
                  message: ws.wsConnected
                      ? s.t('wsConnectedTip')
                      : s.t('wsReconnectingTip'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ws.wsConnected ? c.emerald : c.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ws.wsConnected ? s.live : s.offline,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onCollapse != null) ...[
                  const SizedBox(width: 6),
                  _SidebarIconButton(
                    icon: Icons.keyboard_double_arrow_left_rounded,
                    tooltip: s.t('sidebarCollapse'),
                    onTap: widget.onCollapse!,
                    size: 28,
                    iconSize: 16,
                    radius: 8,
                  ),
                ],
              ],
            ),
          ),

          // Scrollable Teams & Channels Tree
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s.teams.toUpperCase()} (${ws.teams.length})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.55,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      _HoverTextButton(
                        icon: Icons.add_rounded,
                        label: s.createBtn,
                        onTap: () => showTeamDialog(context),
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

          // Footer: Runtime profile + quick preferences + settings
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FooterProfileButton(
                  label: profile?.name ?? '',
                  switchLabel: s.isZh ? '切换' : 'Switch',
                  tooltip: profile?.normalizedBaseUrl ?? '',
                  onTap: () {
                    notifier.setTab(WorkspaceTab.settings);
                    widget.onNavigate?.call();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _FooterTextButton(
                        icon: Icons.translate_rounded,
                        label: settings.lang == AppLang.zh ? '中 / EN' : 'EN / 中',
                        tooltip: s.t('switchLangTip'),
                        onTap: () =>
                            ref.read(appSettingsProvider.notifier).toggleLang(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _SidebarIconButton(
                      icon: switch (settings.themeMode) {
                        ThemeMode.light => Icons.light_mode_outlined,
                        ThemeMode.dark => Icons.dark_mode_outlined,
                        ThemeMode.system => Icons.brightness_auto_outlined,
                      },
                      tooltip: settings.themeMode == ThemeMode.dark
                          ? s.t('switchToLight')
                          : s.t('switchToDark'),
                      onTap: () =>
                          ref.read(appSettingsProvider.notifier).cycleThemeMode(),
                      size: 32,
                      iconSize: 16,
                      radius: 8,
                      background: c.controlBg,
                      hoverBackground: c.subtleHover,
                    ),
                    const SizedBox(width: 4),
                    _SidebarIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: s.refresh,
                      onTap: () => notifier.refreshAll(),
                      size: 32,
                      iconSize: 16,
                      radius: 8,
                      background: c.controlBg,
                      hoverBackground: c.subtleHover,
                    ),
                    const SizedBox(width: 4),
                    _SidebarIconButton(
                      icon: Icons.swap_horiz_rounded,
                      tooltip: s.disconnect,
                      onTap: () =>
                          ref.read(serverStoreProvider.notifier).disconnect(),
                      size: 32,
                      iconSize: 16,
                      radius: 8,
                      background: c.controlBg,
                      hoverBackground: c.subtleHover,
                    ),
                    const SizedBox(width: 4),
                    _SidebarIconButton(
                      icon: Icons.settings_outlined,
                      tooltip: s.t('navSettings'),
                      onTap: () {
                        notifier.setTab(WorkspaceTab.settings);
                        widget.onNavigate?.call();
                      },
                      size: 32,
                      iconSize: 16,
                      radius: 8,
                      active: ws.activeTab == WorkspaceTab.settings,
                      background: c.controlBg,
                      hoverBackground: c.subtleHover,
                    ),
                  ],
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
    ArborColors c,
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
            color: isSelected ? _teamSelectedBackground(context, c) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              hoverColor: isSelected ? Colors.transparent : _sidebarRowHover(context, c),
              onTap: () {
                if (isSelected) {
                  setState(() => _collapsedTeams.remove(team.id));
                } else {
                  setState(() => _collapsedTeams.remove(team.id));
                  notifier.selectTeam(team.id);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.groups_2_outlined,
                      size: 14,
                      color: isSelected ? c.accent : c.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        team.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
                        fontSize: 10,
                        fontFamily: ArborFonts.mono,
                        fontFamilyFallback: ArborFonts.monoFallback,
                        color: c.textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _SidebarMenuButton<String>(
                      icon: Icons.more_horiz_rounded,
                      tooltip: s.t('moreActions'),
                      size: 20,
                      iconSize: 14,
                      radius: 6,
                      menuWidth: 144,
                      items: [
                        _sidebarMenuItem(
                          value: 'edit',
                          icon: Icons.edit_outlined,
                          label: s.editTeam,
                          color: c.textSecondary,
                        ),
                        _sidebarMenuItem(
                          value: 'delete',
                          icon: Icons.delete_outline_rounded,
                          label: s.delete,
                          color: c.rose,
                        ),
                      ],
                      onSelected: (action) async {
                        if (action == 'edit') {
                          await showTeamDialog(context, editing: team);
                        } else if (action == 'delete') {
                          final ok = await showAppConfirm(
                            context,
                            title: s.delete,
                            message: s.t('teamDeleteConfirm', {'name': team.name}),
                            confirmLabel: s.delete,
                            cancelLabel: s.cancel,
                            danger: true,
                          );
                          if (ok) await notifier.deleteTeam(team.id);
                        }
                      },
                    ),
                    _SidebarIconButton(
                      icon: Icons.keyboard_arrow_down_rounded,
                      tooltip: isExpanded
                          ? s.t('teamMenuCollapse')
                          : s.t('teamMenuExpand'),
                      quarterTurns: isExpanded ? 0 : -1,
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
                      label: s.t('navProjects'),
                      active: ws.activeTab == WorkspaceTab.projects,
                      onLabelTap: () {
                        notifier.setTab(WorkspaceTab.projects);
                        widget.onNavigate?.call();
                      },
                      onAddTap: () => showProjectDialog(context),
                      addTooltip: s.t('newProjectBtn'),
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                      child: Text(
                        s.t('noProjectsYet'),
                        style: TextStyle(fontSize: 10, color: c.textMuted),
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.verified_user_outlined,
                    label: s.t('navApprovals'),
                    selected: ws.activeTab == WorkspaceTab.approvals,
                    trailing: ws.pendingApprovalCount > 0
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
                    icon: Icons.smart_toy_outlined,
                    label: s.t('navAgents'),
                    selected: ws.activeTab == WorkspaceTab.agents,
                    trailing: Text(
                      '${ws.agents.where((a) => a.online).length}/${ws.agents.length}',
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: ArborFonts.mono,
                        fontFamilyFallback: ArborFonts.monoFallback,
                        color: c.textMuted,
                      ),
                    ),
                    onTap: () {
                      notifier.setTab(WorkspaceTab.agents);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.terminal_rounded,
                    label: s.t('navRuns'),
                    selected: ws.activeTab == WorkspaceTab.runs,
                    trailing: ws.runningCount > 0
                        ? _PillBadge(
                            text: '${ws.runningCount}',
                            color: c.accent,
                          )
                        : Text(
                            '${ws.runs.length}',
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: ArborFonts.mono,
                              fontFamilyFallback: ArborFonts.monoFallback,
                              color: c.textMuted,
                            ),
                          ),
                    onTap: () {
                      notifier.setTab(WorkspaceTab.runs);
                      widget.onNavigate?.call();
                    },
                  ),
                  const SizedBox(height: 2),
                  _TeamTabRow(
                    icon: Icons.folder_copy_outlined,
                    label: s.t('navFiles'),
                    selected: ws.activeTab == WorkspaceTab.files,
                    trailing: Text(
                      '${ws.files.length}',
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: ArborFonts.mono,
                        fontFamilyFallback: ArborFonts.monoFallback,
                        color: c.textMuted,
                      ),
                    ),
                    onTap: () {
                      notifier.setTab(WorkspaceTab.files);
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
    ArborColors c,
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

    final deletable = ws.projects.length > 1 &&
        project.agentCount == 0 &&
        project.messageCount == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: projectActive ? c.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            hoverColor: projectActive ? Colors.transparent : _sidebarRowHover(context, c),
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
              padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 14,
                    color: projectActive ? c.accentSoftText : c.textSecondary,
                  ),
                  const SizedBox(width: 8),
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
                      fontFamily: ArborFonts.mono,
                      fontFamilyFallback: ArborFonts.monoFallback,
                      color: projectActive
                          ? c.accentSoftText.withValues(alpha: 0.7)
                          : c.textMuted,
                    ),
                  ),
                  const SizedBox(width: 2),
                  _SidebarMenuButton<String>(
                    icon: Icons.more_horiz_rounded,
                    tooltip: s.t('moreActions'),
                    size: 24,
                    iconSize: 14,
                    radius: 6,
                    menuWidth: 160,
                    items: [
                      _sidebarMenuItem(
                        value: 'edit',
                        icon: Icons.edit_outlined,
                        label: s.editProject,
                        color: c.textSecondary,
                      ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        enabled: deletable,
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Tooltip(
                          message: deletable ? '' : s.t('projectDeleteBlocked'),
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 12,
                                color: deletable
                                    ? c.rose
                                    : c.textMuted.withValues(alpha: 0.5),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.t('projectDelete'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: deletable
                                        ? c.rose
                                        : c.textMuted.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    onSelected: (action) async {
                      if (action == 'edit') {
                        await showProjectDialog(context, editing: project);
                      } else if (action == 'delete' && deletable) {
                        final ok = await showAppConfirm(
                          context,
                          title: s.t('projectDelete'),
                          message: s.t('projectDeleteConfirm', {'name': project.name}),
                          confirmLabel: s.delete,
                          cancelLabel: s.cancel,
                          danger: true,
                        );
                        if (ok) await notifier.deleteProject(project.id);
                      }
                    },
                  ),
                  if (projectActive)
                    _SidebarIconButton(
                      icon: Icons.keyboard_arrow_down_rounded,
                      tooltip: expanded
                          ? s.t('projectCollapse')
                          : s.t('projectExpand'),
                      quarterTurns: expanded ? 0 : -1,
                      size: 24,
                      iconSize: 12,
                      onTap: () => setState(() {
                        if (_collapsedProjects.contains(project.key)) {
                          _collapsedProjects.remove(project.key);
                        } else {
                          _collapsedProjects.add(project.key);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(left: 8, top: 4, bottom: 2),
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
    ArborColors c,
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
          leading: const Icon(Icons.tag_rounded, size: 12),
          title: s.t('navChatroom'),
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
          label: s.t('navGroups'),
          onAddTap: () => showChatGroupDialog(context),
          addTooltip: s.t('navNewGroup'),
        ),
        if (rowGroups.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
            child: Text(
              s.t('navNoGroupsHint'),
              style: TextStyle(fontSize: 10, color: c.textMuted),
            ),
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
          _TreeLabel(label: s.t('navDirectMessages')),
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
    ArborColors c,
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

    final solidActive = isGroupActive && !hasMultiple;
    final alwaysShowActions = MediaQuery.sizeOf(context).width < 768;

    return _HoverBuilder(
      builder: (context, hovered) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SolidActiveRow(
            selected: isGroupActive,
            softActive: hasMultiple,
            leading: const Icon(Icons.groups_outlined),
            title: group.name,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedOpacity(
                  opacity: hovered || alwaysShowActions ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: _SidebarIconButton(
                    icon: Icons.add_rounded,
                    tooltip: s.newGroupSession,
                    size: 20,
                    iconSize: 12,
                    radius: 4,
                    color: solidActive
                        ? Colors.white.withValues(alpha: 0.8)
                        : c.textMuted,
                    hoverIconColor: solidActive ? Colors.white : c.accent,
                    hoverBackground: solidActive
                        ? Colors.white.withValues(alpha: 0.15)
                        : _sidebarActionHover(context, c),
                    onTap: () async {
                      setState(() => _expandedGroups.add(group.id));
                      await notifier.createGroupSession(group.id);
                      widget.onNavigate?.call();
                    },
                  ),
                ),
                if (hasMultiple)
                  _SidebarIconButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    tooltip: expanded
                        ? s.t('groupSessionCollapse')
                        : s.t('groupSessionExpand'),
                    quarterTurns: expanded ? 0 : -1,
                    size: 20,
                    iconSize: 12,
                    radius: 4,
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
                      removeTooltip: s.t('dmSessionRemove'),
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
      ),
    );
  }

  Widget _buildDmItem(
    BuildContext context,
    ArborColors c,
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

    final solidActive = isDmActive && !hasMultiple;
    final alwaysShowActions = MediaQuery.sizeOf(context).width < 768;

    return _HoverBuilder(
      builder: (context, hovered) => Column(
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
              size: 24,
            ),
            title: agent.name,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedOpacity(
                  opacity: hovered || alwaysShowActions ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: _SidebarIconButton(
                    icon: Icons.add_rounded,
                    tooltip: s.newDmSession,
                    size: 20,
                    iconSize: 12,
                    radius: 4,
                    color: solidActive
                        ? Colors.white.withValues(alpha: 0.8)
                        : c.textMuted,
                    hoverIconColor: solidActive ? Colors.white : c.accent,
                    hoverBackground: solidActive
                        ? Colors.white.withValues(alpha: 0.15)
                        : _sidebarActionHover(context, c),
                    onTap: () async {
                      setState(() => _expandedDms.add(agent.id));
                      await notifier.createDmSession(agent.id);
                      widget.onNavigate?.call();
                    },
                  ),
                ),
                if (hasMultiple)
                  _SidebarIconButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    tooltip: expanded
                        ? s.t('dmSessionCollapse')
                        : s.t('dmSessionExpand'),
                    quarterTurns: expanded ? 0 : -1,
                    size: 20,
                    iconSize: 12,
                    radius: 4,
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
                      selected: isDmActive &&
                          ws.activeDmSession?.id == sessions[i].id,
                      removeTooltip: s.t('dmSessionRemove'),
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
      ),
    );
  }
}

bool _isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _sidebarRowHover(BuildContext context, ArborColors c) {
  return _isDarkMode(context)
      ? c.subtleHover.withValues(alpha: 0.7)
      : c.subtleHover;
}

Color _teamSelectedBackground(BuildContext context, ArborColors c) {
  return _isDarkMode(context)
      ? c.subtleHover.withValues(alpha: 0.7)
      : c.subtleHover;
}

Color _sidebarActionHover(BuildContext context, ArborColors c) {
  return _isDarkMode(context)
      ? Color.lerp(c.controlBg, c.textMuted, 0.22)!
      : c.surface;
}

PopupMenuItem<T> _sidebarMenuItem<T>({
  required T value,
  required IconData icon,
  required String label,
  required Color color,
  bool enabled = true,
}) {
  return PopupMenuItem<T>(
    value: value,
    enabled: enabled,
    height: 30,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: color),
          ),
        ),
      ],
    ),
  );
}

class _HoverBuilder extends StatefulWidget {
  const _HoverBuilder({required this.builder});

  final Widget Function(BuildContext context, bool hovered) builder;

  @override
  State<_HoverBuilder> createState() => _HoverBuilderState();
}

class _HoverBuilderState extends State<_HoverBuilder> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.builder(context, _hovered),
    );
  }
}

class _SidebarIconButton extends StatefulWidget {
  const _SidebarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 20,
    this.iconSize = 14,
    this.radius = 6,
    this.quarterTurns = 0,
    this.color,
    this.hoverIconColor,
    this.background,
    this.hoverBackground,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final double radius;
  final int quarterTurns;
  final Color? color;
  final Color? hoverIconColor;
  final Color? background;
  final Color? hoverBackground;
  final bool active;

  @override
  State<_SidebarIconButton> createState() => _SidebarIconButtonState();
}

class _SidebarIconButtonState extends State<_SidebarIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final bg = widget.active
        ? c.accent
        : (_hovered
            ? (widget.hoverBackground ?? _sidebarActionHover(context, c))
            : (widget.background ?? Colors.transparent));
    final fg = widget.active
        ? Colors.white
        : (_hovered
            ? (widget.hoverIconColor ?? c.textSecondary)
            : (widget.color ?? c.textMuted));
    final button = Material(
      color: bg,
      borderRadius: BorderRadius.circular(widget.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(widget.radius),
        onTap: widget.onTap,
        onHover: (value) {
          if (_hovered != value) setState(() => _hovered = value);
        },
        hoverColor: Colors.transparent,
        splashColor: c.accent.withValues(alpha: 0.08),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Center(
            child: RotatedBox(
              quarterTurns: widget.quarterTurns,
              child: Icon(widget.icon, size: widget.iconSize, color: fg),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip.isEmpty) return button;
    return Tooltip(message: widget.tooltip, child: button);
  }
}

class _HoverTextButton extends StatefulWidget {
  const _HoverTextButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_HoverTextButton> createState() => _HoverTextButtonState();
}

class _HoverTextButtonState extends State<_HoverTextButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Material(
      color: _hovered ? c.accentSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: widget.onTap,
        onHover: (value) {
          if (_hovered != value) setState(() => _hovered = value);
        },
        hoverColor: Colors.transparent,
        splashColor: c.accent.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 12, color: c.accent),
              const SizedBox(width: 2),
              Text(
                widget.label,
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
    );
  }
}

class _FooterProfileButton extends StatefulWidget {
  const _FooterProfileButton({
    required this.label,
    required this.switchLabel,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String switchLabel;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_FooterProfileButton> createState() => _FooterProfileButtonState();
}

class _FooterProfileButtonState extends State<_FooterProfileButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final dark = _isDarkMode(context);
    final button = Material(
      color: _hovered
          ? c.subtleHover
          : c.controlBg.withValues(alpha: dark ? 0.5 : 0.7),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: widget.onTap,
        onHover: (value) {
          if (_hovered != value) setState(() => _hovered = value);
        },
        hoverColor: Colors.transparent,
        splashColor: c.accent.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(Icons.dns_outlined, size: 14, color: c.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.switchLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  fontFamily: ArborFonts.mono,
                  fontFamilyFallback: ArborFonts.monoFallback,
                  color: c.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (widget.tooltip.isEmpty) return button;
    return Tooltip(message: widget.tooltip, child: button);
  }
}

class _FooterTextButton extends StatefulWidget {
  const _FooterTextButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_FooterTextButton> createState() => _FooterTextButtonState();
}

class _FooterTextButtonState extends State<_FooterTextButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        color: _hovered ? c.subtleHover : c.controlBg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: widget.onTap,
          onHover: (value) {
            if (_hovered != value) setState(() => _hovered = value);
          },
          hoverColor: Colors.transparent,
          splashColor: c.accent.withValues(alpha: 0.08),
          child: SizedBox(
            height: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 14, color: c.textMuted),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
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

class _SidebarMenuButton<T> extends StatefulWidget {
  const _SidebarMenuButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.iconSize,
    required this.radius,
    required this.menuWidth,
    required this.items,
    required this.onSelected,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final double iconSize;
  final double radius;
  final double menuWidth;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;

  @override
  State<_SidebarMenuButton<T>> createState() => _SidebarMenuButtonState<T>();
}

class _SidebarMenuButtonState<T> extends State<_SidebarMenuButton<T>> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _hovered = false;
  bool _open = false;

  Future<void> _showMenu() async {
    final c = ArborColors.of(context);
    final anchorContext = _anchorKey.currentContext;
    final overlayContext = Overlay.of(context).context;
    if (anchorContext == null) return;
    final box = anchorContext.findRenderObject() as RenderBox;
    final overlayBox = overlayContext.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final overlaySize = overlayBox.size;
    final maxLeft =
        (overlaySize.width - widget.menuWidth - 4).clamp(4.0, double.infinity).toDouble();
    final left = (topLeft.dx + box.size.width - widget.menuWidth)
        .clamp(4.0, maxLeft)
        .toDouble();
    final position = RelativeRect.fromLTRB(
      left,
      topLeft.dy + box.size.height + 4,
      overlaySize.width - topLeft.dx - box.size.width,
      0,
    );
    setState(() => _open = true);
    final selected = await showMenu<T>(
      context: context,
      position: position,
      items: widget.items,
      color: c.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      constraints: BoxConstraints.tightFor(width: widget.menuWidth),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (selected != null) widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final highlighted = _hovered || _open;
    return KeyedSubtree(
      key: _anchorKey,
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: highlighted
              ? _sidebarActionHover(context, c)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(widget.radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.radius),
            onTap: _showMenu,
            onHover: (value) {
              if (_hovered != value) setState(() => _hovered = value);
            },
            hoverColor: Colors.transparent,
            splashColor: c.accent.withValues(alpha: 0.08),
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Center(
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: highlighted ? c.textSecondary : c.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TreeLabel extends StatefulWidget {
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
  State<_TreeLabel> createState() => _TreeLabelState();
}

class _TreeLabelState extends State<_TreeLabel> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 2),
      child: Row(
        children: [
          Expanded(
            child: MouseRegion(
              cursor: widget.onLabelTap != null
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onLabelTap,
                child: Text(
                  widget.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: widget.active || _hovered ? c.accent : c.textMuted,
                  ),
                ),
              ),
            ),
          ),
          if (widget.onAddTap != null)
            _SidebarIconButton(
              icon: Icons.add_rounded,
              tooltip: widget.addTooltip ?? widget.label,
              size: 16,
              iconSize: 12,
              radius: 4,
              hoverIconColor: c.accent,
              onTap: widget.onAddTap!,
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
    final c = ArborColors.of(context);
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
          hoverColor: selected ? Colors.transparent : _sidebarRowHover(context, c),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                IconTheme(
                  data: IconThemeData(color: fg, size: 12),
                  child: leading,
                ),
                const SizedBox(width: 8),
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
                if (trailing != null) ...[
                  const SizedBox(width: 4),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionRow extends StatefulWidget {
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
  State<_SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<_SessionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final fg = widget.selected ? Colors.white : c.textSecondary;
    final alwaysShowActions = MediaQuery.sizeOf(context).width < 768;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: widget.selected ? c.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: widget.onTap,
            hoverColor: widget.selected
                ? Colors.transparent
                : _sidebarRowHover(context, c),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
              child: Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 12,
                    color: fg.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _hovered || alwaysShowActions ? 1 : 0,
                    duration: const Duration(milliseconds: 120),
                    child: _SidebarIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: widget.removeTooltip,
                      size: 20,
                      iconSize: 12,
                      radius: 4,
                      color: widget.selected
                          ? Colors.white.withValues(alpha: 0.8)
                          : c.textMuted,
                      hoverIconColor: widget.selected ? Colors.white : c.rose,
                      hoverBackground: widget.selected
                          ? Colors.white.withValues(alpha: 0.15)
                          : c.rose.withValues(alpha: 0.1),
                      onTap: widget.onRemove,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamTabRow extends StatefulWidget {
  const _TeamTabRow({
    required this.icon,
    required this.label,
    required this.selected,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  State<_TeamTabRow> createState() => _TeamTabRowState();
}

class _TeamTabRowState extends State<_TeamTabRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final fg = widget.selected ? Colors.white : c.textSecondary;
    return Material(
      color: widget.selected ? c.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: widget.onTap,
        onHover: (value) {
          if (_hovered != value) setState(() => _hovered = value);
        },
        hoverColor: widget.selected
            ? Colors.transparent
            : _sidebarRowHover(context, c),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(widget.icon, size: 14, color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 8),
                widget.trailing!,
              ],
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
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

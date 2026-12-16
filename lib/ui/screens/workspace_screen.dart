import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../sidebar/right_sidebar.dart';
import '../widgets/app_components.dart';
import '../widgets/chat_target_sheet.dart';
import '../widgets/chat_view.dart';
import '../widgets/sidebar_nav.dart';
import 'agents_view.dart';
import 'approvals_view.dart';
import 'files_view.dart';
import 'projects_view.dart';
import 'runs_view.dart';
import 'settings_view.dart';

class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});

  static const _mobileBreakpoint = 768.0;

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  bool _navCollapsed = false;
  bool _rightOpen = true;
  bool _rightOverlay = false;
  String _activePanelId = 'terminal';
  String? _rightRequestedAgentId;
  double? _draggingWidth;

  void _openSidebarPanel(String panelId, {String? agentId}) {
    setState(() {
      _activePanelId = panelId;
      _rightOpen = true;
      _rightRequestedAgentId = agentId;
    });
  }

  void _openSidebarFromOtherTab(String panelId, String? agentId) {
    final width = MediaQuery.sizeOf(context).width;
    setState(() {
      _activePanelId = panelId;
      _rightRequestedAgentId = agentId;
      if (width >= 1280) {
        _rightOpen = true;
      } else {
        _rightOverlay = true;
      }
    });
  }

  Future<void> _showChatTargetSheet() async {
    final height = MediaQuery.sizeOf(context).height * 0.72;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => SizedBox(height: height, child: const ChatTargetSheet()),
    );
  }

  Widget _buildProjectHeader(BuildContext context, {Widget? leadingMenuButton}) {
    final ws = ref.watch(workspaceProvider);
    final s = ref.watch(stringsProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 700;
    final team = ws.selectedTeam;
    final activeProjectKey = ws.activeProjectKey.isNotEmpty
        ? ws.activeProjectKey
        : (ws.projects.isNotEmpty ? ws.projects.first.key : '');
    final switcher = ws.projects.isEmpty
        ? null
        : _ProjectSwitcher(
            projects: ws.projects,
            activeKey: activeProjectKey,
            fullWidth: compact,
            onSelected: (key) => notifier.selectProject(key),
          );
    final title = team?.name.isNotEmpty == true
        ? team!.name
        : s.t('selectOrCreateTeam');

    return Container(
      color: c.surface,
      padding: EdgeInsets.fromLTRB(compact ? 12 : 24, 10, compact ? 12 : 24, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (leadingMenuButton != null) ...[
                leadingMenuButton,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 14 : 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (!compact && switcher != null) ...[
                      const SizedBox(width: 10),
                      switcher,
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.refresh_rounded,
                tooltip: s.refresh,
                onTap: () => notifier.refreshAll(),
              ),
            ],
          ),
          if (compact && switcher != null) ...[
            const SizedBox(height: 8),
            switcher,
          ],
          if (team != null &&
              team.description.trim().isNotEmpty &&
              !compact) ...[
            const SizedBox(height: 2),
            Text(
              team.description.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop =
            constraints.maxWidth >= WorkspaceScreen._mobileBreakpoint;
        final isWide = constraints.maxWidth >= 1280;

        Widget buildChatArea(Widget? menuButton) {
          final chat = ChatView(
            onToggleSidebar: () {
              if (isWide) {
                setState(() => _rightOpen = !_rightOpen);
              } else {
                setState(() => _rightOverlay = true);
              }
            },
          );
          final chatCard = ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ColoredBox(color: c.surface, child: chat),
          );
          final contentPadding = isDesktop
              ? const EdgeInsets.fromLTRB(24, 12, 24, 12)
              : const EdgeInsets.all(8);
          Widget body;
          if (isDesktop && isWide) {
            body = Padding(
              padding: contentPadding,
              child: Row(
                children: [
                  Expanded(child: chatCard),
                  RightSidebar(
                    open: _rightOpen,
                    activePanelId: _activePanelId,
                    onOpenPanel: (id) => _openSidebarPanel(id),
                    onClose: () => setState(() => _rightOpen = false),
                    onExpand: () => setState(() => _rightOpen = true),
                    requestedAgentId: _rightRequestedAgentId,
                  ),
                ],
              ),
            );
          } else {
            body = Padding(
              padding: contentPadding,
              child: Stack(
                children: [
                  Positioned.fill(child: chatCard),
                  if (_rightOverlay && !isWide)
                    Positioned.fill(
                      child: Stack(
                        children: [
                          ModalBarrier(
                            color: Colors.black.withValues(alpha: 0.4),
                            dismissible: true,
                            onDismiss: () => setState(() => _rightOverlay = false),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Material(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: SizedBox(
                                width: (constraints.maxWidth * 0.92).clamp(0, 520),
                                height: double.infinity,
                                child: RightSidebar(
                                  open: true,
                                  activePanelId: _activePanelId,
                                  onOpenPanel: (id) => _openSidebarPanel(id),
                                  onClose: () => setState(() => _rightOverlay = false),
                                  onExpand: () => setState(() => _rightOverlay = true),
                                  requestedAgentId: _rightRequestedAgentId,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }
          return Column(
            children: [
              _buildProjectHeader(context, leadingMenuButton: menuButton),
              Expanded(child: body),
            ],
          );
        }

        Widget buildContent(Widget? menuButton) {
          if (ws.activeTab == WorkspaceTab.chat) return buildChatArea(menuButton);
          return switch (ws.activeTab) {
            WorkspaceTab.projects => ProjectsView(leadingMenuButton: menuButton),
            WorkspaceTab.agents => AgentsView(
                leadingMenuButton: menuButton,
                onOpenDiff: (agentId) {
                  notifier.setTab(WorkspaceTab.chat);
                  _openSidebarFromOtherTab('file-diff', agentId);
                },
              ),
            WorkspaceTab.approvals =>
              ApprovalsView(leadingMenuButton: menuButton),
            WorkspaceTab.files => FilesView(leadingMenuButton: menuButton),
            WorkspaceTab.runs => RunsView(
                leadingMenuButton: menuButton,
                onOpenTerminal: (agentId) {
                  notifier.setTab(WorkspaceTab.chat);
                  _openSidebarFromOtherTab('terminal', agentId);
                },
              ),
            WorkspaceTab.settings =>
              SettingsView(leadingMenuButton: menuButton),
            WorkspaceTab.chat => const SizedBox.shrink(),
          };
        }

        if (isDesktop) {
          final savedWidth = _draggingWidth ?? settings.leftSidebarWidth;
          return Scaffold(
            backgroundColor: c.canvas,
            body: Row(
              children: [
                if (_navCollapsed)
                  _CollapsedRail(
                    onExpand: () => setState(() => _navCollapsed = false),
                    onOpenChatTarget: _showChatTargetSheet,
                  )
                else
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox(
                        width: savedWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(right: BorderSide(color: c.border)),
                          ),
                          child: SidebarNav(
                            onCollapse: () =>
                                setState(() => _navCollapsed = true),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: -4,
                        width: 8,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.resizeColumn,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onHorizontalDragUpdate: (d) {
                              setState(() {
                                _draggingWidth = (savedWidth + d.delta.dx)
                                    .clamp(220.0, 480.0);
                              });
                            },
                            onHorizontalDragEnd: (_) {
                              final w = _draggingWidth;
                              setState(() => _draggingWidth = null);
                              if (w != null) {
                                ref
                                    .read(appSettingsProvider.notifier)
                                    .setLeftSidebarWidth(w);
                              }
                            },
                            onDoubleTap: () {
                              setState(() => _draggingWidth = null);
                              ref
                                  .read(appSettingsProvider.notifier)
                                  .setLeftSidebarWidth(272);
                            },
                            child: Center(
                              child: Container(
                                width: 2,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: c.border,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                Expanded(child: buildContent(null)),
              ],
            ),
          );
        }

        final tabs = [
          (tab: WorkspaceTab.chat, icon: Icons.tag_rounded, label: s.navChatroom, badge: 0),
          (tab: WorkspaceTab.projects, icon: Icons.folder_outlined, label: s.navProjects, badge: 0),
          (tab: WorkspaceTab.approvals, icon: Icons.verified_user_outlined, label: s.navApprovals, badge: ws.pendingApprovalCount),
          (tab: WorkspaceTab.agents, icon: Icons.smart_toy_outlined, label: s.navAgents, badge: 0),
          (tab: WorkspaceTab.runs, icon: Icons.terminal_rounded, label: s.navRuns, badge: ws.runningCount),
          (tab: WorkspaceTab.files, icon: Icons.folder_copy_outlined, label: s.navFiles, badge: 0),
        ];

        return Scaffold(
          backgroundColor: c.canvas,
          drawer: Drawer(
            width: 286,
            backgroundColor: c.surface,
            child: SafeArea(
              child: Builder(
                builder: (drawerCtx) => SidebarNav(
                  onNavigate: () => Navigator.of(drawerCtx).pop(),
                ),
              ),
            ),
          ),
          body: SafeArea(
            child: Builder(
              builder: (bodyCtx) => buildContent(
                AppIconButton(
                  icon: Icons.menu_rounded,
                  tooltip: s.t('mobileOpenMenu'),
                  onTap: () => Scaffold.of(bodyCtx).openDrawer(),
                ),
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.96),
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 54,
                child: Row(
                  children: [
                    for (final item in tabs)
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            if (item.tab == WorkspaceTab.chat &&
                                ws.activeTab == WorkspaceTab.chat) {
                              _showChatTargetSheet();
                            } else {
                              notifier.setTab(item.tab);
                            }
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 18,
                                    color: ws.activeTab == item.tab
                                        ? c.accent
                                        : c.textMuted,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w500,
                                      color: ws.activeTab == item.tab
                                          ? c.accent
                                          : c.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              if (item.badge > 0)
                                Positioned(
                                  top: 4,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.tab == WorkspaceTab.approvals
                                          ? c.amber
                                          : c.accent,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      item.badge > 99 ? '99+' : '${item.badge}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                      ),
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
            ),
          ),
        );
      },
    );
  }
}

class _ProjectSwitcher extends StatefulWidget {
  const _ProjectSwitcher({
    required this.projects,
    required this.activeKey,
    required this.onSelected,
    this.fullWidth = false,
  });

  final List<Project> projects;
  final String activeKey;
  final ValueChanged<String> onSelected;
  final bool fullWidth;

  @override
  State<_ProjectSwitcher> createState() => _ProjectSwitcherState();
}

class _ProjectSwitcherState extends State<_ProjectSwitcher> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _hovered = false;

  Project? get _activeProject {
    for (final p in widget.projects) {
      if (p.key == widget.activeKey) return p;
    }
    return widget.projects.isNotEmpty ? widget.projects.first : null;
  }

  Future<void> _showProjects() async {
    final c = ArborColors.of(context);
    final anchorContext = _anchorKey.currentContext;
    final overlayContext = Overlay.of(context).context;
    if (anchorContext == null) return;
    final box = anchorContext.findRenderObject() as RenderBox;
    final overlayBox = overlayContext.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final overlaySize = overlayBox.size;
    final menuWidth = box.size.width < 180 ? 180.0 : box.size.width;
    final maxLeft =
        (overlaySize.width - menuWidth - 8).clamp(4.0, double.infinity).toDouble();
    final left = topLeft.dx.clamp(4.0, maxLeft).toDouble();
    final position = RelativeRect.fromLTRB(
      left,
      topLeft.dy + box.size.height + 6,
      overlaySize.width - left - menuWidth,
      0,
    );
    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: c.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      constraints: BoxConstraints.tightFor(width: menuWidth),
      items: [
        for (final project in widget.projects)
          PopupMenuItem<String>(
            value: project.key,
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: project.key == widget.activeKey
                    ? c.accentSoft
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: project.key == widget.activeKey
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: project.key == widget.activeKey
                            ? c.accentSoftText
                            : c.textSecondary,
                      ),
                    ),
                  ),
                  if (project.key == widget.activeKey) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check_rounded, size: 13, color: c.accentSoftText),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
    if (!mounted || selected == null) return;
    widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final active = _activeProject;
    final trigger = Material(
      color: _hovered ? c.subtleHover : c.controlBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _showProjects,
        onHover: (value) {
          if (_hovered != value) setState(() => _hovered = value);
        },
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize:
                widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Icon(Icons.folder_outlined, size: 12, color: c.textMuted),
              const SizedBox(width: 6),
              if (widget.fullWidth)
                Expanded(
                  child: Text(
                    active?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                )
              else
                Flexible(
                  child: Text(
                    active?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down_rounded, size: 12, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
    return KeyedSubtree(
      key: _anchorKey,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.fullWidth ? double.infinity : 220),
        child: trigger,
      ),
    );
  }
}

class _CollapsedRail extends ConsumerWidget {
  const _CollapsedRail({
    required this.onExpand,
    required this.onOpenChatTarget,
  });

  final VoidCallback onExpand;
  final VoidCallback onOpenChatTarget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);

    return Container(
      width: 58,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.border)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Tooltip(
            message: s.t('sidebarExpand'),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                hoverColor: c.subtleHover,
                onTap: onExpand,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Image.asset('assets/icon.png', width: 32, height: 32),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 24,
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 4),
            color: c.border,
          ),
          _RailTeamSwitcher(
            teams: ws.teams,
            selectedTeamId: ws.selectedTeamId,
            tooltip: s.t('quickSwitchTeamTip'),
            onSelected: notifier.selectTeam,
          ),
          const SizedBox(height: 4),
          AppIconButton(
            icon: Icons.swap_horiz_rounded,
            tooltip: s.t('quickSwitchChannel'),
            size: 40,
            iconSize: 18,
            radius: 12,
            color: ws.activeTab == WorkspaceTab.chat ||
                    ws.activeTab == WorkspaceTab.projects
                ? c.accentSoftText
                : c.textSecondary,
            background: ws.activeTab == WorkspaceTab.chat ||
                    ws.activeTab == WorkspaceTab.projects
                ? c.accentSoft
                : Colors.transparent,
            onTap: onOpenChatTarget,
          ),
          const SizedBox(height: 10),
          _RailTab(
            icon: Icons.forum_outlined,
            tooltip: s.chatroom,
            selected: ws.activeTab == WorkspaceTab.chat,
            onTap: () => notifier.setTab(WorkspaceTab.chat),
          ),
          _RailTab(
            icon: Icons.folder_outlined,
            tooltip: s.projects,
            selected: ws.activeTab == WorkspaceTab.projects,
            onTap: () => notifier.setTab(WorkspaceTab.projects),
          ),
          _RailTab(
            icon: Icons.smart_toy_outlined,
            tooltip: s.t('navAgents'),
            selected: ws.activeTab == WorkspaceTab.agents,
            onTap: () => notifier.setTab(WorkspaceTab.agents),
          ),
          _RailTab(
            icon: Icons.verified_user_outlined,
            tooltip: s.approvals,
            selected: ws.activeTab == WorkspaceTab.approvals,
            badge: ws.pendingApprovalCount,
            badgeColor: c.amber,
            onTap: () => notifier.setTab(WorkspaceTab.approvals),
          ),
          _RailTab(
            icon: Icons.folder_copy_outlined,
            tooltip: s.files,
            selected: ws.activeTab == WorkspaceTab.files,
            onTap: () => notifier.setTab(WorkspaceTab.files),
          ),
          _RailTab(
            icon: Icons.terminal_rounded,
            tooltip: s.runs,
            selected: ws.activeTab == WorkspaceTab.runs,
            badge: ws.runningCount,
            badgeColor: c.accent,
            onTap: () => notifier.setTab(WorkspaceTab.runs),
          ),
          const Spacer(),
          _RailTab(
            icon: Icons.settings_outlined,
            tooltip: s.t('navSettings'),
            selected: ws.activeTab == WorkspaceTab.settings,
            onTap: () => notifier.setTab(WorkspaceTab.settings),
          ),
          Tooltip(
            message: ws.wsConnected ? s.connected : s.t('wsReconnectingTip'),
            child: Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ws.wsConnected ? c.emerald : c.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailTeamSwitcher extends StatefulWidget {
  const _RailTeamSwitcher({
    required this.teams,
    required this.selectedTeamId,
    required this.tooltip,
    required this.onSelected,
  });

  final List<Team> teams;
  final String? selectedTeamId;
  final String tooltip;
  final ValueChanged<String> onSelected;

  @override
  State<_RailTeamSwitcher> createState() => _RailTeamSwitcherState();
}

class _RailTeamSwitcherState extends State<_RailTeamSwitcher> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _hovered = false;
  bool _open = false;

  Future<void> _showTeams() async {
    final c = ArborColors.of(context);
    final anchorContext = _anchorKey.currentContext;
    final overlayContext = Overlay.of(context).context;
    if (anchorContext == null) return;
    final box = anchorContext.findRenderObject() as RenderBox;
    final overlayBox = overlayContext.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final overlaySize = overlayBox.size;
    const menuWidth = 224.0;
    final maxLeft =
        (overlaySize.width - menuWidth - 4).clamp(4.0, double.infinity).toDouble();
    final left = topLeft.dx.clamp(4.0, maxLeft).toDouble();
    final position = RelativeRect.fromLTRB(
      left,
      topLeft.dy + box.size.height + 4,
      overlaySize.width - left - menuWidth,
      0,
    );
    setState(() => _open = true);
    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: c.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      constraints: const BoxConstraints.tightFor(width: menuWidth),
      items: [
        for (final team in widget.teams)
          PopupMenuItem<String>(
            value: team.id,
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: team.id == widget.selectedTeamId
                    ? c.accentSoft
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.groups_outlined,
                    size: 14,
                    color: team.id == widget.selectedTeamId
                        ? c.accentSoftText
                        : c.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: team.id == widget.selectedTeamId
                            ? c.accentSoftText
                            : c.textSecondary,
                      ),
                    ),
                  ),
                  if (team.pendingApprovals > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: c.amber,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${team.pendingApprovals}',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '${team.agentCount}',
                    style: TextStyle(
                      fontSize: 9,
                      fontFamily: ArborFonts.mono,
                      fontFamilyFallback: ArborFonts.monoFallback,
                      color: c.textMuted,
                    ),
                  ),
                  if (team.id == widget.selectedTeamId) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.check_rounded, size: 13, color: c.accentSoftText),
                  ],
                ],
              ),
            ),
          ),
      ],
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
          color: highlighted ? c.subtleHover : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _showTeams,
            onHover: (value) {
              if (_hovered != value) setState(() => _hovered = value);
            },
            hoverColor: Colors.transparent,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: Icon(
                  Icons.groups_2_outlined,
                  size: 18,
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

class _RailTab extends StatelessWidget {
  const _RailTab({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.badge = 0,
    this.badgeColor,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final int badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppIconButton(
            icon: icon,
            tooltip: tooltip,
            onTap: onTap,
            size: 40,
            iconSize: 18,
            radius: 12,
            active: selected,
          ),
          if (badge > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeColor ?? c.accent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

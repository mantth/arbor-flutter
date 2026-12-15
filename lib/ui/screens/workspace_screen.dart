import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ATeamColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop =
            constraints.maxWidth >= WorkspaceScreen._mobileBreakpoint;
        final isWide = constraints.maxWidth >= 1280;

        Widget buildChatArea(Widget? menuButton) {
          final chat = ChatView(
            leadingMenuButton: menuButton,
            onToggleSidebar: () {
              if (isWide) {
                setState(() => _rightOpen = !_rightOpen);
              } else {
                setState(() => _rightOverlay = true);
              }
            },
          );
          if (isDesktop && isWide) {
            return Row(
              children: [
                Expanded(child: chat),
                RightSidebar(
                  open: _rightOpen,
                  activePanelId: _activePanelId,
                  onOpenPanel: (id) => _openSidebarPanel(id),
                  onClose: () => setState(() => _rightOpen = false),
                  onExpand: () => setState(() => _rightOpen = true),
                  requestedAgentId: _rightRequestedAgentId,
                ),
              ],
            );
          }
          return Stack(
            children: [
              Positioned.fill(child: chat),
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
    final c = ATeamColors.of(context);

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
            message: s.t('teamMenuExpand'),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onExpand,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.hub_rounded, color: Colors.white, size: 19),
              ),
            ),
          ),
          const SizedBox(height: 6),
          PopupMenuButton<String>(
            tooltip: s.t('quickSwitchTeamTip'),
            padding: EdgeInsets.zero,
            onSelected: (teamId) => notifier.selectTeam(teamId),
            itemBuilder: (_) => [
              for (final team in ws.teams)
                PopupMenuItem(
                  value: team.id,
                  height: 34,
                  child: Row(
                    children: [
                      Icon(
                        Icons.groups_outlined,
                        size: 14,
                        color: team.id == ws.selectedTeamId ? c.accent : c.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          team.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: team.id == ws.selectedTeamId
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      if (team.id == ws.selectedTeamId)
                        Icon(Icons.check_rounded, size: 13, color: c.accent),
                    ],
                  ),
                ),
            ],
            child: AppIconButton(
              icon: Icons.groups_2_outlined,
              tooltip: s.t('quickSwitchTeam'),
              size: 38,
              iconSize: 18,
              background: c.controlBg,
            ),
          ),
          const SizedBox(height: 4),
          AppIconButton(
            icon: Icons.swap_horiz_rounded,
            tooltip: s.t('quickSwitchChannel'),
            size: 38,
            iconSize: 18,
            background: c.accentSoft,
            color: c.accentSoftText,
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
            tooltip: s.members,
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
    final c = ATeamColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppIconButton(
            icon: icon,
            tooltip: tooltip,
            onTap: onTap,
            size: 38,
            iconSize: 18,
            radius: 10,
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

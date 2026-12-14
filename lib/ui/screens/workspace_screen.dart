import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/chat_view.dart';
import '../widgets/sidebar_nav.dart';
import 'agents_view.dart';
import 'approvals_view.dart';
import 'files_view.dart';
import 'projects_view.dart';
import 'runs_view.dart';

class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});

  static const _desktopBreakpoint = 840.0;

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  bool _navCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final s = ref.watch(stringsProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ATeamColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop =
            constraints.maxWidth >= WorkspaceScreen._desktopBreakpoint;

        Widget buildContent(Widget? menuButton) {
          return switch (ws.activeTab) {
            WorkspaceTab.chat => ChatView(leadingMenuButton: menuButton),
            WorkspaceTab.projects =>
              ProjectsView(leadingMenuButton: menuButton),
            WorkspaceTab.agents => AgentsView(leadingMenuButton: menuButton),
            WorkspaceTab.approvals =>
              ApprovalsView(leadingMenuButton: menuButton),
            WorkspaceTab.files => FilesView(leadingMenuButton: menuButton),
            WorkspaceTab.runs => RunsView(leadingMenuButton: menuButton),
          };
        }

        if (isDesktop) {
          return Scaffold(
            backgroundColor: c.canvas,
            body: Row(
              children: [
                if (_navCollapsed)
                  Container(
                    width: 58,
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border(right: BorderSide(color: c.border)),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        Tooltip(
                          message: s.appTitle,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _navCollapsed = false),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: c.accent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.hub_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _RailBtn(
                          icon: Icons.forum_outlined,
                          tooltip: s.chatroom,
                          selected: ws.activeTab == WorkspaceTab.chat,
                          onTap: () => notifier.setTab(WorkspaceTab.chat),
                        ),
                        const SizedBox(height: 6),
                        _RailBtn(
                          icon: Icons.folder_outlined,
                          tooltip: s.projects,
                          selected: ws.activeTab == WorkspaceTab.projects,
                          onTap: () => notifier.setTab(WorkspaceTab.projects),
                        ),
                        const SizedBox(height: 6),
                        _RailBtn(
                          icon: Icons.smart_toy_outlined,
                          tooltip: s.members,
                          selected: ws.activeTab == WorkspaceTab.agents,
                          onTap: () => notifier.setTab(WorkspaceTab.agents),
                        ),
                        const SizedBox(height: 6),
                        _RailBtn(
                          icon: Icons.verified_user_outlined,
                          tooltip: s.approvals,
                          selected: ws.activeTab == WorkspaceTab.approvals,
                          badgeCount: ws.pendingApprovalCount,
                          badgeColor: c.amber,
                          onTap: () => notifier.setTab(WorkspaceTab.approvals),
                        ),
                        const SizedBox(height: 6),
                        _RailBtn(
                          icon: Icons.folder_copy_outlined,
                          tooltip: s.files,
                          selected: ws.activeTab == WorkspaceTab.files,
                          onTap: () => notifier.setTab(WorkspaceTab.files),
                        ),
                        const SizedBox(height: 6),
                        _RailBtn(
                          icon: Icons.terminal_rounded,
                          tooltip: s.runs,
                          selected: ws.activeTab == WorkspaceTab.runs,
                          badgeCount: ws.runningCount,
                          badgeColor: c.accent,
                          onTap: () => notifier.setTab(WorkspaceTab.runs),
                        ),
                        const Spacer(),
                        Tooltip(
                          message:
                              ws.wsConnected ? s.connected : s.reconnecting,
                          child: Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ws.wsConnected ? c.emerald : c.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: 268,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(right: BorderSide(color: c.border)),
                      ),
                      child: SidebarNav(
                        onCollapse: () => setState(() => _navCollapsed = true),
                      ),
                    ),
                  ),
                Expanded(child: buildContent(null)),
              ],
            ),
          );
        }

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
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.menu_rounded, size: 20),
                  onPressed: () => Scaffold.of(bodyCtx).openDrawer(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RailBtn extends StatelessWidget {
  const _RailBtn({
    required this.icon,
    required this.tooltip,
    required this.selected,
    this.badgeCount = 0,
    this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final int badgeCount;
  final Color? badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: selected ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : c.textSecondary,
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeColor ?? c.accent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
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

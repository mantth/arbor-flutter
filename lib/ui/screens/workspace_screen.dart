import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/workspace_provider.dart';
import '../widgets/chat_view.dart';
import '../widgets/sidebar_nav.dart';
import 'approvals_view.dart';
import 'runs_view.dart';

class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  static const _desktopBreakpoint = 840.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab =
        ref.watch(workspaceProvider.select((s) => s.activeTab));
    final cs = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;

        Widget buildContent(Widget? menuButton) {
          return switch (activeTab) {
            WorkspaceTab.chat => ChatView(leadingMenuButton: menuButton),
            WorkspaceTab.approvals =>
              ApprovalsView(leadingMenuButton: menuButton),
            WorkspaceTab.runs => RunsView(leadingMenuButton: menuButton),
          };
        }

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 276,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(color: cs.outlineVariant),
                      ),
                    ),
                    child: const SidebarNav(),
                  ),
                ),
                Expanded(child: buildContent(null)),
              ],
            ),
          );
        }

        return Scaffold(
          drawer: Drawer(
            width: 290,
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
                  icon: const Icon(Icons.menu_rounded),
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

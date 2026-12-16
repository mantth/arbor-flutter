import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';
import 'diff_panel.dart';
import 'terminal_panel.dart';

class SidebarPanelDef {
  const SidebarPanelDef({
    required this.id,
    required this.titleKey,
    required this.icon,
  });

  final String id;
  final String titleKey;
  final IconData icon;
}

const List<SidebarPanelDef> kSidebarPanels = [
  SidebarPanelDef(
    id: 'terminal',
    titleKey: 'navTerminal',
    icon: Icons.terminal_rounded,
  ),
  SidebarPanelDef(
    id: 'file-diff',
    titleKey: 'navFileDiff',
    icon: Icons.difference_outlined,
  ),
];

class RightSidebar extends ConsumerWidget {
  const RightSidebar({
    super.key,
    required this.open,
    required this.activePanelId,
    required this.onOpenPanel,
    required this.onClose,
    required this.onExpand,
    this.requestedAgentId,
  });

  final bool open;
  final String activePanelId;
  final ValueChanged<String> onOpenPanel;
  final VoidCallback onClose;
  final VoidCallback onExpand;
  final String? requestedAgentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final ws = ref.watch(workspaceProvider);
    final c = ArborColors.of(context);
    final visible =
        kSidebarPanels.where((p) => !settings.disabledSidebarPanels.contains(p.id)).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final active = visible.firstWhere(
      (p) => p.id == activePanelId,
      orElse: () => visible.first,
    );
    final isWide = MediaQuery.sizeOf(context).width >= 1280;

    if (isWide && !open) {
      return Container(
        width: 40,
        margin: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.xxl),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            AppIconButton(
              icon: Icons.keyboard_double_arrow_left_rounded,
              tooltip: s.t('sidebarExpand'),
              active: true,
              background: c.accentSoft,
              color: c.accentSoftText,
              onTap: onExpand,
            ),
            Container(
              width: 22,
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: c.border,
            ),
            for (final panel in visible) ...[
              AppIconButton(
                icon: panel.icon,
                tooltip: s.t(panel.titleKey),
                onTap: () => onOpenPanel(panel.id),
              ),
              const SizedBox(height: 4),
            ],
          ],
        ),
      );
    }
    if (!isWide && !open) return const SizedBox.shrink();

    final teamId = ws.selectedTeamId ?? '';
    final panelBody = active.id == 'terminal'
        ? TerminalPanel(teamId: teamId, compact: true)
        : FileDiffPanel(requestedAgentId: requestedAgentId);

    return Container(
      width: isWide ? 400 : null,
      margin: isWide ? const EdgeInsets.only(left: 12) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(isWide ? AppRadius.xxl : 0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final panel in visible)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Material(
                              color: panel.id == active.id ? c.accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                onTap: () => onOpenPanel(panel.id),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 7,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        panel.icon,
                                        size: 14,
                                        color: panel.id == active.id
                                            ? Colors.white
                                            : c.textSecondary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        s.t(panel.titleKey),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: panel.id == active.id
                                              ? Colors.white
                                              : c.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                AppIconButton(
                  icon: Icons.keyboard_double_arrow_right_rounded,
                  tooltip: s.t('sidebarCollapse'),
                  onTap: onClose,
                  size: 28,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(isWide ? 6 : 0),
              child: panelBody,
            ),
          ),
        ],
      ),
    );
  }
}

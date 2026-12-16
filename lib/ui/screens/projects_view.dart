import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';
import '../widgets/manage_dialogs.dart';

class ProjectsView extends ConsumerWidget {
  const ProjectsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 24.0;
    final teamName = ws.selectedTeam?.name ?? '';
    final activeKey = ws.activeProjectKey.isNotEmpty
        ? ws.activeProjectKey
        : (ws.projects.isNotEmpty ? ws.projects.first.key : '');

    Future<void> deleteProject(project) async {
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

    return Column(
      children: [
        PageHeader(
          title: teamName.isEmpty ? s.t('projectsTitle') : '${s.t('projectsTitle')} · $teamName',
          icon: Icons.folder_outlined,
          leading: leadingMenuButton,
          trailing: [
            AppButton(
              label: s.t('newProjectBtn'),
              icon: Icons.add_rounded,
              compact: true,
              onPressed: () => showProjectDialog(context),
            ),
            AppIconButton(
              icon: Icons.refresh_rounded,
              tooltip: s.refresh,
              onTap: () => notifier.refreshAll(),
            ),
          ],
        ),
        Expanded(
          child: Container(
            color: c.canvas,
            child: ws.projects.isEmpty
                ? EmptyState(
                    icon: Icons.folder_open_outlined,
                    message: s.t('noProjectsYet'),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 1150
                          ? 3
                          : constraints.maxWidth >= 700
                              ? 2
                              : 1;
                      return GridView.builder(
                        padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 24),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: 168,
                        ),
                        itemCount: ws.projects.length,
                        itemBuilder: (context, index) {
                          final project = ws.projects[index];
                          final active = project.key == activeKey;
                          final deletable = ws.projects.length > 1 &&
                              project.agentCount == 0 &&
                              project.messageCount == 0;
                          return AppCard(
                            color: active
                                ? c.accentSoft.withValues(alpha: 0.7)
                                : c.surface,
                            radius: AppRadius.xxl,
                            padding: const EdgeInsets.all(16),
                            onTap: () => notifier.selectProject(project.key),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: active ? c.accent.withValues(alpha: 0.18) : c.controlBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.folder_outlined,
                                        size: 15,
                                        color: active ? c.accentSoftText : c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            project.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            project.key,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontFamily: ArborFonts.mono,
                                              fontFamilyFallback: ArborFonts.monoFallback,
                                              color: c.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (active)
                                      PillBadge(
                                        text: s.t('projectActive'),
                                        color: c.accent.withValues(alpha: 0.18),
                                        textColor: c.accentSoftText,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: Text(
                                    project.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.4,
                                      color: project.description.isEmpty ? c.textMuted : c.textSecondary,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Icon(Icons.people_outline_rounded, size: 12, color: c.textMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      s.t('projectAgentsCount', {'n': project.agentCount}),
                                      style: TextStyle(fontSize: 10, color: c.textMuted),
                                    ),
                                    const SizedBox(width: 10),
                                    Icon(Icons.forum_outlined, size: 12, color: c.textMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      s.t('projectMessagesCount', {'n': project.messageCount}),
                                      style: TextStyle(fontSize: 10, color: c.textMuted),
                                    ),
                                    const Spacer(),
                                    AppIconButton(
                                      icon: Icons.edit_outlined,
                                      tooltip: s.edit,
                                      size: 26,
                                      iconSize: 14,
                                      onTap: () => showProjectDialog(context, editing: project),
                                    ),
                                    AppIconButton(
                                      icon: Icons.delete_outline_rounded,
                                      tooltip: deletable ? s.t('projectDelete') : s.t('projectDeleteBlocked'),
                                      size: 26,
                                      iconSize: 14,
                                      color: deletable ? c.textMuted : c.textMuted.withValues(alpha: 0.35),
                                      onTap: deletable ? () => deleteProject(project) : null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

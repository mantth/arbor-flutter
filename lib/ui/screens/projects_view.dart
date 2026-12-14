import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/manage_dialogs.dart';

class ProjectsView extends ConsumerWidget {
  const ProjectsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ATeamColors.of(context);

    return Column(
      children: [
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Row(
            children: [
              ?leadingMenuButton,
              Icon(Icons.folder_outlined, size: 18, color: c.accent),
              const SizedBox(width: 8),
              Text(
                '${s.projects} (${ws.projects.length})',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showProjectDialog(context),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.add_rounded, size: 15),
                label: Text(s.createBtn, style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: s.refresh,
                icon: Icon(Icons.refresh_rounded, size: 18, color: c.textMuted),
                onPressed: () => notifier.refreshAll(),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: c.canvas,
            child: ws.projects.isEmpty
                ? Center(
                    child: Text(
                      s.noProjects,
                      style: TextStyle(fontSize: 12.5, color: c.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: ws.projects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final project = ws.projects[index];
                      final deletable = ws.projects.length > 1 &&
                          project.agentCount == 0 &&
                          project.messageCount == 0;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: c.accentSoft,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                Icons.folder_outlined,
                                size: 18,
                                color: c.accentSoftText,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.name,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  if (project.workingDir.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      project.workingDir,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontFamily: 'monospace',
                                        color: c.textMuted,
                                      ),
                                    ),
                                  ],
                                  if (project.description.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      project.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  notifier.selectProject(project.key),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              child: Text(
                                s.openChatroom,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: s.edit,
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: c.textMuted,
                              ),
                              onPressed: () =>
                                  showProjectDialog(context, editing: project),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: s.delete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: deletable ? c.rose : c.textMuted.withValues(alpha: 0.35),
                              ),
                              onPressed: deletable
                                  ? () async {
                                      if (await showDeleteConfirmDialog(
                                        context,
                                        ref,
                                        name: project.name,
                                      )) {
                                        await notifier
                                            .deleteProject(project.id);
                                      }
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

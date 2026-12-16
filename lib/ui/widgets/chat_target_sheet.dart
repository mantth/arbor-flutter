import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';
import 'app_components.dart';

class ChatTargetSheet extends ConsumerWidget {
  const ChatTargetSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);

    final activeProjectKey = ws.activeProjectKey.isNotEmpty
        ? ws.activeProjectKey
        : (ws.projects.isNotEmpty ? ws.projects.first.key : '');
    final activeProject = ws.projects
        .where((p) => p.key == activeProjectKey)
        .cast<Project?>()
        .firstWhere((p) => true, orElse: () => null);
    final agents = ws.activeChannelAgents;
    final agentIds = agents.map((a) => a.id).toSet();
    final groups = ws.chatGroups
        .where((g) => agentIds.isEmpty || g.memberAgentIds.any(agentIds.contains))
        .toList();
    final chatActive = ws.activeTab == WorkspaceTab.chat &&
        ws.activeGroupId == null &&
        ws.dmAgentId == null;

    Widget row({
      required bool active,
      required Widget leading,
      required String label,
      String? trailingText,
      required VoidCallback onTap,
      VoidCallback? onAdd,
      String? addTooltip,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: active ? c.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    child: Row(
                      children: [
                        IconTheme(
                          data: IconThemeData(
                            size: 16,
                            color: active ? c.accentSoftText : c.textSecondary,
                          ),
                          child: leading,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w400,
                              color: active ? c.accentSoftText : c.textPrimary,
                            ),
                          ),
                        ),
                        if (trailingText != null)
                          Text(
                            trailingText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontFamily: ArborFonts.mono,
                              fontFamilyFallback: ArborFonts.monoFallback,
                              color: c.textMuted,
                            ),
                          ),
                        if (active) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.check_rounded, size: 14, color: c.accent),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onAdd != null)
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: addTooltip,
                onTap: onAdd,
              ),
          ],
        ),
      );
    }

    Widget sectionLabel(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: c.textMuted,
            ),
          ),
        );

    Widget sessionRow({
      required bool active,
      required String label,
      required VoidCallback onTap,
      required VoidCallback onDelete,
    }) {
      return Padding(
        padding: const EdgeInsets.only(left: 22),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: active ? c.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 13,
                          color: active ? c.accentSoftText : c.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w400,
                              color: active ? c.accentSoftText : c.textSecondary,
                            ),
                          ),
                        ),
                        if (active)
                          Icon(Icons.check_rounded, size: 13, color: c.accent),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AppIconButton(
              icon: Icons.delete_outline_rounded,
              tooltip: s.removeSession,
              size: 26,
              iconSize: 14,
              onTap: onDelete,
            ),
          ],
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Column(
          children: [
            AppModalHeader(
              title: s.t('chatTargetTitle'),
              icon: Icons.forum_outlined,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  if (activeProject != null) sectionLabel(activeProject.name),
                  row(
                    active: chatActive &&
                        (ws.activeProjectKey == activeProjectKey ||
                            ws.activeProjectKey.isEmpty),
                    leading: const Icon(Icons.tag_rounded),
                    label: s.chatroom,
                    onTap: () {
                      if (activeProjectKey.isNotEmpty) {
                        notifier.selectProject(activeProjectKey);
                      } else {
                        notifier.openChatroom();
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                  if (groups.isNotEmpty) ...[
                    sectionLabel(s.groups),
                    for (final group in groups) ...[
                      Builder(builder: (context) {
                        final sessions = ws.groupSessionsFor(group.id);
                        final hasMultiple = sessions.length > 1;
                        final active = ws.activeGroupId == group.id;
                        return Column(
                          children: [
                            row(
                              active: active && !hasMultiple,
                              leading: const Icon(Icons.groups_outlined),
                              label: group.name,
                              trailingText: '${group.memberAgentIds.length}',
                              onTap: () {
                                notifier.openGroup(group.id,
                                    projectKey: activeProjectKey);
                                Navigator.of(context).pop();
                              },
                              onAdd: () async {
                                await notifier.createGroupSession(group.id);
                                if (context.mounted) Navigator.of(context).pop();
                              },
                              addTooltip: s.newGroupSession,
                            ),
                            if (hasMultiple)
                              for (var i = 0; i < sessions.length; i++)
                                sessionRow(
                                  active: active &&
                                      ws.activeGroupSession?.id == sessions[i].id,
                                  label: sessions[i].title.isNotEmpty
                                      ? sessions[i].title
                                      : s.defaultSessionName(i + 1),
                                  onTap: () {
                                    notifier.openGroup(
                                      group.id,
                                      sessionId: sessions[i].id,
                                      projectKey: activeProjectKey,
                                    );
                                    Navigator.of(context).pop();
                                  },
                                  onDelete: () =>
                                      notifier.deleteGroupSession(sessions[i].id),
                                ),
                          ],
                        );
                      }),
                    ],
                  ],
                  if (agents.isNotEmpty) ...[
                    sectionLabel(s.directMessages),
                    for (final agent in agents) ...[
                      Builder(builder: (context) {
                        final sessions = ws.dmSessionsFor(agent.id);
                        final hasMultiple = sessions.length > 1;
                        final active = ws.dmAgentId == agent.id;
                        return Column(
                          children: [
                            row(
                              active: active && !hasMultiple,
                              leading: AgentAvatar(
                                name: agent.name,
                                role: agent.role,
                                online: agent.online,
                                size: 20,
                              ),
                              label: agent.name,
                              onTap: () {
                                notifier.openDm(agent.id,
                                    projectKey: activeProjectKey);
                                Navigator.of(context).pop();
                              },
                              onAdd: () async {
                                await notifier.createDmSession(agent.id);
                                if (context.mounted) Navigator.of(context).pop();
                              },
                              addTooltip: s.newDmSession,
                            ),
                            if (hasMultiple)
                              for (var i = 0; i < sessions.length; i++)
                                sessionRow(
                                  active: active &&
                                      ws.activeDmSession?.id == sessions[i].id,
                                  label: sessions[i].title.isNotEmpty
                                      ? sessions[i].title
                                      : s.defaultSessionName(i + 1),
                                  onTap: () {
                                    notifier.openDm(
                                      agent.id,
                                      sessionId: sessions[i].id,
                                      projectKey: activeProjectKey,
                                    );
                                    Navigator.of(context).pop();
                                  },
                                  onDelete: () => notifier
                                      .deleteDmSession(sessions[i].id),
                                ),
                          ],
                        );
                      }),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

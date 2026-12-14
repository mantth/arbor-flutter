import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/agent_avatar.dart';
import '../widgets/manage_dialogs.dart';

class AgentsView extends ConsumerWidget {
  const AgentsView({super.key, this.leadingMenuButton});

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
              Icon(Icons.smart_toy_outlined, size: 18, color: c.accent),
              const SizedBox(width: 8),
              Text(
                '${s.members} (${ws.agents.length})',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showAgentDialog(context),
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
            child: ws.agents.isEmpty
                ? Center(
                    child: Text(
                      s.noAgents,
                      style: TextStyle(fontSize: 12.5, color: c.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: ws.agents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final agent = ws.agents[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            AgentAvatar(
                              name: agent.name,
                              online: agent.online,
                              size: 36,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          agent.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: c.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.subtleHover,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          agent.role,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: c.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (agent.agentRuntimeType.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c.accentSoft,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            agent.agentRuntimeType,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: c.accentSoftText,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (agent.description.isNotEmpty ||
                                      agent.project.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      [
                                        if (agent.project.isNotEmpty)
                                          agent.project,
                                        if (agent.description.isNotEmpty)
                                          agent.description,
                                      ].join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: c.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () => notifier.openDm(agent.id),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              child: Text(
                                s.chat,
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
                                  showAgentDialog(context, editing: agent),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: s.delete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: c.rose,
                              ),
                              onPressed: () async {
                                if (await showDeleteConfirmDialog(
                                  context,
                                  ref,
                                  name: agent.name,
                                )) {
                                  await notifier.deleteAgent(agent.id);
                                }
                              },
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

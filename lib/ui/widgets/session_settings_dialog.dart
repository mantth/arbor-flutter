import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/fonts.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'agent_avatar.dart';

Future<void> showSessionSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _SessionSettingsDialog(),
  );
}

class _SessionSettingsDialog extends ConsumerStatefulWidget {
  const _SessionSettingsDialog();

  @override
  ConsumerState<_SessionSettingsDialog> createState() =>
      _SessionSettingsDialogState();
}

class _SessionSettingsDialogState
    extends ConsumerState<_SessionSettingsDialog> {
  final Set<String> _resettingIds = {};

  String _sessionIdForAgent(WorkspaceState ws, Agent agent) {
    if (ws.dmAgentId != null) {
      return ws.activeDmSession?.runtimeSessionId ?? '';
    }
    if (ws.activeGroupId != null) {
      return ws.activeGroupSession?.agentSessions[agent.id] ?? '';
    }
    return agent.sessionId;
  }

  Future<void> _resetAgent(WorkspaceState ws, Agent agent) async {
    final notifier = ref.read(workspaceProvider.notifier);
    setState(() => _resettingIds.add(agent.id));
    try {
      if (ws.dmAgentId != null) {
        final session = ws.activeDmSession;
        if (session != null) {
          await notifier.resetDmSession(session.id);
        } else {
          await notifier.resetAgentSharedSession(agent.id);
        }
      } else if (ws.activeGroupId != null) {
        final session = ws.activeGroupSession;
        if (session != null) {
          await notifier.resetGroupSessionAgent(session.id, agent.id);
        } else {
          await notifier.resetAgentSharedSession(agent.id);
        }
      } else {
        await notifier.resetAgentSharedSession(agent.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _resettingIds.remove(agent.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final agents = ws.activeChannelAgents;
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.tune_rounded, size: 20, color: cs.primary),
          const SizedBox(width: 8),
          Text(s.sessionSettings),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: agents.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  s.noActiveSession,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: agents.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final agent = agents[index];
                  final sid = _sessionIdForAgent(ws, agent);
                  final resetting = _resettingIds.contains(agent.id);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: AgentAvatar(
                      name: agent.name,
                      online: agent.online,
                      size: 32,
                    ),
                    title: Text(
                      agent.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      sid.isEmpty ? s.noActiveSession : sid,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: sid.isEmpty ? null : ATeamFonts.mono,
                        fontFamilyFallback:
                            sid.isEmpty ? null : ATeamFonts.monoFallback,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    trailing: OutlinedButton(
                      onPressed: (resetting || sid.isEmpty)
                          ? null
                          : () => _resetAgent(ws, agent),
                      child: Text(resetting ? s.resetting : s.resetSession),
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/run_log_timeline.dart';

class RunsView extends ConsumerWidget {
  const RunsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  static final _fmt = DateFormat('MM-dd HH:mm:ss');

  Future<void> _showLogsDialog(
    BuildContext context,
    WidgetRef ref,
    AgentRun run,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _RunLogsDialog(run: run),
    );
  }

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
              Icon(Icons.terminal_rounded, size: 18, color: c.accent),
              const SizedBox(width: 8),
              Text(
                s.runs,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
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
            child: ws.runs.isEmpty
                ? Center(
                    child: Text(
                      s.noRuns,
                      style: TextStyle(fontSize: 12.5, color: c.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: ws.runs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final run = ws.runs[index];
                      final statusColor = switch (run.status) {
                        'succeeded' || 'completed' => c.emerald,
                        'failed' || 'error' => c.rose,
                        'running' || 'queued' => c.accent,
                        _ => c.textMuted,
                      };
                      return Material(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showLogsDialog(context, ref, run),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  run.status == 'running'
                                      ? Icons.play_circle_outline_rounded
                                      : run.status == 'failed'
                                          ? Icons.error_outline_rounded
                                          : Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              run.agentName.isNotEmpty
                                                  ? run.agentName
                                                  : run.agentId,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: c.textPrimary,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              run.status,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (run.errorMessage.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          run.errorMessage,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: c.rose,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ] else if (run.summary.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          run.summary,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: c.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                      if (run.createdAt != null) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          _fmt.format(run.createdAt!),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: c.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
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

class _RunLogsDialog extends ConsumerStatefulWidget {
  const _RunLogsDialog({required this.run});

  final AgentRun run;

  @override
  ConsumerState<_RunLogsDialog> createState() => _RunLogsDialogState();
}

class _RunLogsDialogState extends ConsumerState<_RunLogsDialog> {
  String _rawLogs = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final fetched = await ref
          .read(workspaceProvider.notifier)
          .fetchRunLogs(widget.run.id);
      if (mounted) {
        setState(() {
          _rawLogs = fetched;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _rawLogs = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final live = ref.watch(
      workspaceProvider.select((ws) => ws.liveLogs[widget.run.id] ?? const []),
    );
    final c = ATeamColors.of(context);

    return AlertDialog(
      title: Text(
        widget.run.agentName.isNotEmpty
            ? widget.run.agentName
            : widget.run.agentId,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      content: SizedBox(
        width: 560,
        height: 420,
        child: _loading && live.isEmpty
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.canvas,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: live.isNotEmpty
                      ? RunLogTimeline(chunks: live, strings: s)
                      : SelectableText(
                          _rawLogs.isEmpty ? '—' : _rawLogs,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            height: 1.45,
                            color: c.textPrimary,
                          ),
                        ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
      ],
    );
  }
}

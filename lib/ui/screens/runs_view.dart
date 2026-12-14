import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';

class RunsView extends ConsumerWidget {
  const RunsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  static final _fmt = DateFormat('MM-dd HH:mm:ss');

  Future<void> _showLogsDialog(
    BuildContext context,
    WidgetRef ref,
    AgentRun run,
  ) async {
    final live = ref.read(workspaceProvider).liveLogs[run.id] ?? const [];
    final liveText = live.map((c) => c.text).join();
    await showDialog<void>(
      context: context,
      builder: (ctx) => _RunLogsDialog(run: run, initialLiveText: liveText),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      children: [
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: Row(
            children: [
              ?leadingMenuButton,
              Icon(Icons.terminal_rounded, size: 20, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                s.runs,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: s.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 19),
                onPressed: () => notifier.refreshAll(),
              ),
            ],
          ),
        ),
        Expanded(
          child: ws.runs.isEmpty
              ? Center(
                  child: Text(
                    s.noRuns,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: ws.runs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final run = ws.runs[index];
                    final statusColor = switch (run.status) {
                      'succeeded' || 'completed' => const Color(0xFF10B981),
                      'failed' || 'error' => cs.error,
                      'running' || 'queued' => cs.primary,
                      _ => cs.onSurfaceVariant,
                    };
                    return Card(
                      child: ListTile(
                        onTap: () => _showLogsDialog(context, ref, run),
                        leading: Icon(
                          run.status == 'running'
                              ? Icons.play_circle_outline_rounded
                              : run.status == 'failed'
                                  ? Icons.error_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                          color: statusColor,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                run.agentName.isNotEmpty
                                    ? run.agentName
                                    : run.agentId,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                run.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (run.errorMessage.isNotEmpty)
                              Text(
                                run.errorMessage,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: cs.error, fontSize: 12),
                              )
                            else if (run.summary.isNotEmpty)
                              Text(
                                run.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            if (run.createdAt != null)
                              Text(
                                _fmt.format(run.createdAt!),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _RunLogsDialog extends ConsumerStatefulWidget {
  const _RunLogsDialog({
    required this.run,
    required this.initialLiveText,
  });

  final AgentRun run;
  final String initialLiveText;

  @override
  ConsumerState<_RunLogsDialog> createState() => _RunLogsDialogState();
}

class _RunLogsDialogState extends ConsumerState<_RunLogsDialog> {
  String _logs = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _logs = widget.initialLiveText;
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final fetched =
          await ref.read(workspaceProvider.notifier).fetchRunLogs(widget.run.id);
      if (mounted) {
        setState(() {
          if (fetched.isNotEmpty) _logs = fetched;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _logs = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(
        widget.run.agentName.isNotEmpty
            ? widget.run.agentName
            : widget.run.agentId,
      ),
      content: SizedBox(
        width: 560,
        height: 420,
        child: _loading && _logs.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _logs.isEmpty ? '—' : _logs,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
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

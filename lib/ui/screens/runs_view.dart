import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';
import '../widgets/run_log_timeline.dart';

class RunsView extends ConsumerStatefulWidget {
  const RunsView({
    super.key,
    this.leadingMenuButton,
    this.onOpenTerminal,
  });

  final Widget? leadingMenuButton;
  final ValueChanged<String>? onOpenTerminal;

  @override
  ConsumerState<RunsView> createState() => _RunsViewState();
}

class _RunsViewState extends ConsumerState<RunsView> {
  static final _fmt = DateFormat('MM-dd HH:mm:ss');

  String _filterAgentId = 'all';
  String? _selectedRunId;
  String _logView = 'trace';
  String _persistedLogs = '';
  List<RunLogChunk> _persistedEntries = const [];
  bool _loadingLogs = false;
  String? _logError;
  String? _busyId;
  String? _error;
  int _logToken = 0;

  @override
  void initState() {
    super.initState();
    final ws = ref.read(workspaceProvider);
    if (ws.runs.isNotEmpty) {
      _selectedRunId = ws.runs.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogs(ws.runs.first));
    }
  }

  Future<void> _loadLogs(AgentRun run) async {
    final token = ++_logToken;
    setState(() {
      _loadingLogs = true;
      _logError = null;
    });
    try {
      final details =
          await ref.read(workspaceProvider.notifier).fetchRunLogDetails(run.id);
      if (!mounted || token != _logToken) return;
      setState(() {
        _persistedLogs = details.logs;
        _persistedEntries = details.entries;
        _loadingLogs = false;
      });
    } catch (e) {
      if (!mounted || token != _logToken) return;
      setState(() {
        _logError = e.toString();
        _loadingLogs = false;
      });
    }
  }

  List<RunLogChunk> _mergeEntries(List<RunLogChunk> base, List<RunLogChunk> live) {
    if (live.isEmpty) return base;
    final merged = [...base];
    final seqIndex = <int, int>{};
    for (var i = 0; i < merged.length; i++) {
      if (merged[i].seq > 0) seqIndex[merged[i].seq] = i;
    }
    String keyOf(RunLogChunk c) =>
        '${c.timestamp}|${c.kind}|${c.stream}|${c.text}|${c.meta?['tool_call_id'] ?? ''}|${c.meta?['status'] ?? ''}';
    final seen = merged.map(keyOf).toSet();
    for (final entry in live) {
      if (entry.seq > 0) {
        final idx = seqIndex[entry.seq];
        if (idx != null) {
          merged[idx] = entry;
          continue;
        }
        seqIndex[entry.seq] = merged.length;
        merged.add(entry);
        continue;
      }
      final key = keyOf(entry);
      if (seen.contains(key)) continue;
      seen.add(key);
      merged.add(entry);
    }
    return merged;
  }

  String _formatRaw(RunLogChunk e) {
    final ts = e.timestamp?.toIso8601String() ?? '';
    final kind = e.kind;
    var text = e.text;
    if (kind == 'thought') {
      text = '[thought] $text';
    } else if (kind == 'tool') {
      final status = e.meta?['status']?.toString() ?? '';
      text = '[tool] ${text.isEmpty ? 'tool call' : text}${status.isNotEmpty ? ' ($status)' : ''}';
    } else if (kind == 'plan') {
      text = '[plan] $text';
    }
    return '[$ts][${e.stream}] $text';
  }

  Future<void> _cancelRun(AgentRun run) async {
    setState(() => _busyId = run.id);
    try {
      await ref.read(workspaceProvider.notifier).cancelRun(run.id);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _deleteRun(AgentRun run) async {
    final s = ref.read(stringsProvider);
    if (run.status == 'running') return;
    final ok = await showAppConfirm(
      context,
      title: s.t('runDelete'),
      message: s.t('runDeleteConfirm'),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = run.id);
    try {
      await ref.read(workspaceProvider.notifier).deleteRun(run.id);
      if (mounted && _selectedRunId == run.id) {
        setState(() => _selectedRunId = null);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _clearHistory(List<AgentRun> runs) async {
    final s = ref.read(stringsProvider);
    final clearable = runs.where((r) => r.status != 'running').length;
    if (clearable == 0) return;
    final ok = await showAppConfirm(
      context,
      title: s.t('runClearHistory'),
      message: s.t('runClearHistoryConfirm'),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = '__clear__');
    try {
      await ref.read(workspaceProvider.notifier).clearRuns(
            agentId: _filterAgentId == 'all' ? null : _filterAgentId,
          );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _dispatch(String agentId) async {
    setState(() => _busyId = agentId);
    try {
      await ref.read(workspaceProvider.notifier).dispatchAgent(agentId);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _statusBadge(BuildContext context, S s, ArborColors c, String status) {
    final (color, icon, labelKey) = switch (status) {
      'running' => (c.accent, Icons.play_circle_outline_rounded, 'runLogStatusInProgress'),
      'succeeded' || 'completed' => (c.emerald, Icons.check_circle_outline_rounded, 'runLogStatusCompleted'),
      'failed' => (c.rose, Icons.cancel_outlined, 'runLogStatusFailed'),
      'canceled' => (c.amber, Icons.block_rounded, 'runLogStatusCanceled'),
      _ => (c.textMuted, Icons.access_time_rounded, 'runLogStatusPending'),
    };
    return PillBadge(
      text: s.t(labelKey),
      color: color.withValues(alpha: 0.14),
      textColor: color,
    );
  }

  Widget _buildLogPanel(
    BuildContext context,
    S s,
    ArborColors c,
    WorkspaceState ws,
    AgentRun? selectedRun, {
    bool mobile = false,
  }) {
    final live = selectedRun != null
        ? (ws.liveLogs[selectedRun.id] ?? const <RunLogChunk>[])
        : const <RunLogChunk>[];
    final entries = selectedRun == null
        ? const <RunLogChunk>[]
        : _mergeEntries(
            _persistedEntries,
            selectedRun.status == 'running' ? live : const <RunLogChunk>[],
          );
    final raw = selectedRun != null && selectedRun.status == 'running' && entries.isNotEmpty
        ? entries.map(_formatRaw).join('\n')
        : (_persistedLogs.isNotEmpty
            ? _persistedLogs
            : entries.map(_formatRaw).join('\n'));
    final agent = selectedRun == null
        ? null
        : ws.agents
            .where((a) => a.id == selectedRun.agentId)
            .cast<Agent?>()
            .firstWhere((a) => true, orElse: () => null);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B0C),
        borderRadius: BorderRadius.circular(mobile ? 0 : AppRadius.xxl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
            ),
            child: Row(
              children: [
                if (!mobile) ...[
                  const Icon(Icons.terminal_rounded, size: 14, color: Color(0xFF34D399)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      selectedRun == null
                          ? s.t('runLogNoOutput')
                          : '${selectedRun.agentName.isNotEmpty ? selectedRun.agentName : selectedRun.agentId} · ${runtimeLabel(selectedRun.agentRuntimeType.isNotEmpty ? selectedRun.agentRuntimeType : (agent?.agentRuntimeType ?? ''), s.isZh)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFD1D5DB)),
                    ),
                  ),
                ],
                if (selectedRun != null) ...[
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2937),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      children: [
                        _logTab('trace', s.t('runLogTrace'), Icons.account_tree_outlined),
                        _logTab('raw', s.t('runLogRaw'), Icons.terminal_rounded),
                      ],
                    ),
                  ),
                  if (selectedRun.exitCode != null && selectedRun.status != 'running') ...[
                    const SizedBox(width: 8),
                    Text(
                      'exit ${selectedRun.exitCode}',
                      style: const TextStyle(fontSize: 10.5, color: Color(0xFF9CA3AF)),
                    ),
                  ],
                ],
              ],
            ),
          ),
          if (_logError != null && _logError!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_logError!, style: TextStyle(fontSize: 11, color: c.rose)),
            ),
          Expanded(
            child: _loadingLogs && entries.isEmpty && _persistedLogs.isEmpty
                ? const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : selectedRun == null
                    ? const SizedBox.shrink()
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: _logView == 'raw'
                            ? SelectableText(
                                raw.isEmpty ? s.t('runLogNoOutput') : raw,
                                style: const TextStyle(
                                  fontFamily: ArborFonts.mono,
                                  fontFamilyFallback: ArborFonts.monoFallback,
                                  fontSize: 11,
                                  height: 1.5,
                                  color: Color(0xFFE5E7EB),
                                ),
                              )
                            : RunLogTimeline(
                                chunks: entries,
                                strings: s,
                                dark: true,
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _logTab(String value, String label, IconData icon) {
    final active = _logView == value;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => _logView = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF374151) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: active ? Colors.white : const Color(0xFF9CA3AF)),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: active ? Colors.white : const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMobileLogs(AgentRun run) {
    _selectedRunId = run.id;
    _loadLogs(run);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.78,
        child: SafeArea(
          top: false,
          child: Consumer(
            builder: (ctx, ref, _) {
              final s = ref.watch(stringsProvider);
              final c = ArborColors.of(ctx);
              final ws = ref.watch(workspaceProvider);
              final current = ws.runs
                  .where((r) => r.id == run.id)
                  .cast<AgentRun?>()
                  .firstWhere((r) => true, orElse: () => run);
              return _buildLogPanel(ctx, s, c, ws, current, mobile: true);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRunFilterBar(
    BuildContext context,
    S s,
    WorkspaceState ws,
    WorkspaceNotifier notifier,
    ArborColors c,
    List<AgentRun> filteredRuns,
    int clearableCount,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 16.0;
    final titleBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.leadingMenuButton != null) ...[
          widget.leadingMenuButton!,
          const SizedBox(width: 6),
        ],
        Icon(Icons.terminal_rounded, size: 16, color: c.textMuted),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            s.t('runHistoryTitle'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: c.controlBg,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            '${ws.runs.length}',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
        ),
      ],
    );
    final controls = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppSelect<String>(
          value: _filterAgentId,
          dense: true,
          width: 150,
          options: [
            AppSelectOption(value: 'all', label: s.t('allMembersFilter')),
            for (final a in ws.agents) AppSelectOption(value: a.id, label: a.name),
          ],
          onChanged: (v) {
            setState(() {
              _filterAgentId = v;
              _selectedRunId = null;
            });
          },
        ),
        AppButton(
          label: s.t('runClearHistory'),
          icon: Icons.delete_sweep_outlined,
          tone: AppButtonTone.danger,
          compact: true,
          onPressed: clearableCount == 0 || _busyId == '__clear__'
              ? null
              : () => _clearHistory(filteredRuns),
        ),
        AppButton(
          label: s.refresh,
          icon: Icons.refresh_rounded,
          tone: AppButtonTone.secondary,
          compact: true,
          onPressed: () => notifier.refreshAll(),
        ),
      ],
    );

    return Container(
      margin: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 0),
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth < 640 ? 12 : 16,
        vertical: screenWidth < 640 ? 12 : 14,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleBlock,
                const SizedBox(height: 10),
                controls,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              controls,
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);
    final filteredRuns = _filterAgentId == 'all'
        ? ws.runs
        : ws.runs.where((r) => r.agentId == _filterAgentId).toList();
    final selectedRun = filteredRuns
        .where((r) => r.id == _selectedRunId)
        .cast<AgentRun?>()
        .firstWhere((r) => true, orElse: () => null);
    final localAgents = ws.agents.where((a) => a.isLocalRuntime).toList();
    final clearableCount = filteredRuns.where((r) => r.status != 'running').length;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 16.0;

    return Container(
      color: c.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRunFilterBar(
            context,
            s,
            ws,
            notifier,
            c,
            filteredRuns,
            clearableCount,
          ),
          if (localAgents.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 0),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadius.xxl),
                    ),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.memory_rounded, size: 14, color: c.textSecondary),
                            const SizedBox(width: 5),
                            Text(
                              s.t('quickWake'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        for (final a in localAgents)
                          Container(
                            decoration: BoxDecoration(
                              color: c.controlBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: _busyId == a.id ? null : () => _dispatch(a.id),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.play_arrow_rounded, size: 12, color: c.textSecondary),
                                        const SizedBox(width: 3),
                                        Text(
                                          a.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: c.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '· ${runtimeLabel(a.agentRuntimeType, s.isZh)}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: c.textMuted,
                                          ),
                                        ),
                                        if (a.pendingCount > 0) ...[
                                          const SizedBox(width: 4),
                                          PillBadge(
                                            text: '${a.pendingCount}',
                                            color: c.amber,
                                            textColor: Colors.white,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                if (widget.onOpenTerminal != null)
                                  Container(
                                    decoration: BoxDecoration(
                                      border: Border(left: BorderSide(color: c.border)),
                                    ),
                                    child: InkWell(
                                      onTap: () => widget.onOpenTerminal!(a.id),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 7,
                                        ),
                                        child: Icon(
                                          Icons.terminal_rounded,
                                          size: 14,
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_error != null && _error!.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 0),
                    child: ErrorBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final list = Column(
                        children: [
                          Expanded(
                            child: filteredRuns.isEmpty
                                ? EmptyState(
                                    icon: Icons.terminal_rounded,
                                    message: s.t('noRuns'),
                                  )
                                : ListView.separated(
                                    padding: wide
                                        ? EdgeInsets.fromLTRB(horizontalPad, 12, 8, 20)
                                        : EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 20),
                                    itemCount: filteredRuns.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                                    itemBuilder: (_, index) {
                                      final run = filteredRuns[index];
                                      final active = wide && run.id == _selectedRunId;
                                      final agent = ws.agents
                                          .where((a) => a.id == run.agentId)
                                          .cast<Agent?>()
                                          .firstWhere((a) => true, orElse: () => null);
                                      return AppCard(
                                        color: active
                                            ? c.accentSoft.withValues(alpha: 0.7)
                                            : c.surface,
                                        radius: AppRadius.xxl,
                                        padding: const EdgeInsets.all(16),
                                        onTap: () {
                                          setState(() => _selectedRunId = run.id);
                                          if (wide) {
                                            _loadLogs(run);
                                          } else {
                                            _openMobileLogs(run);
                                          }
                                        },
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.account_tree_outlined,
                                                        size: 13,
                                                        color: c.textMuted,
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Flexible(
                                                        child: Text(
                                                          run.agentName.isNotEmpty
                                                              ? run.agentName
                                                              : run.agentId,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w700,
                                                            color: c.textPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      PillBadge(
                                                        text: runtimeLabel(
                                                          run.agentRuntimeType.isNotEmpty
                                                              ? run.agentRuntimeType
                                                              : (agent?.agentRuntimeType ?? ''),
                                                          s.isZh,
                                                        ),
                                                        color: c.controlBg,
                                                        textColor: c.textSecondary,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                _statusBadge(context, s, c, run.status),
                                                AppIconButton(
                                                  icon: Icons.delete_outline_rounded,
                                                  tooltip: run.status == 'running'
                                                      ? s.t('runDeleteRunning')
                                                      : s.t('runDelete'),
                                                  size: 26,
                                                  iconSize: 14,
                                                  color: c.textMuted,
                                                  onTap: run.status == 'running' || _busyId == run.id
                                                      ? null
                                                      : () => _deleteRun(run),
                                                ),
                                              ],
                                            ),
                                            if (run.createdAt != null) ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                _fmt.format(run.createdAt!),
                                                style: TextStyle(fontSize: 10.5, color: c.textMuted),
                                              ),
                                            ],
                                            if (run.errorMessage.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                run.errorMessage,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 11, color: c.rose),
                                              ),
                                            ] else if (run.summary.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                run.summary,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 11, color: c.textSecondary),
                                              ),
                                            ],
                                            if (run.status == 'running' || run.status == 'queued') ...[
                                              const SizedBox(height: 8),
                                              Align(
                                                alignment: Alignment.centerRight,
                                                child: AppButton(
                                                  label: s.t('runCancel'),
                                                  icon: Icons.stop_rounded,
                                                  tone: AppButtonTone.danger,
                                                  compact: true,
                                                  onPressed: _busyId == run.id
                                                      ? null
                                                      : () => _cancelRun(run),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          if (ws.runsHasMore)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPad,
                                0,
                                wide ? 8 : horizontalPad,
                                12,
                              ),
                              child: AppButton(
                                label: ws.loadingMoreRuns
                                    ? s.t('runLoadingMore')
                                    : s.t('runLoadMore'),
                                icon: Icons.expand_more_rounded,
                                tone: AppButtonTone.secondary,
                                expanded: true,
                                loading: ws.loadingMoreRuns,
                                onPressed: ws.loadingMoreRuns ? null : notifier.loadMoreRuns,
                              ),
                            ),
                        ],
                      );
                      if (!wide) return list;
                      return Row(
                        children: [
                          SizedBox(width: 380, child: list),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(0, 12, horizontalPad, 20),
                              child: _buildLogPanel(context, s, c, ws, selectedRun),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';

const int _maxDiffLines = 5000;

class FileDiffPanel extends ConsumerStatefulWidget {
  const FileDiffPanel({super.key, this.requestedAgentId});

  final String? requestedAgentId;

  @override
  ConsumerState<FileDiffPanel> createState() => _FileDiffPanelState();
}

class _FileDiffPanelState extends ConsumerState<FileDiffPanel> {
  String? _selectedAgentId;
  AgentDiffSummary? _summary;
  String _selectedPath = '';
  AgentFileDiff? _fileDiff;
  bool _loadingSummary = false;
  bool _loadingFile = false;
  String? _error;
  int _reloadToken = 0;

  List<Agent> _workspaceAgents(List<Agent> agents) =>
      agents.where((a) => a.workingDir.trim().isNotEmpty).toList();

  String? _effectiveAgentId(List<Agent> agents) {
    final wsAgents = _workspaceAgents(agents);
    if (wsAgents.isEmpty) return null;
    final requested = widget.requestedAgentId;
    if (requested != null && wsAgents.any((a) => a.id == requested)) {
      return requested;
    }
    if (_selectedAgentId != null && wsAgents.any((a) => a.id == _selectedAgentId)) {
      return _selectedAgentId;
    }
    return wsAgents.first.id;
  }

  Future<void> _loadSummary(String teamId, String agentId) async {
    final api = ref.read(arborApiProvider);
    if (api == null) return;
    setState(() {
      _loadingSummary = true;
      _error = null;
      _summary = null;
      _selectedPath = '';
      _fileDiff = null;
    });
    try {
      final summary = await api.getAgentDiff(teamId, agentId);
      if (!mounted) return;
      final keep = summary.files.any((f) => f.path == _selectedPath);
      final path = keep ? _selectedPath : (summary.files.isNotEmpty ? summary.files.first.path : '');
      setState(() {
        _summary = summary;
        _selectedPath = path;
        _loadingSummary = false;
      });
      if (path.isNotEmpty) await _loadFile(teamId, agentId, path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loadingSummary = false;
      });
    }
  }

  Future<void> _loadFile(String teamId, String agentId, String path) async {
    final api = ref.read(arborApiProvider);
    if (api == null) return;
    setState(() {
      _loadingFile = true;
      _fileDiff = null;
    });
    try {
      final diff = await api.getAgentFileDiff(teamId, agentId, path);
      if (!mounted) return;
      setState(() {
        _fileDiff = diff;
        _loadingFile = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loadingFile = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final c = ArborColors.of(context);
    final teamId = ws.selectedTeamId;
    final agents = ws.agents;
    final wsAgents = _workspaceAgents(agents);
    final effectiveId = _effectiveAgentId(agents);

    if (teamId != null && effectiveId != null && _selectedAgentId != effectiveId) {
      _selectedAgentId = effectiveId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadSummary(teamId, effectiveId);
      });
    }

    if (wsAgents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.difference_outlined, size: 30, color: c.textMuted.withValues(alpha: 0.6)),
              const SizedBox(height: 10),
              Text(
                s.t('diffNoWorkspaceAgents'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: c.textMuted),
              ),
              const SizedBox(height: 4),
              Text(
                s.t('diffNoWorkspaceAgentsHint'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: c.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final summary = _summary;
    final selectedFile = summary?.files
        .where((f) => f.path == _selectedPath)
        .cast<FileDiffFile?>()
        .firstWhere((f) => true, orElse: () => null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppSelect<String>(
                      value: effectiveId ?? '',
                      options: [
                        for (final agent in wsAgents)
                          AppSelectOption(value: agent.id, label: agent.name),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedAgentId = value;
                          _summary = null;
                          _selectedPath = '';
                          _fileDiff = null;
                        });
                        if (teamId != null) _loadSummary(teamId, value);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  AppIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: s.t('diffRefresh'),
                    onTap: teamId == null || effectiveId == null
                        ? null
                        : () {
                            setState(() => _reloadToken++);
                            _loadSummary(teamId, effectiveId);
                          },
                  ),
                ],
              ),
              if (summary != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (summary.branch.isNotEmpty)
                      _badge(c, summary.branch, Icons.account_tree_outlined, c.textSecondary, c.controlBg),
                    if (summary.worktreeEnabled)
                      _badge(
                        c,
                        s.t('diffWorktree'),
                        Icons.folder_outlined,
                        c.accentSoftText,
                        c.accentSoft,
                      ),
                    if (summary.baseRef.isNotEmpty)
                      _badge(c, summary.baseRef, Icons.commit_rounded, c.textSecondary, c.controlBg),
                    if (summary.commitsAhead > 0)
                      _badge(
                        c,
                        '${summary.commitsAhead} ${s.t('diffCommitsAhead')}',
                        Icons.commit_rounded,
                        c.accentSoftText,
                        c.accentSoft,
                      ),
                  ],
                ),
                if (summary.workspacePath.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    summary.workspacePath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textMuted),
                  ),
                ],
              ],
            ],
          ),
        ),
        if (_error != null && _error!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
            child: ErrorBanner(
              message: _error!,
              onRetry: teamId != null && effectiveId != null
                  ? () => _loadSummary(teamId, effectiveId)
                  : null,
            ),
          ),
        if (_loadingSummary)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(height: 8),
                  Text(s.t('diffLoading'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                ],
              ),
            ),
          )
        else if (summary == null)
          Expanded(
            child: Center(
              child: Text(
                _error ?? s.t('diffLoadFailed'),
                style: TextStyle(fontSize: 11.5, color: c.textMuted),
              ),
            ),
          )
        else if (summary.files.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 28, color: c.textMuted.withValues(alpha: 0.6)),
                    const SizedBox(height: 8),
                    Text(s.t('diffNoChanges'), style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      s.t('diffNoChangesHint'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: c.controlBg.withValues(alpha: 0.5),
              border: Border(top: BorderSide(color: c.border), bottom: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${summary.files.length} ${s.t('diffFilesCount')}',
                    style: TextStyle(fontSize: 10.5, color: c.textMuted),
                  ),
                ),
                Text('+${summary.additions}', style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.emerald)),
                const SizedBox(width: 6),
                Text('-${summary.deletions}', style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.rose)),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 170),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
              itemCount: summary.files.length,
              itemBuilder: (_, index) {
                final file = summary.files[index];
                final active = file.path == _selectedPath;
                return Material(
                  color: active ? c.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () {
                      setState(() => _selectedPath = file.path);
                      if (teamId != null && effectiveId != null) {
                        _loadFile(teamId, effectiveId, file.path);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _statusColor(c, file.status).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _statusLabel(s, file.status),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: _statusColor(c, file.status),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              file.path,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontFamily: ArborFonts.mono,
                                fontFamilyFallback: ArborFonts.monoFallback,
                                color: active ? c.accentSoftText : c.textSecondary,
                              ),
                            ),
                          ),
                          Text('+${file.additions}', style: TextStyle(fontSize: 9.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.emerald)),
                          const SizedBox(width: 3),
                          Text('-${file.deletions}', style: TextStyle(fontSize: 9.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.rose)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (summary.truncated)
            Container(
              width: double.infinity,
              color: c.amber.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                s.t('diffFileListTruncated'),
                style: TextStyle(fontSize: 10.5, color: c.amber),
              ),
            ),
          Expanded(child: _buildFileDiff(context, s, c, selectedFile)),
        ],
      ],
    );
  }

  Widget _buildFileDiff(
    BuildContext context,
    dynamic s,
    ArborColors c,
    FileDiffFile? selectedFile,
  ) {
    if (_loadingFile) {
      return Center(child: Text(s.t('diffLoadingFile'), style: TextStyle(fontSize: 11.5, color: c.textMuted)));
    }
    final diff = _fileDiff;
    if (diff == null) {
      return Center(
        child: Text(s.t('diffSelectFile'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
      );
    }
    if (diff.binary) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(s.t('diffBinaryFile'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
        ),
      );
    }
    if (diff.patch.trim().isEmpty) {
      return Center(
        child: Text(s.t('diffNoPatch'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
      );
    }
    final lines = diff.patch.split('\n');
    final visible = lines.length > _maxDiffLines ? lines.sublist(0, _maxDiffLines) : lines;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectedFile != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selectedFile.path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textSecondary),
                  ),
                ),
                Text('+${diff.additions}', style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.emerald)),
                const SizedBox(width: 4),
                Text('-${diff.deletions}', style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.rose)),
              ],
            ),
          ),
        if (diff.truncated)
          Container(
            color: c.amber.withValues(alpha: 0.12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(s.t('diffTruncated'), style: TextStyle(fontSize: 10.5, color: c.amber)),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in visible)
                    Container(
                      color: _lineBg(line, c, dark),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                      child: Text(
                        line.isEmpty ? ' ' : line,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.55,
                          fontFamily: ArborFonts.mono,
                          fontFamilyFallback: ArborFonts.monoFallback,
                          color: _lineFg(line, c),
                        ),
                      ),
                    ),
                  if (lines.length > _maxDiffLines)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        '… ${lines.length - _maxDiffLines} more lines',
                        style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: c.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _lineBg(String line, ArborColors c, bool dark) {
    if (line.startsWith('+') && !line.startsWith('+++')) {
      return c.emerald.withValues(alpha: dark ? 0.14 : 0.12);
    }
    if (line.startsWith('-') && !line.startsWith('---')) {
      return c.rose.withValues(alpha: dark ? 0.14 : 0.12);
    }
    if (line.startsWith('@@')) return c.accentSoft;
    return Colors.transparent;
  }

  Color _lineFg(String line, ArborColors c) {
    if (line.startsWith('+++') || line.startsWith('---')) return c.textMuted;
    if (line.startsWith('@@')) return c.accentSoftText;
    if (line.startsWith('+')) return c.emerald;
    if (line.startsWith('-')) return c.rose;
    if (line.startsWith('diff --git') ||
        line.startsWith('index ') ||
        line.startsWith('new file') ||
        line.startsWith('deleted file')) {
      return c.textMuted;
    }
    return c.textSecondary;
  }

  Widget _badge(ArborColors c, String text, IconData icon, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: fg),
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  String _statusLabel(dynamic s, String status) {
    return switch (status) {
      'modified' => s.t('diffStatusModified'),
      'added' => s.t('diffStatusAdded'),
      'deleted' => s.t('diffStatusDeleted'),
      'renamed' => s.t('diffStatusRenamed'),
      'copied' => s.t('diffStatusCopied'),
      'untracked' => s.t('diffStatusUntracked'),
      'conflicted' => s.t('diffStatusConflicted'),
      'type_changed' => s.t('diffStatusTypeChanged'),
      _ => status,
    };
  }

  Color _statusColor(ArborColors c, String status) {
    return switch (status) {
      'added' || 'untracked' => c.emerald,
      'deleted' || 'conflicted' => c.rose,
      'modified' || 'renamed' || 'copied' => c.amber,
      _ => c.textSecondary,
    };
  }
}

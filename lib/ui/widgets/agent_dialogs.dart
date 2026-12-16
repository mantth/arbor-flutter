import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'app_components.dart';
import 'role_icon.dart';

Future<void> showAgentFormDialog(
  BuildContext context, {
  Agent? editing,
}) {
  return showAppModal<void>(
    context,
    builder: (ctx, isSheet) => _AgentFormDialog(editing: editing),
  );
}

class _AgentFormDialog extends ConsumerStatefulWidget {
  const _AgentFormDialog({this.editing});
  final Agent? editing;

  @override
  ConsumerState<_AgentFormDialog> createState() => _AgentFormDialogState();
}

class _AgentFormDialogState extends ConsumerState<_AgentFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _descCtrl;
  String _rolePreset = 'developer';
  String _customRole = '';
  String _projectKey = '';
  String _approvalMode = 'auto';
  String _approverScope = 'human_or_agent';
  Set<String> _permissions = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.editing;
    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _roleCtrl = TextEditingController(text: a?.role ?? 'developer');
    _descCtrl = TextEditingController(text: a?.description ?? '');
    _projectKey = a?.project ?? '';
    _approvalMode = a?.approvalMode ?? 'auto';
    _approverScope = a?.approverScope ?? 'human_or_agent';
    _permissions = {...(a?.permissions ?? const <String>[])};
    if (a != null) {
      if (kRolePresetPermissions.containsKey(a.role)) {
        _rolePreset = a.role;
      } else {
        _rolePreset = '__custom__';
        _customRole = a.role;
      }
      if (_permissions.isEmpty && kRolePresetPermissions.containsKey(a.role)) {
        _permissions = {...kRolePresetPermissions[a.role]!};
      }
    } else {
      _permissions = {...kRolePresetPermissions['developer']!};
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    final name = _nameCtrl.text.trim();
    final role = _rolePreset == '__custom__' ? _customRole.trim() : _rolePreset;
    if (name.isEmpty || role.isEmpty) {
      setState(() => _error = s.t('agentNameLabel'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      Agent? saved;
      if (widget.editing != null) {
        await notifier.updateAgent(
          widget.editing!.id,
          name: name,
          role: role,
          project: _projectKey,
          description: _descCtrl.text.trim(),
        );
        await notifier.patchAgent(widget.editing!.id, {
          'permissions': _permissions.toList(),
          'approval_mode': _approvalMode,
          'approver_scope': _approverScope,
        });
      } else {
        saved = await notifier.createAgent(
          name: name,
          role: role,
          project: _projectKey,
          description: _descCtrl.text.trim(),
          permissions: _permissions.toList(),
          approvalMode: _approvalMode,
          approverScope: _approverScope,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      if (saved != null && saved.token.isNotEmpty) {
        _showTokenDialog(context, saved);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString();
        });
      }
    }
  }

  void _showTokenDialog(BuildContext context, Agent agent) {
    final s = ref.read(stringsProvider);
    showAppModal<void>(
      context,
      builder: (ctx, isSheet) {
        final c = ArborColors.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppModalHeader(
              title: s.t('agentTokenTitle'),
              icon: Icons.key_rounded,
              onClose: () => Navigator.of(ctx).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.controlBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: SelectableText(
                      agent.token,
                      style: const TextStyle(fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        label: s.t('copy'),
                        icon: Icons.copy_rounded,
                        compact: true,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: agent.token));
                        },
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: s.close,
                        compact: true,
                        tone: AppButtonTone.secondary,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final c = ArborColors.of(context);
    final roleNames = <String>{
      ...kRolePresetPermissions.keys,
      ...ws.roles.map((r) => r.name),
    }.toList();
    final roleOptions = [
      for (final r in roleNames)
        AppSelectOption(value: r, label: r),
      const AppSelectOption(value: '__custom__', label: 'Custom'),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppModalHeader(
          title: widget.editing != null ? s.editAgent : s.newAgent,
          icon: Icons.smart_toy_outlined,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  autofocus: true,
                  decoration: InputDecoration(hintText: s.t('agentNamePlaceholder')),
                ),
                const SizedBox(height: 10),
                AppSelect<String>(
                  value: roleOptions.any((o) => o.value == _rolePreset)
                      ? _rolePreset
                      : '__custom__',
                  options: roleOptions,
                  onChanged: (v) => setState(() {
                    _rolePreset = v;
                    if (v != '__custom__' && kRolePresetPermissions.containsKey(v)) {
                      _permissions = {...kRolePresetPermissions[v]!};
                    }
                  }),
                ),
                if (_rolePreset == '__custom__') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _roleCtrl,
                    decoration: InputDecoration(
                      hintText: s.t('customRoleInputPlaceholder'),
                    ),
                    onChanged: (v) => _customRole = v,
                  ),
                ],
                const SizedBox(height: 10),
                if (ws.projects.isNotEmpty)
                  AppSelect<String>(
                    value: ws.projects.any((p) => p.key == _projectKey) ? _projectKey : '',
                    options: [
                      AppSelectOption(value: '', label: s.t('noneOption')),
                      for (final p in ws.projects)
                        AppSelectOption(value: p.key, label: p.name),
                    ],
                    onChanged: (v) => setState(() => _projectKey = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: s.t('agentDescPlaceholder')),
                ),
                const SizedBox(height: 12),
                Text(
                  s.t('approvalModeLabel'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _chip(
                      context,
                      s.t('modeAutoOption'),
                      _approvalMode == 'auto',
                      () => setState(() => _approvalMode = 'auto'),
                    ),
                    _chip(
                      context,
                      s.t('modeRequireOption'),
                      _approvalMode == 'require_approval',
                      () => setState(() => _approvalMode = 'require_approval'),
                    ),
                  ],
                ),
                if (_approvalMode == 'require_approval') ...[
                  const SizedBox(height: 8),
                  Text(
                    s.t('approverScopeLabel'),
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  AppSelect<String>(
                    value: _approverScope,
                    options: [
                      for (final scope in kApproverScopes)
                        AppSelectOption(value: scope, label: s.t('scope_${scope}_label')),
                    ],
                    onChanged: (v) => setState(() => _approverScope = v),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  s.t('permissionsLabel'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final perm in kAllPermissions)
                      _chip(
                        context,
                        permissionLabel(perm.key, s.isZh),
                        _permissions.contains(perm.key),
                        () => setState(() {
                          if (_permissions.contains(perm.key)) {
                            _permissions.remove(perm.key);
                          } else {
                            _permissions.add(perm.key);
                          }
                        }),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  ErrorBanner(message: _error!),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: s.cancel,
                      tone: AppButtonTone.ghost,
                      compact: true,
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    AppButton(
                      label: widget.editing != null ? s.save : s.t('createAndGetToken'),
                      compact: true,
                      loading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(BuildContext context, String label, bool selected, VoidCallback onTap) {
    final c = ArborColors.of(context);
    return Material(
      color: selected ? c.accentSoft : c.controlBg,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: Text(
            selected ? '✓ $label' : '+ $label',
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? c.accentSoftText : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAgentRuntimeDialog(BuildContext context, Agent agent) {
  return showAppModal<void>(
    context,
    builder: (ctx, isSheet) => _AgentRuntimeDialog(agent: agent),
  );
}

class _AgentRuntimeDialog extends ConsumerStatefulWidget {
  const _AgentRuntimeDialog({required this.agent});
  final Agent agent;

  @override
  ConsumerState<_AgentRuntimeDialog> createState() => _AgentRuntimeDialogState();
}

class _AgentRuntimeDialogState extends ConsumerState<_AgentRuntimeDialog> {
  late final TextEditingController _binaryCtrl;
  late final TextEditingController _terminalCtrl;
  late final TextEditingController _dirCtrl;
  late final TextEditingController _argsCtrl;
  late final TextEditingController _envCtrl;
  late final TextEditingController _hopsCtrl;
  late String _runtime;
  late bool _autoDispatch;
  late bool _worktree;
  List<DetectedRuntime> _runtimes = const [];
  DetectedRuntime? _testResult;
  bool _detecting = false;
  bool _testing = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.agent;
    _runtime = kRuntimeTypes.contains(a.agentRuntimeType) ? a.agentRuntimeType : 'external';
    _binaryCtrl = TextEditingController(text: a.binaryPath);
    _terminalCtrl = TextEditingController(text: a.terminalCommand);
    _dirCtrl = TextEditingController(text: a.workingDir);
    _argsCtrl = TextEditingController(text: a.extraArgs.join(' '));
    _envCtrl = TextEditingController(
      text: a.envOverrides.entries.map((e) => '${e.key}=${e.value}').join('\n'),
    );
    _hopsCtrl = TextEditingController(text: '${a.maxHops}');
    _autoDispatch = a.autoDispatch;
    _worktree = a.worktreeEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) => _detect());
  }

  @override
  void dispose() {
    _binaryCtrl.dispose();
    _terminalCtrl.dispose();
    _dirCtrl.dispose();
    _argsCtrl.dispose();
    _envCtrl.dispose();
    _hopsCtrl.dispose();
    super.dispose();
  }

  Future<void> _detect() async {
    final api = ref.read(arborApiProvider);
    if (api == null) return;
    setState(() => _detecting = true);
    try {
      final list = await api.listLocalRuntimes();
      if (!mounted) return;
      setState(() {
        _runtimes = list;
        _detecting = false;
      });
    } catch (_) {
      if (mounted) setState(() => _detecting = false);
    }
  }

  Future<void> _test() async {
    final api = ref.read(arborApiProvider);
    if (api == null || _runtime == 'external') return;
    setState(() {
      _testing = true;
      _testResult = null;
      _error = null;
    });
    try {
      final result = await api.testLocalRuntime(
        runtimeType: _runtime,
        binaryPath: _binaryCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _testResult = result;
        _testing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _testing = false;
      });
    }
  }

  Future<void> _save() async {
    final env = <String, String>{};
    for (final line in _envCtrl.text.split('\n')) {
      final idx = line.indexOf('=');
      if (idx > 0) {
        env[line.substring(0, idx).trim()] = line.substring(idx + 1).trim();
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(workspaceProvider.notifier).patchAgent(
        widget.agent.id,
        {
          'runtime_type': _runtime,
          'binary_path': _binaryCtrl.text.trim(),
          'terminal_command': _terminalCtrl.text.trim(),
          'working_dir': _dirCtrl.text.trim(),
          'auto_dispatch': _runtime != 'external' && _autoDispatch,
          'worktree_enabled': _worktree,
          'extra_args': _argsCtrl.text
              .trim()
              .split(RegExp(r'\s+'))
              .where((e) => e.isNotEmpty)
              .toList(),
          'env_overrides': env,
          'max_hops': int.tryParse(_hopsCtrl.text.trim()) ?? 6,
        },
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppModalHeader(
          title: '${s.t('localRuntimeTitle')} · ${widget.agent.name}',
          icon: Icons.memory_rounded,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('detectedRuntimes'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    AppButton(
                      label: s.t('rescan'),
                      icon: Icons.refresh_rounded,
                      tone: AppButtonTone.ghost,
                      compact: true,
                      loading: _detecting,
                      onPressed: _detecting ? null : _detect,
                    ),
                  ],
                ),
                if (_runtimes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final rt in _runtimes)
                        AppCard(
                          color: _runtime == rt.type ? c.accentSoft : c.controlBg,
                          radius: AppRadius.lg,
                          padding: const EdgeInsets.all(9),
                          onTap: () => setState(() {
                            _runtime = rt.type;
                            if (rt.binaryPath.isNotEmpty && _binaryCtrl.text.isEmpty) {
                              _binaryCtrl.text = rt.binaryPath;
                            }
                          }),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    rt.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    rt.available
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.cancel_outlined,
                                    size: 13,
                                    color: rt.available ? c.emerald : c.textMuted,
                                  ),
                                ],
                              ),
                              Text(
                                rt.available
                                    ? (rt.version.isNotEmpty ? rt.version : (rt.binaryPath.isNotEmpty ? rt.binaryPath : 'ready'))
                                    : s.t('notFound'),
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
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  s.t('runtimeMode'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                ),
                const SizedBox(height: 6),
                AppSelect<String>(
                  value: _runtime,
                  options: [
                    for (final rt in kRuntimeTypes)
                      AppSelectOption(value: rt, label: runtimeLabel(rt, s.isZh)),
                  ],
                  onChanged: (v) => setState(() => _runtime = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _binaryCtrl,
                  decoration: const InputDecoration(hintText: 'Binary Path'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _terminalCtrl,
                  decoration: const InputDecoration(hintText: 'Terminal Command'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _dirCtrl,
                  style: const TextStyle(fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, fontSize: 12),
                  decoration: InputDecoration(hintText: s.workingDir),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _argsCtrl,
                  decoration: const InputDecoration(hintText: 'Extra Args'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _hopsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: 'Max Hops'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _envCtrl,
                        maxLines: 2,
                        style: const TextStyle(fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, fontSize: 11),
                        decoration: const InputDecoration(hintText: 'ENV=VALUE'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _switchRow(
                  context,
                  'Auto Dispatch',
                  _autoDispatch,
                  _runtime == 'external' ? null : (v) => setState(() => _autoDispatch = v),
                ),
                _switchRow(
                  context,
                  s.t('diffWorktree'),
                  _worktree,
                  (v) => setState(() => _worktree = v),
                ),
                if (_testResult != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_testResult!.available ? '✓' : '✗'} ${_testResult!.label} ${_testResult!.version.isNotEmpty ? _testResult!.version : (_testResult!.error.isNotEmpty ? _testResult!.error : '')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: _testResult!.available ? c.emerald : c.rose,
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  ErrorBanner(message: _error!),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: 'Test',
                tone: AppButtonTone.secondary,
                compact: true,
                loading: _testing,
                onPressed: _testing || _runtime == 'external' ? null : _test,
              ),
              const SizedBox(width: 8),
              AppButton(
                label: s.cancel,
                tone: AppButtonTone.ghost,
                compact: true,
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: s.save,
                compact: true,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _switchRow(
    BuildContext context,
    String label,
    bool value,
    ValueChanged<bool>? onChanged,
  ) {
    final c = ArborColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: onChanged == null ? c.textMuted : c.textPrimary,
            ),
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

Future<void> showAgentAccessDialog(BuildContext context, Agent agent) {
  return showAppModal<void>(
    context,
    builder: (ctx, isSheet) => _AgentAccessDialog(agent: agent),
  );
}

class _AgentAccessDialog extends ConsumerStatefulWidget {
  const _AgentAccessDialog({required this.agent});
  final Agent agent;

  @override
  ConsumerState<_AgentAccessDialog> createState() => _AgentAccessDialogState();
}

class _AgentAccessDialogState extends ConsumerState<_AgentAccessDialog> {
  AgentAccessInfo? _info;
  bool _loading = true;
  String? _error;
  String? _activePluginId;
  bool _syncing = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = ref.read(arborApiProvider);
    final teamId = ref.read(workspaceProvider).selectedTeamId;
    final s = ref.read(stringsProvider);
    if (api == null || teamId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await api.getAgentAccess(teamId, widget.agent.id, s.code);
      if (!mounted) return;
      setState(() {
        _info = info;
        _activePluginId ??= info.plugins.isNotEmpty ? info.plugins.first.id : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    final plugins = _info?.plugins ?? const <AccessPlugin>[];
    final active = plugins.where((p) => p.id == _activePluginId).cast<AccessPlugin?>().firstWhere((p) => true, orElse: () => null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppModalHeader(
          title: '${s.t('connectMcpCli')} · ${widget.agent.name}',
          icon: Icons.link_rounded,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _loading
                ? const SizedBox(height: 160, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                : _error != null
                    ? ErrorBanner(message: _error!, onRetry: _load)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final p in plugins)
                                Material(
                                  color: p.id == _activePluginId ? c.accentSoft : c.controlBg,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(AppRadius.sm),
                                    onTap: () => setState(() => _activePluginId = p.id),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                                      child: Text(
                                        p.label,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: p.id == _activePluginId ? FontWeight.w600 : FontWeight.w400,
                                          color: p.id == _activePluginId ? c.accentSoftText : c.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (active != null) ...[
                            Container(
                              constraints: const BoxConstraints(maxHeight: 260),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: c.controlBg,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  active.content,
                                  style: TextStyle(
                                    fontFamily: ArborFonts.mono,
                                    fontFamilyFallback: ArborFonts.monoFallback,
                                    fontSize: 11,
                                    height: 1.45,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                AppButton(
                                  label: s.t('copy'),
                                  icon: Icons.copy_rounded,
                                  tone: AppButtonTone.secondary,
                                  compact: true,
                                  onPressed: () async {
                                    await Clipboard.setData(ClipboardData(text: active.content));
                                    if (mounted) setState(() => _notice = s.t('copied'));
                                  },
                                ),
                                const SizedBox(width: 8),
                                if (_notice != null)
                                  Text(_notice!, style: TextStyle(fontSize: 11, color: c.emerald)),
                                const Spacer(),
                                if ((_info?.syncTargets ?? const []).isNotEmpty)
                                  AppButton(
                                    label: s.t('syncToIde'),
                                    icon: Icons.sync_rounded,
                                    tone: AppButtonTone.soft,
                                    compact: true,
                                    loading: _syncing,
                                    onPressed: _syncing
                                        ? null
                                        : () async {
                                            final api = ref.read(arborApiProvider);
                                            final teamId = ref.read(workspaceProvider).selectedTeamId;
                                            final target = _info!.syncTargets.first;
                                            if (api == null || teamId == null) return;
                                            setState(() {
                                              _syncing = true;
                                              _notice = null;
                                            });
                                            try {
                                              await api.syncAgentAccess(
                                                teamId,
                                                widget.agent.id,
                                                clientType: target.type,
                                              );
                                              if (mounted) setState(() => _notice = '✓');
                                            } catch (e) {
                                              if (mounted) setState(() => _error = e.toString());
                                            } finally {
                                              if (mounted) setState(() => _syncing = false);
                                            }
                                          },
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
          ),
        ),
      ],
    );
  }
}

Future<void> showRolesManagerDialog(BuildContext context) {
  return showAppModal<void>(
    context,
    builder: (ctx, isSheet) => const _RolesManagerDialog(),
  );
}

class _RolesManagerDialog extends ConsumerStatefulWidget {
  const _RolesManagerDialog();

  @override
  ConsumerState<_RolesManagerDialog> createState() => _RolesManagerDialogState();
}

class _RolesManagerDialogState extends ConsumerState<_RolesManagerDialog> {
  String? _editingId;
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  Set<String> _permissions = {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (_editingId != null) {
        await notifier.updateRole(
          _editingId!,
          name: name,
          description: _descCtrl.text.trim(),
          permissions: _permissions.toList(),
        );
      } else {
        await notifier.createRole(
          name: name,
          description: _descCtrl.text.trim(),
          permissions: _permissions.toList(),
        );
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _editingId = null;
        _nameCtrl.clear();
        _descCtrl.clear();
        _permissions = {};
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final c = ArborColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppModalHeader(
          title: s.t('customRolesTitle'),
          icon: Icons.local_offer_outlined,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final role in ws.roles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      color: c.controlBg,
                      radius: AppRadius.lg,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              RoleIcon(role: role.name, size: 15, color: c.textMuted),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  role.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: ArborFonts.mono,
                                    fontFamilyFallback: ArborFonts.monoFallback,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              AppIconButton(
                                icon: Icons.edit_outlined,
                                tooltip: s.edit,
                                onTap: () => setState(() {
                                  _editingId = role.id;
                                  _nameCtrl.text = role.name;
                                  _descCtrl.text = role.description;
                                  _permissions = {...role.permissions};
                                }),
                              ),
                              AppIconButton(
                                icon: Icons.delete_outline_rounded,
                                tooltip: s.delete,
                                color: c.rose,
                                onTap: () async {
                                  final ok = await showAppConfirm(
                                    context,
                                    title: s.delete,
                                    message: s.confirmDelete(role.name),
                                    confirmLabel: s.delete,
                                    cancelLabel: s.cancel,
                                    danger: true,
                                  );
                                  if (ok) {
                                    await ref.read(workspaceProvider.notifier).deleteRole(role.id);
                                  }
                                },
                              ),
                            ],
                          ),
                          if (role.description.isNotEmpty)
                            Text(role.description, style: TextStyle(fontSize: 11, color: c.textMuted)),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              for (final p in role.permissions)
                                PillBadge(
                                  text: permissionLabel(p, s.isZh),
                                  color: c.surface,
                                  textColor: c.textSecondary,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                Divider(color: c.border),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(hintText: s.t('roleNamePlaceholder')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _descCtrl,
                  decoration: InputDecoration(hintText: s.t('roleDescPlaceholder')),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final p in kAllPermissions)
                      Material(
                        color: _permissions.contains(p.key) ? c.accentSoft : c.controlBg,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          onTap: () => setState(() {
                            if (_permissions.contains(p.key)) {
                              _permissions.remove(p.key);
                            } else {
                              _permissions.add(p.key);
                            }
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Text(
                              permissionLabel(p.key, s.isZh),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: _permissions.contains(p.key) ? c.accentSoftText : c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  ErrorBanner(message: _error!),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (_editingId != null) ...[
                      AppButton(
                        label: s.cancel,
                        tone: AppButtonTone.ghost,
                        compact: true,
                        onPressed: () => setState(() {
                          _editingId = null;
                          _nameCtrl.clear();
                          _descCtrl.clear();
                          _permissions = {};
                        }),
                      ),
                      const SizedBox(width: 8),
                    ],
                    AppButton(
                      label: s.t('saveRoleBtn'),
                      compact: true,
                      loading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

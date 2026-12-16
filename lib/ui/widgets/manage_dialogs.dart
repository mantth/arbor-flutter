import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'app_components.dart';

Future<bool> showDeleteConfirmDialog(
  BuildContext context,
  WidgetRef ref, {
  required String name,
}) async {
  final s = ref.read(stringsProvider);
  final c = ArborColors.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.delete),
      content: Text(s.confirmDelete(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(s.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.rose),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(s.delete),
        ),
      ],
    ),
  );
  return ok == true;
}

Future<void> showTeamDialog(BuildContext context, {Team? editing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _TeamDialog(editing: editing),
  );
}

class _TeamDialog extends ConsumerStatefulWidget {
  const _TeamDialog({this.editing});
  final Team? editing;

  @override
  ConsumerState<_TeamDialog> createState() => _TeamDialogState();
}

class _TeamDialogState extends ConsumerState<_TeamDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _descCtrl = TextEditingController(text: widget.editing?.description ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (widget.editing != null) {
        await notifier.updateTeam(
          widget.editing!.id,
          name: name,
          description: _descCtrl.text.trim(),
        );
      } else {
        await notifier.createTeam(
          name: name,
          description: _descCtrl.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    return AlertDialog(
      title: Text(widget.editing != null ? s.editTeam : s.newTeam),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: s.name),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: s.description),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(fontSize: 12, color: c.rose)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

Future<void> showProjectDialog(BuildContext context, {Project? editing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ProjectDialog(editing: editing),
  );
}

class _ProjectDialog extends ConsumerStatefulWidget {
  const _ProjectDialog({this.editing});
  final Project? editing;

  @override
  ConsumerState<_ProjectDialog> createState() => _ProjectDialogState();
}

class _ProjectDialogState extends ConsumerState<_ProjectDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _descCtrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _keyCtrl = TextEditingController(text: widget.editing?.key ?? '');
    _descCtrl = TextEditingController(text: widget.editing?.description ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _keyCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (widget.editing != null) {
        await notifier.updateProject(
          widget.editing!.id,
          name: name,
          description: _descCtrl.text.trim(),
        );
      } else {
        await notifier.createProject(
          name: name,
          key: _keyCtrl.text.trim(),
          description: _descCtrl.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    return AlertDialog(
      title: Text(widget.editing != null ? s.editProject : s.newProject),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: s.t('projectNamePlaceholder')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keyCtrl,
              readOnly: widget.editing != null,
              style: const TextStyle(fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, fontSize: 12),
              decoration: InputDecoration(hintText: s.t('projectKeyPlaceholder')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: s.description),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(fontSize: 12, color: c.rose)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

Future<void> showChatGroupDialog(BuildContext context, {ChatGroup? editing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ChatGroupDialog(editing: editing),
  );
}

class _ChatGroupDialog extends ConsumerStatefulWidget {
  const _ChatGroupDialog({this.editing});
  final ChatGroup? editing;

  @override
  ConsumerState<_ChatGroupDialog> createState() => _ChatGroupDialogState();
}

class _ChatGroupDialogState extends ConsumerState<_ChatGroupDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final Set<String> _selectedIds;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _descCtrl = TextEditingController(text: widget.editing?.description ?? '');
    _selectedIds = {...(widget.editing?.memberAgentIds ?? const <String>[])};
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (widget.editing != null) {
        await notifier.updateChatGroup(
          widget.editing!.id,
          name: name,
          description: _descCtrl.text.trim(),
          memberAgentIds: _selectedIds.toList(),
        );
      } else {
        await notifier.createChatGroup(
          name: name,
          description: _descCtrl.text.trim(),
          memberAgentIds: _selectedIds.toList(),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final agents = ref.watch(workspaceProvider.select((ws) => ws.agents));
    final c = ArborColors.of(context);

    return AlertDialog(
      title: Text(widget.editing != null ? s.editGroup : s.newGroup),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: s.name),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              decoration: InputDecoration(hintText: s.description),
            ),
            const SizedBox(height: 12),
            Text(
              s.t('navAgents'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: agents.length,
                itemBuilder: (_, idx) {
                  final a = agents[idx];
                  final checked = _selectedIds.contains(a.id);
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: checked,
                    title: Text(a.name, style: const TextStyle(fontSize: 13)),
                    subtitle: a.role.isNotEmpty
                        ? Text(a.role, style: const TextStyle(fontSize: 11))
                        : null,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedIds.add(a.id);
                        } else {
                          _selectedIds.remove(a.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(fontSize: 12, color: c.rose)),
            ],
          ],
        ),
      ),
      actions: [
        if (widget.editing != null)
          TextButton(
            onPressed: _saving
                ? null
                : () async {
                    final ok = await showAppConfirm(
                      context,
                      title: s.t('groupDelete'),
                      message: s.t('groupDeleteConfirm', {'name': widget.editing!.name}),
                      confirmLabel: s.t('dialogDelete'),
                      cancelLabel: s.cancel,
                      danger: true,
                    );
                    if (!ok) return;
                    setState(() => _saving = true);
                    try {
                      await ref
                          .read(workspaceProvider.notifier)
                          .deleteChatGroup(widget.editing!.id);
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                    } catch (e) {
                      if (mounted) {
                        setState(() {
                          _saving = false;
                          _error = e.toString();
                        });
                      }
                    }
                  },
            child: Text(s.t('groupDelete'), style: TextStyle(color: c.rose)),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

Future<void> showAgentDialog(BuildContext context, {Agent? editing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AgentDialog(editing: editing),
  );
}

class _AgentDialog extends ConsumerStatefulWidget {
  const _AgentDialog({this.editing});
  final Agent? editing;

  @override
  ConsumerState<_AgentDialog> createState() => _AgentDialogState();
}

class _AgentDialogState extends ConsumerState<_AgentDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _descCtrl;
  String _projectKey = '';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _roleCtrl = TextEditingController(text: widget.editing?.role ?? 'engineer');
    _descCtrl = TextEditingController(text: widget.editing?.description ?? '');
    _projectKey = widget.editing?.project ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final role = _roleCtrl.text.trim();
    if (name.isEmpty || role.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (widget.editing != null) {
        await notifier.updateAgent(
          widget.editing!.id,
          name: name,
          role: role,
          project: _projectKey,
          description: _descCtrl.text.trim(),
        );
      } else {
        await notifier.createAgent(
          name: name,
          role: role,
          project: _projectKey,
          description: _descCtrl.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final projects = ref.watch(workspaceProvider.select((ws) => ws.projects));
    final c = ArborColors.of(context);

    return AlertDialog(
      title: Text(widget.editing != null ? s.editAgent : s.newAgent),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: s.name),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _roleCtrl,
              decoration: InputDecoration(hintText: s.role),
            ),
            if (projects.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue:
                    projects.any((p) => p.key == _projectKey) ? _projectKey : '',
                isExpanded: true,
                items: [
                  DropdownMenuItem(value: '', child: Text(s.projects)),
                  for (final p in projects)
                    DropdownMenuItem(value: p.key, child: Text(p.name)),
                ],
                onChanged: (v) => setState(() => _projectKey = v ?? ''),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: s.description),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(fontSize: 12, color: c.rose)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

Future<void> showNewTextFileDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _NewTextFileDialog(),
  );
}

class _NewTextFileDialog extends ConsumerStatefulWidget {
  const _NewTextFileDialog();

  @override
  ConsumerState<_NewTextFileDialog> createState() => _NewTextFileDialogState();
}

class _NewTextFileDialogState extends ConsumerState<_NewTextFileDialog> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(workspaceProvider.notifier).createTextFile(
            name: name,
            content: _contentCtrl.text,
            description: _descCtrl.text.trim(),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    return AlertDialog(
      title: Text(s.newFile),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: 'notes.md'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              decoration: InputDecoration(hintText: s.description),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contentCtrl,
              minLines: 5,
              maxLines: 10,
              decoration: InputDecoration(hintText: s.content),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(fontSize: 12, color: c.rose)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

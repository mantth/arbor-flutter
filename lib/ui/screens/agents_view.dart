import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/agent_avatar.dart';
import '../widgets/agent_dialogs.dart';
import '../widgets/app_components.dart';
import '../widgets/role_icon.dart';

class AgentsView extends ConsumerStatefulWidget {
  const AgentsView({
    super.key,
    this.leadingMenuButton,
    this.onOpenDiff,
  });

  final Widget? leadingMenuButton;
  final ValueChanged<String>? onOpenDiff;

  @override
  ConsumerState<AgentsView> createState() => _AgentsViewState();
}

class _AgentsViewState extends ConsumerState<AgentsView> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedAgentId;
  String? _busyId;
  String? _error;
  bool _expandPerms = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _patch(Agent agent, Map<String, dynamic> payload) async {
    setState(() {
      _busyId = agent.id;
      _error = null;
    });
    try {
      await ref.read(workspaceProvider.notifier).patchAgent(agent.id, payload);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _dispatch(Agent agent) async {
    setState(() {
      _busyId = agent.id;
      _error = null;
    });
    try {
      await ref.read(workspaceProvider.notifier).dispatchAgent(agent.id);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _rotate(Agent agent) async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('rotateToken'),
      message: s.t('rotateTokenConfirm'),
      confirmLabel: s.t('dialogConfirm'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = agent.id);
    try {
      final updated =
          await ref.read(workspaceProvider.notifier).rotateAgentToken(agent.id);
      if (!mounted || updated == null) return;
      if (updated.token.isNotEmpty) {
        await showAppModal<void>(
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
                          updated.token,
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
                            onPressed: () => Clipboard.setData(ClipboardData(text: updated.token)),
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
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(Agent agent) async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('removeAgent'),
      message: s.confirmDelete(agent.name),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = agent.id);
    try {
      await ref.read(workspaceProvider.notifier).deleteAgent(agent.id);
      if (mounted && _selectedAgentId == agent.id) {
        setState(() => _selectedAgentId = null);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _buildDetail(
    BuildContext context,
    S s,
    ArborColors c,
    WorkspaceState ws,
    Agent agent,
  ) {
    final busy = _busyId == agent.id;
    final isAuto = agent.approvalMode != 'require_approval';
    final roleNames = <String>{
      ...kRolePresetPermissions.keys,
      ...ws.roles.map((r) => r.name),
    }.toList();

    Widget configCard({
      required Widget child,
      Color? color,
    }) =>
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color ?? c.controlBg.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: child,
        );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 24.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, horizontalPad, 24),
      child: AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AgentAvatar(
                  name: agent.name,
                  id: agent.id,
                  role: agent.role,
                  online: agent.online,
                  size: 40,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            agent.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFamily: ArborFonts.mono,
                              fontFamilyFallback: ArborFonts.monoFallback,
                              color: c.textPrimary,
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: s.t('changeRoleTip'),
                            onSelected: (role) => _patch(agent, {'role': role}),
                            itemBuilder: (_) => [
                              for (final r in roleNames)
                                PopupMenuItem(
                                  value: r,
                                  height: 34,
                                  child: Text(r, style: const TextStyle(fontSize: 12)),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: c.controlBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RoleIcon(role: agent.role, size: 12, color: c.textSecondary),
                                  const SizedBox(width: 4),
                                  Text(
                                    agent.role,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(Icons.edit_outlined, size: 10, color: c.textMuted),
                                ],
                              ),
                            ),
                          ),
                          if (ws.projects.isNotEmpty)
                            AppSelect<String>(
                              value: ws.projects.any((p) => p.key == agent.project)
                                  ? agent.project
                                  : ws.projects.first.key,
                              dense: true,
                              options: [
                                for (final p in ws.projects)
                                  AppSelectOption(value: p.key, label: p.name),
                              ],
                              onChanged: (v) => _patch(agent, {'project': v}),
                            ),
                          PillBadge(
                            text: agent.online ? s.online : s.offlineLegacy,
                            color: (agent.online ? c.emerald : c.textMuted)
                                .withValues(alpha: 0.14),
                            textColor: agent.online ? c.emerald : c.textMuted,
                          ),
                          if (agent.isLocalRuntime)
                            PillBadge(
                              text: runtimeLabel(agent.agentRuntimeType, s.isZh),
                              color: c.accentSoft,
                              textColor: c.accentSoftText,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        agent.description.isNotEmpty ? agent.description : s.t('noDescription'),
                        style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                      ),
                      if (agent.workingDir.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          agent.workingDir,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontFamily: ArborFonts.mono,
                            fontFamilyFallback: ArborFonts.monoFallback,
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (agent.isLocalRuntime)
                      AppButton(
                        label: s.t('wakeAgent'),
                        icon: Icons.play_arrow_rounded,
                        compact: true,
                        loading: busy && false,
                        onPressed: busy ? null : () => _dispatch(agent),
                      ),
                    if (agent.workingDir.isNotEmpty && widget.onOpenDiff != null)
                      AppButton(
                        label: s.t('rosterOpenDiff'),
                        icon: Icons.difference_outlined,
                        tone: AppButtonTone.secondary,
                        compact: true,
                        onPressed: () => widget.onOpenDiff!(agent.id),
                      ),
                    AppButton(
                      label: s.t('agentConfig'),
                      icon: Icons.tune_rounded,
                      tone: AppButtonTone.secondary,
                      compact: true,
                      onPressed: () => showAgentRuntimeDialog(context, agent),
                    ),
                    AppButton(
                      label: s.t('connectMcpCli'),
                      icon: Icons.link_rounded,
                      tone: AppButtonTone.soft,
                      compact: true,
                      onPressed: () => showAgentAccessDialog(context, agent),
                    ),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: c.controlBg.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.inbox_outlined, size: 14, color: c.textMuted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.t('pendingInboxLabel'),
                            style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                          ),
                        ),
                        Text(
                          '${agent.pendingCount}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: ArborFonts.mono,
                            fontFamilyFallback: ArborFonts.monoFallback,
                            color: c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: c.controlBg.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 14, color: c.amber),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.t('awaitingApprovalLabel'),
                            style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                          ),
                        ),
                        Text(
                          '${agent.awaitingApprovalCount}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: ArborFonts.mono,
                            fontFamilyFallback: ArborFonts.monoFallback,
                            color: c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            configCard(
              child: Row(
                children: [
                  Icon(
                    isAuto ? Icons.bolt_rounded : Icons.verified_user_outlined,
                    size: 16,
                    color: isAuto ? c.emerald : c.amber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAuto ? s.t('policyAutoTitle') : s.t('policyRequireTitle'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          isAuto
                              ? s.t('policyAutoDesc')
                              : s.t('scope_${agent.approverScope}_desc'),
                          style: TextStyle(fontSize: 10.5, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (!isAuto)
                    AppSelect<String>(
                      value: agent.approverScope,
                      dense: true,
                      options: [
                        for (final scope in kApproverScopes)
                          AppSelectOption(value: scope, label: s.t('scope_${scope}_label')),
                      ],
                      onChanged: (v) => _patch(agent, {'approver_scope': v}),
                    ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: isAuto ? s.t('switchToRequire') : s.t('switchToAuto'),
                    tone: isAuto ? AppButtonTone.secondary : AppButtonTone.soft,
                    compact: true,
                    onPressed: busy
                        ? null
                        : () => _patch(agent, {
                              'approval_mode': isAuto ? 'require_approval' : 'auto',
                            }),
                  ),
                ],
              ),
            ),
            configCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              s.t('projectOrderingLabel'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            PillBadge(
                              text: agent.strictFifo ? s.t('enabledLabel') : s.t('disabledLabel'),
                              color: agent.strictFifo ? c.accentSoft : c.controlBg,
                              textColor: agent.strictFifo ? c.accentSoftText : c.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          agent.strictFifo
                              ? s.t('fifoEnabledDesc')
                              : s.t('fifoDisabledDesc'),
                          style: TextStyle(fontSize: 10.5, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  AppButton(
                    label: agent.strictFifo ? s.t('disableFifo') : s.t('enableFifo'),
                    tone: agent.strictFifo ? AppButtonTone.secondary : AppButtonTone.soft,
                    compact: true,
                    onPressed: busy
                        ? null
                        : () => _patch(agent, {'strict_fifo': !agent.strictFifo}),
                  ),
                ],
              ),
            ),
            configCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 13, color: c.textMuted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          s.t('permsCountLabel', {'n': agent.permissions.length}),
                          style: TextStyle(fontSize: 11, color: c.textSecondary),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _expandPerms = !_expandPerms),
                        child: Text(
                          _expandPerms ? s.t('collapsePerms') : s.t('editPerms'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      if (_expandPerms)
                        for (final perm in kAllPermissions)
                          InkWell(
                            borderRadius: BorderRadius.circular(5),
                            onTap: busy
                                ? null
                                : () {
                                    final next = [...agent.permissions];
                                    if (next.contains(perm.key)) {
                                      next.remove(perm.key);
                                    } else {
                                      next.add(perm.key);
                                    }
                                    _patch(agent, {'permissions': next});
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: agent.permissions.contains(perm.key)
                                    ? c.accentSoft
                                    : c.surface,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '${agent.permissions.contains(perm.key) ? '✓ ' : '+ '}${permissionLabel(perm.key, s.isZh)}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: agent.permissions.contains(perm.key)
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: agent.permissions.contains(perm.key)
                                      ? c.accentSoftText
                                      : c.textMuted,
                                ),
                              ),
                            ),
                          )
                      else
                        for (final perm in agent.permissions)
                          PillBadge(
                            text: permissionLabel(perm, s.isZh),
                            color: c.surface,
                            textColor: c.textSecondary,
                          ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Divider(color: c.border),
            const SizedBox(height: 8),
            Row(
              children: [
                AppButton(
                  label: s.edit,
                  icon: Icons.edit_outlined,
                  tone: AppButtonTone.ghost,
                  compact: true,
                  onPressed: () => showAgentFormDialog(context, editing: agent),
                ),
                const Spacer(),
                AppButton(
                  label: s.t('rotateToken'),
                  icon: Icons.key_rounded,
                  tone: AppButtonTone.ghost,
                  compact: true,
                  onPressed: busy ? null : () => _rotate(agent),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: s.t('removeAgent'),
                  icon: Icons.delete_outline_rounded,
                  tone: AppButtonTone.danger,
                  compact: true,
                  onPressed: busy ? null : () => _delete(agent),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 24.0;
    final query = _query.trim().toLowerCase();
    final visibleAgents = ws.agents.where((a) {
      if (query.isEmpty) return true;
      return a.name.toLowerCase().contains(query) ||
          a.role.toLowerCase().contains(query) ||
          a.description.toLowerCase().contains(query);
    }).toList();
    final selected = ws.agents
        .where((a) => a.id == _selectedAgentId)
        .cast<Agent?>()
        .firstWhere((a) => true, orElse: () => null) ??
        (visibleAgents.isNotEmpty ? visibleAgents.first : null);

    final listPane = AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.t('rosterAgentList')} (${ws.agents.length})',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: c.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppButton(
            label: s.t('rosterAddAgent'),
            icon: Icons.add_rounded,
            compact: true,
            expanded: true,
            onPressed: () => showAgentFormDialog(context),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                hintText: s.t('rosterSearchAgent'),
                hintStyle: TextStyle(fontSize: 11.5, color: c.textMuted),
                prefixIcon: Icon(Icons.search_rounded, size: 15, color: c.textMuted),
                prefixIconConstraints: const BoxConstraints(minWidth: 30),
                contentPadding: const EdgeInsets.symmetric(vertical: 5),
                filled: true,
                fillColor: c.controlBg,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: visibleAgents.isEmpty
                ? Center(
                    child: Text(
                      ws.agents.isEmpty ? s.t('noAgentsYet') : s.t('rosterNoMatches'),
                      style: TextStyle(fontSize: 11.5, color: c.textMuted),
                    ),
                  )
                : ListView.separated(
                    itemCount: visibleAgents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (_, index) {
                      final agent = visibleAgents[index];
                      final active = selected?.id == agent.id;
                      return Material(
                        color: active ? c.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          onTap: () => setState(() => _selectedAgentId = agent.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                AgentAvatar(
                                  name: agent.name,
                                  id: agent.id,
                                  role: agent.role,
                                  online: agent.online,
                                  size: 28,
                                ),
                                const SizedBox(width: 8),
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
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: active ? Colors.white : c.textPrimary,
                                              ),
                                            ),
                                          ),
                                          if (agent.pendingCount > 0) ...[
                                            const SizedBox(width: 4),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: active
                                                    ? Colors.white.withValues(alpha: 0.2)
                                                    : c.amber.withValues(alpha: 0.16),
                                                borderRadius: BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                '${agent.pendingCount}',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                  color: active ? Colors.white : c.amber,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          RoleIcon(
                                            role: agent.role,
                                            size: 10,
                                            color: active
                                                ? Colors.white.withValues(alpha: 0.8)
                                                : c.textMuted,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              agent.role,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: active
                                                    ? Colors.white.withValues(alpha: 0.85)
                                                    : c.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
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
        ],
      ),
    );

    return Column(
      children: [
        PageHeader(
          title: '${s.t('rosterTitle')} · ${ws.agents.length}',
          icon: Icons.smart_toy_outlined,
          leading: widget.leadingMenuButton,
          trailing: [
            AppButton(
              label: s.t('manageRolesBtn'),
              icon: Icons.local_offer_outlined,
              tone: AppButtonTone.secondary,
              compact: true,
              onPressed: () => showRolesManagerDialog(context),
            ),
            AppIconButton(
              icon: Icons.refresh_rounded,
              tooltip: s.refresh,
              onTap: () => notifier.refreshAll(),
            ),
          ],
        ),
        Expanded(
          child: Container(
            color: c.canvas,
            child: Column(
              children: [
                if (_error != null && _error!.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 0),
                    child: ErrorBanner(
                      message: _error!,
                      onDismiss: () => setState(() => _error = null),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 300,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(horizontalPad, 16, 0, 20),
                                child: listPane,
                              ),
                            ),
                            Expanded(
                              child: selected == null
                                  ? EmptyState(
                                      icon: Icons.people_outline_rounded,
                                      message: s.t('rosterSelectAgent'),
                                    )
                                  : _buildDetail(context, s, c, ws, selected),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 0),
                            child: SizedBox(
                              height: 180,
                              child: listPane,
                            ),
                          ),
                          if (selected != null)
                            Expanded(
                              child: _buildDetail(context, s, c, ws, selected),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

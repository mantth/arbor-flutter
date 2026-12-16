import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';
import '../widgets/code_doc_viewer.dart';
import '../widgets/file_preview_modal.dart';
import '../widgets/markdown_view.dart';

class ApprovalsView extends ConsumerStatefulWidget {
  const ApprovalsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  ConsumerState<ApprovalsView> createState() => _ApprovalsViewState();
}

class _ApprovalsViewState extends ConsumerState<ApprovalsView> {
  static final _fmt = DateFormat('MM-dd HH:mm');

  String _tab = 'pending';
  String _sourceFilter = 'all';
  final Map<String, TextEditingController> _noteCtrls = {};
  String? _busyId;

  @override
  void dispose() {
    for (final ctrl in _noteCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _noteCtrl(String id) =>
      _noteCtrls.putIfAbsent(id, TextEditingController.new);

  String _sourceKey(Approval ap) {
    final msg = ap.message;
    if (msg == null) return 'unknown';
    if (msg.groupId.isNotEmpty) return 'group:${msg.groupId}';
    if (msg.targetType == 'agent' && msg.targetAgentIds.length == 1) return 'dm';
    return 'chatroom';
  }

  String _sourceLabel(S s, Approval ap, Map<String, String> groupNames) {
    final msg = ap.message;
    if (msg == null) return s.t('approvalSourceUnknown');
    if (msg.groupId.isNotEmpty) {
      return '${s.t('approvalSourceGroup')} · ${groupNames[msg.groupId] ?? msg.groupId}';
    }
    if (msg.targetType == 'agent' && msg.targetAgentIds.length == 1) {
      return '${s.t('approvalSourceDm')} · ${ap.targetAgentName}';
    }
    return s.t('approvalSourceChatroom');
  }

  Future<void> _review(Approval ap, String decision) async {
    setState(() => _busyId = ap.id);
    try {
      final note = _noteCtrl(ap.id).text.trim();
      await ref.read(workspaceProvider.notifier).reviewApproval(
            ap.id,
            decision,
            note: note,
          );
      if (mounted) {
        _noteCtrl(ap.id).clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(Approval ap) async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('deleteApproval'),
      message: s.t('confirmDeleteApproval'),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = ap.id);
    try {
      await ref.read(workspaceProvider.notifier).deleteApproval(ap.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final ws = ref.watch(workspaceProvider);
    final notifier = ref.read(workspaceProvider.notifier);
    final c = ArborColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 24.0;

    final projectApprovals = ws.activeProjectKey.isEmpty
        ? ws.approvals
        : ws.approvals
            .where((a) =>
                a.message == null ||
                a.message!.project.isEmpty ||
                a.message!.project == ws.activeProjectKey)
            .toList();
    final groupNames = {for (final g in ws.chatGroups) g.id: g.name};
    final sourceKeys = <String>{'all'};
    for (final ap in projectApprovals) {
      sourceKeys.add(_sourceKey(ap));
    }
    final activeSource = sourceKeys.contains(_sourceFilter) ? _sourceFilter : 'all';
    final filtered = projectApprovals
        .where((a) =>
            _tab == 'all' ||
            a.status == 'pending' ||
            a.status == 'changes_requested')
        .where((a) => activeSource == 'all' || _sourceKey(a) == activeSource)
        .toList();

    final sourceOptions = <AppSelectOption<String>>[
      AppSelectOption(value: 'all', label: s.t('approvalSourceAll')),
    ];
    final groupKeys = <String, String>{};
    var hasChat = false, hasDm = false, hasUnknown = false;
    for (final ap in projectApprovals) {
      final key = _sourceKey(ap);
      if (key.startsWith('group:')) {
        final id = key.substring(6);
        groupKeys[id] = '${s.t('approvalSourceGroup')} · ${groupNames[id] ?? id}';
      } else if (key == 'chatroom') {
        hasChat = true;
      } else if (key == 'dm') {
        hasDm = true;
      } else {
        hasUnknown = true;
      }
    }
    if (hasChat) {
      sourceOptions.add(AppSelectOption(value: 'chatroom', label: s.t('approvalSourceChatroom')));
    }
    if (hasDm) {
      sourceOptions.add(AppSelectOption(value: 'dm', label: s.t('approvalSourceDm')));
    }
    for (final entry in groupKeys.entries) {
      sourceOptions.add(AppSelectOption(value: 'group:${entry.key}', label: entry.value));
    }
    if (hasUnknown) {
      sourceOptions.add(AppSelectOption(value: 'unknown', label: s.t('approvalSourceUnknown')));
    }

    return Column(
      children: [
        PageHeader(
          title: s.t('approvalsTitle'),
          icon: Icons.verified_user_rounded,
          leading: widget.leadingMenuButton,
          trailing: [
            AppIconButton(
              icon: Icons.refresh_rounded,
              tooltip: s.refresh,
              onTap: () => notifier.refreshAll(),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 8),
          child: Row(
            children: [
              Expanded(
                child: AppSelect<String>(
                  value: activeSource,
                  dense: true,
                  background: c.surface,
                  options: sourceOptions,
                  onChanged: (v) => setState(() => _sourceFilter = v),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(
                  children: [
                    _tabBtn(
                      context,
                      s.t('pendingTab'),
                      projectApprovals.where((a) => a.status == 'pending').length,
                      _tab == 'pending',
                      () => setState(() => _tab = 'pending'),
                    ),
                    _tabBtn(
                      context,
                      s.t('allRecordsTab'),
                      projectApprovals.length,
                      _tab == 'all',
                      () => setState(() => _tab = 'all'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: c.canvas,
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.verified_user_outlined,
                    message: activeSource != 'all'
                        ? s.t('noApprovalsForSource')
                        : _tab == 'pending'
                            ? s.t('noPendingApprovals')
                            : s.t('noApprovalHistory'),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final ap = filtered[index];
                      final canReview =
                          ap.status == 'pending' || ap.status == 'changes_requested';
                      final busy = _busyId == ap.id;
                      final statusColor = switch (ap.status) {
                        'approved' => c.emerald,
                        'rejected' => c.rose,
                        'changes_requested' => c.accent,
                        _ => c.amber,
                      };
                      final statusKey = 'app_${ap.status}';
                      return AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                PillBadge(
                                  text: s.hasKey(statusKey) ? s.t(statusKey) : ap.status,
                                  color: statusColor.withValues(alpha: 0.14),
                                  textColor: statusColor,
                                ),
                                Text(
                                  ap.senderName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: ArborFonts.mono,
                                    fontFamilyFallback: ArborFonts.monoFallback,
                                    color: c.textPrimary,
                                  ),
                                ),
                                Icon(Icons.arrow_forward_rounded, size: 13, color: c.textMuted),
                                Text(
                                  ap.targetAgentName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: ArborFonts.mono,
                                    fontFamilyFallback: ArborFonts.monoFallback,
                                    color: c.textPrimary,
                                  ),
                                ),
                                if (ap.approverScope.isNotEmpty)
                                  PillBadge(
                                    text: s.t('scope_${ap.approverScope}_label'),
                                    color: c.controlBg,
                                    textColor: c.textSecondary,
                                  ),
                                PillBadge(
                                  text: _sourceLabel(s, ap, groupNames),
                                  color: c.accentSoft,
                                  textColor: c.accentSoftText,
                                ),
                                const Spacer(),
                                if (ap.createdAt != null)
                                  Text(
                                    _fmt.format(ap.createdAt!),
                                    style: TextStyle(fontSize: 10.5, color: c.textMuted),
                                  ),
                                AppIconButton(
                                  icon: Icons.delete_outline_rounded,
                                  tooltip: s.t('deleteApprovalTip'),
                                  size: 26,
                                  iconSize: 15,
                                  color: c.textMuted,
                                  onTap: busy ? null : () => _delete(ap),
                                ),
                              ],
                            ),
                            if (ap.message != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: c.controlBg.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ap.message!.title.isNotEmpty
                                                ? ap.message!.title
                                                : s.t('untitledMessage'),
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                        ),
                                        PillBadge(
                                          text: s.kindLabel(ap.message!.kind),
                                          color: c.controlBg,
                                          textColor: c.textSecondary,
                                        ),
                                      ],
                                    ),
                                    if (ap.message!.body.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      MarkdownView(data: ap.message!.body),
                                    ],
                                    if (ap.message!.files.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final f in ap.message!.files)
                                            Material(
                                              color: c.surface,
                                              borderRadius: BorderRadius.circular(AppRadius.sm),
                                              child: InkWell(
                                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                                onTap: () => showFilePreview(context, f),
                                                child: Padding(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 5,
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.visibility_outlined, size: 13, color: c.textMuted),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '${f.name} v${f.version}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontFamily: ArborFonts.mono,
                                                          fontFamilyFallback: ArborFonts.monoFallback,
                                                          color: c.textPrimary,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      InkWell(
                                                        onTap: () => downloadArtifactFile(context, ref, f),
                                                        child: Icon(Icons.download_rounded, size: 14, color: c.textMuted),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (canReview) ...[
                              TextField(
                                controller: _noteCtrl(ap.id),
                                style: const TextStyle(fontSize: 12),
                                decoration: InputDecoration(
                                  hintText: s.t('reviewNotePlaceholder'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  AppButton(
                                    label: s.t('rejectBtn'),
                                    tone: AppButtonTone.danger,
                                    compact: true,
                                    icon: Icons.cancel_outlined,
                                    onPressed: busy ? null : () => _review(ap, 'rejected'),
                                  ),
                                  AppButton(
                                    label: s.t('requestChangesBtn'),
                                    tone: AppButtonTone.soft,
                                    compact: true,
                                    icon: Icons.edit_note_rounded,
                                    onPressed: busy ? null : () => _review(ap, 'changes_requested'),
                                  ),
                                  AppButton(
                                    label: s.t('approveDeliverBtn'),
                                    compact: true,
                                    icon: Icons.check_circle_outline_rounded,
                                    loading: busy,
                                    onPressed: busy ? null : () => _review(ap, 'approved'),
                                  ),
                                ],
                              ),
                            ] else
                              Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                                        children: [
                                          TextSpan(text: '${s.t('reviewerLabel')} '),
                                          TextSpan(
                                            text: ap.reviewerName.isNotEmpty ? ap.reviewerName : '-',
                                            style: const TextStyle(fontWeight: FontWeight.w600),
                                          ),
                                          if (ap.reviewNote.isNotEmpty)
                                            TextSpan(
                                              text: ' · ${s.t('reviewNoteLabel')}${ap.reviewNote}',
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (ap.reviewedAt != null)
                                    Text(
                                      _fmt.format(ap.reviewedAt!),
                                      style: TextStyle(fontSize: 10.5, color: c.textMuted),
                                    ),
                                ],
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

  Widget _tabBtn(
    BuildContext context,
    String label,
    int count,
    bool active,
    VoidCallback onTap,
  ) {
    final c = ArborColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? c.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : c.textSecondary,
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';

class ApprovalsView extends ConsumerWidget {
  const ApprovalsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  static final _fmt = DateFormat('MM-dd HH:mm');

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
              Icon(Icons.verified_user_rounded, size: 20, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                s.approvals,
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
          child: ws.approvals.isEmpty
              ? Center(
                  child: Text(
                    s.noApprovals,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: ws.approvals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = ws.approvals[index];
                    final pending = item.status == 'pending';
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.senderName} → ${item.targetAgentName}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _StatusChip(status: item.status),
                              ],
                            ),
                            if (item.message != null &&
                                item.message!.body.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                item.message!.body,
                                maxLines: 6,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (item.createdAt != null)
                                  Text(
                                    _fmt.format(item.createdAt!),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                const Spacer(),
                                if (pending) ...[
                                  OutlinedButton(
                                    onPressed: () => notifier.reviewApproval(
                                      item.id,
                                      'rejected',
                                    ),
                                    child: Text(s.reject),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: () => notifier.reviewApproval(
                                      item.id,
                                      'approved',
                                    ),
                                    child: Text(s.approve),
                                  ),
                                ],
                              ],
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'approved' => const Color(0xFF10B981),
      'rejected' => Theme.of(context).colorScheme.error,
      _ => const Color(0xFFF59E0B),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

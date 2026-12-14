import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/manage_dialogs.dart';

class FilesView extends ConsumerWidget {
  const FilesView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  static final _fmt = DateFormat('MM-dd HH:mm');

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
              Icon(Icons.folder_copy_outlined, size: 18, color: c.accent),
              const SizedBox(width: 8),
              Text(
                '${s.files} (${ws.files.length})',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showNewTextFileDialog(context),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.add_rounded, size: 15),
                label: Text(s.createBtn, style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 4),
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
            child: ws.files.isEmpty
                ? Center(
                    child: Text(
                      s.noFiles,
                      style: TextStyle(fontSize: 12.5, color: c.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: ws.files.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final file = ws.files[index];
                      return Material(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => _FilePreviewDialog(file: file),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 18,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        file.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          _formatSize(file.sizeBytes),
                                          if (file.uploaderName.isNotEmpty)
                                            file.uploaderName,
                                          if (file.createdAt != null)
                                            _fmt.format(file.createdAt!),
                                        ].join(' · '),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: s.delete,
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: c.rose,
                                  ),
                                  onPressed: () async {
                                    if (await showDeleteConfirmDialog(
                                      context,
                                      ref,
                                      name: file.name,
                                    )) {
                                      await notifier.deleteFile(file.id);
                                    }
                                  },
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

class _FilePreviewDialog extends ConsumerStatefulWidget {
  const _FilePreviewDialog({required this.file});
  final ArtifactFile file;

  @override
  ConsumerState<_FilePreviewDialog> createState() => _FilePreviewDialogState();
}

class _FilePreviewDialogState extends ConsumerState<_FilePreviewDialog> {
  String _content = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final text = await ref
          .read(workspaceProvider.notifier)
          .fetchFileContent(widget.file.id);
      if (mounted) {
        setState(() {
          _content = text;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ATeamColors.of(context);
    final isMarkdown = widget.file.name.toLowerCase().endsWith('.md');

    return AlertDialog(
      title: Text(
        widget.file.name,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      content: SizedBox(
        width: 580,
        height: 440,
        child: _loading
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : _error != null
                ? Center(
                    child: Text(_error!, style: TextStyle(color: c.rose)),
                  )
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.canvas,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: isMarkdown
                          ? MarkdownBody(
                              data: _content,
                              selectable: true,
                              styleSheet: MarkdownStyleSheet(
                                p: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: c.textPrimary,
                                ),
                              ),
                            )
                          : SelectableText(
                              _content.isEmpty ? '—' : _content,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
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

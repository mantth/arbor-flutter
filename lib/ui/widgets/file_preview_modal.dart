import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'app_components.dart';
import 'code_doc_viewer.dart';

Future<void> showFilePreview(BuildContext context, ArtifactFile file) {
  return showAppModal<void>(
    context,
    builder: (ctx, isSheet) => _FilePreviewModal(file: file),
  );
}

class _FilePreviewModal extends ConsumerStatefulWidget {
  const _FilePreviewModal({required this.file});
  final ArtifactFile file;

  @override
  ConsumerState<_FilePreviewModal> createState() => _FilePreviewModalState();
}

class _FilePreviewModalState extends ConsumerState<_FilePreviewModal> {
  String _content = '';
  bool _loading = true;
  String? _error;
  List<Feedback> _feedbacks = const [];
  final _fbCtrl = TextEditingController();
  String _fbKind = 'suggestion';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fbCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      final content = await notifier.fetchFileContent(widget.file.id);
      final feedbacks = await notifier.fetchFileFeedbacks(widget.file.id);
      if (!mounted) return;
      setState(() {
        _content = content;
        _feedbacks = feedbacks;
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

  Future<void> _submitFeedback() async {
    final text = _fbCtrl.text.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      await ref.read(workspaceProvider.notifier).createFeedback(
            fileId: widget.file.id,
            kind: _fbKind,
            content: text,
          );
      _fbCtrl.clear();
      final feedbacks = await ref
          .read(workspaceProvider.notifier)
          .fetchFileFeedbacks(widget.file.id);
      if (!mounted) return;
      setState(() {
        _feedbacks = feedbacks;
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ATeamColors.of(context);
    final file = widget.file;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppModalHeader(
          title: '${file.name} · v${file.version}',
          icon: Icons.description_outlined,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CodeDocViewer(
                  file: file,
                  content: _content,
                  loading: _loading,
                  error: _error,
                  maxHeight: 360,
                  onDownload: () => downloadArtifactFile(context, ref, file),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.controlBg.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.t('previewFeedbackTitle'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.textSecondary,
                        ),
                      ),
                      if (_feedbacks.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 130),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final fb in _feedbacks)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: c.surface,
                                      borderRadius: BorderRadius.circular(AppRadius.sm),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              fb.authorName,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: c.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            PillBadge(
                                              text: s.t('fb_${fb.kind}'),
                                              color: c.accentSoft,
                                              textColor: c.accentSoftText,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          fb.content,
                                          style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          AppSelect<String>(
                            value: _fbKind,
                            dense: true,
                            options: [
                              for (final kind in const [
                                'suggestion',
                                'change_request',
                                'question',
                                'issue',
                              ])
                                AppSelectOption(value: kind, label: s.t('fb_$kind')),
                            ],
                            onChanged: (v) => setState(() => _fbKind = v),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _fbCtrl,
                              style: const TextStyle(fontSize: 12),
                              decoration: InputDecoration(
                                hintText: s.t('previewFeedbackPlaceholder'),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                              ),
                              onSubmitted: (_) => _submitFeedback(),
                            ),
                          ),
                          const SizedBox(width: 6),
                          AppButton(
                            label: s.t('sendBtn'),
                            compact: true,
                            loading: _submitting,
                            onPressed: _submitting ? null : _submitFeedback,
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
      ],
    );
  }
}

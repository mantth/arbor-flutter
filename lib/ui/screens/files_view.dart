import 'package:flutter/services.dart';
import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../widgets/app_components.dart';
import '../widgets/code_doc_viewer.dart';
import '../widgets/file_preview_modal.dart';
import '../widgets/manage_dialogs.dart';
import '../widgets/markdown_view.dart';

class FilesView extends ConsumerStatefulWidget {
  const FilesView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  ConsumerState<FilesView> createState() => _FilesViewState();
}

class _FilesViewState extends ConsumerState<FilesView> {
  static final _fmt = DateFormat('MM-dd HH:mm');

  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  String? _selectedId;
  String _content = '';
  bool _loadingContent = false;
  String? _contentError;
  List<Feedback> _feedbacks = const [];
  final _fbCtrl = TextEditingController();
  String _fbKind = 'suggestion';
  bool _submittingFeedback = false;
  bool _uploading = false;
  String? _copiedId;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _fbCtrl.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _loadSelected(ArtifactFile file) async {
    setState(() {
      _selectedId = file.id;
      _loadingContent = true;
      _contentError = null;
      _content = '';
      _feedbacks = const [];
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      final results = await Future.wait([
        notifier.fetchFileContent(file.id),
        notifier.fetchFileFeedbacks(file.id),
      ]);
      if (!mounted || _selectedId != file.id) return;
      setState(() {
        _content = results[0] as String;
        _feedbacks = results[1] as List<Feedback>;
        _loadingContent = false;
      });
    } catch (e) {
      if (!mounted || _selectedId != file.id) return;
      setState(() {
        _contentError = e.toString();
        _loadingContent = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        await ref.read(workspaceProvider.notifier).searchFiles(value.trim());
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    });
  }

  Future<void> _uploadLocal() async {
    final s = ref.read(stringsProvider);
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    final bytes = picked.bytes;
    if (bytes == null) return;
    setState(() => _uploading = true);
    try {
      final uploaded = await ref.read(workspaceProvider.notifier).uploadFile(
            filename: picked.name,
            bytes: bytes,
            description: '',
          );
      if (!mounted) return;
      setState(() => _uploading = false);
      if (uploaded != null) _loadSelected(uploaded);
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${s.t('apiErrorPrefix')}$e')),
      );
    }
  }

  Future<void> _submitFeedback() async {
    final fileId = _selectedId;
    final text = _fbCtrl.text.trim();
    if (fileId == null || text.isEmpty || _submittingFeedback) return;
    setState(() => _submittingFeedback = true);
    try {
      await ref.read(workspaceProvider.notifier).createFeedback(
            fileId: fileId,
            kind: _fbKind,
            content: text,
          );
      _fbCtrl.clear();
      final feedbacks = await ref
          .read(workspaceProvider.notifier)
          .fetchFileFeedbacks(fileId);
      if (!mounted) return;
      setState(() {
        _feedbacks = feedbacks;
        _submittingFeedback = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submittingFeedback = false);
    }
  }

  Future<void> _deleteFile(ArtifactFile file) async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('deleteFile'),
      message: s.t('confirmDeleteFile', {'name': file.name}),
      confirmLabel: s.t('dialogDelete'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (!ok) return;
    await ref.read(workspaceProvider.notifier).deleteFile(file.id);
    if (mounted && _selectedId == file.id) {
      setState(() {
        _selectedId = null;
        _content = '';
        _feedbacks = const [];
      });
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
    final files = ws.files;
    final selected = files
        .where((f) => f.id == _selectedId)
        .cast<ArtifactFile?>()
        .firstWhere((f) => true, orElse: () => null);

    return Column(
      children: [
        PageHeader(
          title: s.t('vaultTitle'),
          icon: Icons.folder_copy_outlined,
          leading: widget.leadingMenuButton,
          trailing: [
            AppButton(
              label: s.t('uploadLocalFile'),
              icon: Icons.upload_file_rounded,
              tone: AppButtonTone.secondary,
              compact: true,
              loading: _uploading,
              onPressed: _uploading ? null : _uploadLocal,
            ),
            AppButton(
              label: s.t('newOnlineDoc'),
              icon: Icons.add_rounded,
              compact: true,
              onPressed: () => showNewTextFileDialog(context),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final listPane = Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 10),
                      child: SizedBox(
                        height: 36,
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            hintText: s.t('searchFilePlaceholder'),
                            hintStyle: TextStyle(fontSize: 12, color: c.textMuted),
                            prefixIcon: Icon(Icons.search_rounded, size: 15, color: c.textMuted),
                            prefixIconConstraints: const BoxConstraints(minWidth: 32),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? InkWell(
                                    onTap: () {
                                      _searchCtrl.clear();
                                      notifier.searchFiles('');
                                    },
                                    child: Icon(Icons.close_rounded, size: 15, color: c.textMuted),
                                  )
                                : null,
                            suffixIconConstraints: const BoxConstraints(minWidth: 28),
                            contentPadding: const EdgeInsets.symmetric(vertical: 7),
                            filled: true,
                            fillColor: c.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              borderSide: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: files.isEmpty
                          ? EmptyState(
                              icon: Icons.folder_open_outlined,
                              message: _searchCtrl.text.trim().isNotEmpty
                                  ? s.t('noMatchingFiles')
                                  : s.t('noFilesYet'),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 20),
                              itemCount: files.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final f = files[index];
                                final active = wide && f.id == _selectedId;
                                return AppCard(
                                  color: active
                                      ? c.accentSoft.withValues(alpha: 0.7)
                                      : c.surface,
                                  radius: AppRadius.xxl,
                                  padding: const EdgeInsets.all(16),
                                  onTap: () {
                                    if (wide) {
                                      _loadSelected(f);
                                    } else {
                                      showFilePreview(context, f);
                                    }
                                  },
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.description_outlined,
                                            size: 16,
                                            color: active ? c.accentSoftText : c.textMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  f.name,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    fontFamily: ArborFonts.mono,
                                                    fontFamilyFallback: ArborFonts.monoFallback,
                                                    color: c.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'v${f.version} · ${_formatSize(f.sizeBytes)} · ${s.t('uploaderPrefix')} ${f.uploaderName}',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: c.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          InkWell(
                                            borderRadius: BorderRadius.circular(5),
                                            onTap: () async {
                                              await Clipboard.setData(ClipboardData(text: f.id));
                                              if (!mounted) return;
                                              setState(() => _copiedId = f.id);
                                              await Future<void>.delayed(const Duration(seconds: 2));
                                              if (mounted && _copiedId == f.id) {
                                                setState(() => _copiedId = null);
                                              }
                                            },
                                            child: Tooltip(
                                              message: s.t('copyFileIdTip'),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: c.controlBg,
                                                  borderRadius: BorderRadius.circular(5),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      _copiedId == f.id
                                                          ? Icons.check_rounded
                                                          : Icons.copy_rounded,
                                                      size: 11,
                                                      color: _copiedId == f.id
                                                          ? c.emerald
                                                          : c.textMuted,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    ConstrainedBox(
                                                      constraints: const BoxConstraints(maxWidth: 64),
                                                      child: Text(
                                                        f.id,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 9.5,
                                                          fontFamily: ArborFonts.mono,
                                                          fontFamilyFallback: ArborFonts.monoFallback,
                                                          color: c.textMuted,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          AppIconButton(
                                            icon: Icons.delete_outline_rounded,
                                            tooltip: s.t('deleteFile'),
                                            size: 26,
                                            iconSize: 14,
                                            color: c.rose,
                                            onTap: () => _deleteFile(f),
                                          ),
                                        ],
                                      ),
                                      if (f.description.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          f.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: c.textMuted),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );

                if (!wide) return listPane;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 360, child: listPane),
                    Expanded(
                      child: selected == null
                          ? EmptyState(
                              icon: Icons.description_outlined,
                              message: s.t('clickFileToPreview'),
                            )
                          : SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(12, 0, horizontalPad, 24),
                              child: AppCard(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      selected.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight: FontWeight.w700,
                                                        fontFamily: ArborFonts.mono,
                                                        fontFamilyFallback: ArborFonts.monoFallback,
                                                        color: c.textPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  PillBadge(
                                                    text: 'v${selected.version}',
                                                    color: c.accentSoft,
                                                    textColor: c.accentSoftText,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'SHA256: ${selected.sha256.length > 16 ? selected.sha256.substring(0, 16) : selected.sha256}… · ${selected.createdAt != null ? _fmt.format(selected.createdAt!) : ''}',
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
                                        AppButton(
                                          label: s.t('downloadOriginal'),
                                          icon: Icons.download_rounded,
                                          tone: AppButtonTone.secondary,
                                          compact: true,
                                          onPressed: () =>
                                              downloadArtifactFile(context, ref, selected),
                                        ),
                                        const SizedBox(width: 6),
                                        AppButton(
                                          label: s.t('deleteFile'),
                                          icon: Icons.delete_outline_rounded,
                                          tone: AppButtonTone.danger,
                                          compact: true,
                                          onPressed: () => _deleteFile(selected),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    CodeDocViewer(
                                      file: selected,
                                      content: _content,
                                      loading: _loadingContent,
                                      error: _contentError,
                                      maxHeight: 380,
                                      onDownload: () =>
                                          downloadArtifactFile(context, ref, selected),
                                    ),
                                    const SizedBox(height: 14),
                                    Divider(color: c.border),
                                    const SizedBox(height: 10),
                                    Text(
                                      s.t('docFeedbackTitle'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    for (final fb in _feedbacks)
                                      Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.controlBg.withValues(alpha: 0.6),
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
                                            MarkdownView(
                                              data: fb.content,
                                              fontSize: 12,
                                            ),
                                          ],
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        AppSelect<String>(
                                          value: _fbKind,
                                          dense: true,
                                          options: [
                                            for (final k in const [
                                              'suggestion',
                                              'change_request',
                                              'question',
                                              'issue',
                                            ])
                                              AppSelectOption(value: k, label: s.t('fb_$k')),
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
                                            ),
                                            onSubmitted: (_) => _submitFeedback(),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        AppButton(
                                          label: s.t('sendBtn'),
                                          compact: true,
                                          loading: _submittingFeedback,
                                          onPressed: _submitFeedback,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

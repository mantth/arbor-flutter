import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_highlight/themes/github.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import 'app_components.dart';
import 'markdown_view.dart';

const Map<String, String> kExtLanguageMap = {
  'go': 'go',
  'ts': 'typescript',
  'tsx': 'typescript',
  'js': 'javascript',
  'jsx': 'javascript',
  'mjs': 'javascript',
  'cjs': 'javascript',
  'py': 'python',
  'rs': 'rust',
  'java': 'java',
  'kt': 'kotlin',
  'swift': 'swift',
  'c': 'c',
  'h': 'c',
  'cpp': 'cpp',
  'cc': 'cpp',
  'hpp': 'cpp',
  'cs': 'csharp',
  'rb': 'ruby',
  'php': 'php',
  'sql': 'sql',
  'json': 'json',
  'yaml': 'yaml',
  'yml': 'yaml',
  'toml': 'ini',
  'ini': 'ini',
  'xml': 'xml',
  'svg': 'xml',
  'html': 'xml',
  'htm': 'xml',
  'css': 'css',
  'scss': 'scss',
  'less': 'less',
  'sh': 'bash',
  'bash': 'bash',
  'zsh': 'bash',
  'ps1': 'powershell',
  'md': 'markdown',
  'markdown': 'markdown',
  'diff': 'diff',
  'patch': 'diff',
  'dockerfile': 'dockerfile',
  'makefile': 'makefile',
  'proto': 'protobuf',
  'graphql': 'graphql',
  'conf': 'nginx',
  'env': 'bash',
  'txt': 'plaintext',
  'log': 'plaintext',
  'csv': 'plaintext',
};

const Set<String> kBinaryExtensions = {
  'png', 'jpg', 'jpeg', 'gif', 'webp', 'ico', 'bmp', 'pdf',
  'zip', 'tar', 'gz', 'tgz', '7z', 'rar', 'wasm', 'exe', 'bin', 'mp4', 'mp3', 'wav',
};

class DetectedFileKind {
  const DetectedFileKind({
    required this.isMarkdown,
    required this.isText,
    required this.language,
  });
  final bool isMarkdown;
  final bool isText;
  final String language;
}

DetectedFileKind detectFileKind(String filename, [String contentType = '']) {
  final lower = filename.toLowerCase();
  final base = lower.split('/').last;
  if (base == 'dockerfile') {
    return const DetectedFileKind(isMarkdown: false, isText: true, language: 'dockerfile');
  }
  if (base == 'makefile') {
    return const DetectedFileKind(isMarkdown: false, isText: true, language: 'makefile');
  }
  final dot = base.lastIndexOf('.');
  final ext = dot >= 0 ? base.substring(dot + 1) : '';
  if (kBinaryExtensions.contains(ext)) {
    return const DetectedFileKind(isMarkdown: false, isText: false, language: 'binary');
  }
  final ct = contentType.toLowerCase();
  if (ext == 'md' || ext == 'markdown' || ext == 'mdx' || ct.contains('markdown')) {
    return const DetectedFileKind(isMarkdown: true, isText: true, language: 'markdown');
  }
  if (kExtLanguageMap.containsKey(ext)) {
    return DetectedFileKind(isMarkdown: false, isText: true, language: kExtLanguageMap[ext]!);
  }
  return const DetectedFileKind(isMarkdown: false, isText: true, language: 'plaintext');
}

class CodeDocViewer extends ConsumerStatefulWidget {
  const CodeDocViewer({
    super.key,
    required this.file,
    required this.content,
    this.loading = false,
    this.error,
    this.onDownload,
    this.maxHeight = 420,
  });

  final ArtifactFile file;
  final String content;
  final bool loading;
  final String? error;
  final VoidCallback? onDownload;
  final double maxHeight;

  @override
  ConsumerState<CodeDocViewer> createState() => _CodeDocViewerState();
}

class _CodeDocViewerState extends ConsumerState<CodeDocViewer> {
  String _view = '';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final kind = detectFileKind(widget.file.name, widget.file.contentType);
    final effectiveView = kind.isMarkdown
        ? (_view.isEmpty ? 'rendered' : _view)
        : 'source';
    final highlightTheme = dark ? atomOneDarkTheme : githubTheme;

    if (widget.loading) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(height: 8),
              Text(s.t('loadingFile'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
            ],
          ),
        ),
      );
    }
    if (widget.error != null && widget.error!.isNotEmpty) {
      return ErrorBanner(message: '${s.t('loadFileError')}${widget.error}');
    }
    if (!kind.isText) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: c.controlBg,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file_outlined, size: 28, color: c.textMuted),
            const SizedBox(height: 8),
            Text(
              s.t('binaryNotSupported', {'mime': widget.file.contentType}),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
            if (widget.onDownload != null) ...[
              const SizedBox(height: 10),
              AppButton(
                label: s.t('downloadOriginal'),
                icon: Icons.download_rounded,
                compact: true,
                onPressed: widget.onDownload,
              ),
            ],
          ],
        ),
      );
    }

    final toolbar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.controlBg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(Icons.code_rounded, size: 13, color: c.textMuted),
          const SizedBox(width: 5),
          Text(
            kind.language,
            style: TextStyle(fontSize: 10.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textMuted),
          ),
          const Spacer(),
          if (kind.isMarkdown) ...[
            _toolbarBtn(
              context,
              label: effectiveView == 'rendered' ? s.t('preview') : s.t('edit'),
              icon: Icons.code_rounded,
              onTap: () => setState(() => _view = effectiveView == 'rendered' ? 'source' : 'rendered'),
            ),
            const SizedBox(width: 4),
          ],
          _toolbarBtn(
            context,
            label: s.t('copy'),
            icon: Icons.copy_rounded,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: widget.content));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(s.t('copied')), duration: const Duration(seconds: 1)),
                );
              }
            },
          ),
          if (widget.onDownload != null) ...[
            const SizedBox(width: 4),
            _toolbarBtn(
              context,
              label: s.t('downloadOriginal'),
              icon: Icons.download_rounded,
              onTap: widget.onDownload!,
            ),
          ],
        ],
      ),
    );

    Widget body;
    if (kind.isMarkdown && effectiveView == 'rendered') {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: MarkdownView(data: widget.content),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: HighlightView(
            widget.content.isEmpty ? ' ' : widget.content,
            language: kind.language == 'plaintext' ? null : kind.language,
            theme: highlightTheme,
            padding: const EdgeInsets.all(6),
            textStyle: const TextStyle(fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, fontSize: 11.5, height: 1.5),
          ),
        ),
      );
    }

    return Container(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Flexible(child: body),
        ],
      ),
    );
  }

  Widget _toolbarBtn(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final c = ArborColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(5),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: c.textSecondary),
            const SizedBox(width: 3),
            Text(label, style: TextStyle(fontSize: 10.5, color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

Future<void> downloadArtifactFile(
  BuildContext context,
  WidgetRef ref,
  ArtifactFile file,
) async {
  final s = ref.read(stringsProvider);
  final bytes = await ref.read(workspaceProvider.notifier).fetchFileBytes(file.id);
  if (!context.mounted) return;
  try {
    await FilePicker.platform.saveFile(
      dialogTitle: file.name,
      fileName: file.name,
      bytes: Uint8List.fromList(bytes),
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${s.t('apiErrorPrefix')}$e')),
      );
    }
  }
}

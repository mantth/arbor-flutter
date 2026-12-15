import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';

class _TimelineItem {
  _TimelineItem({
    required this.type,
    required this.text,
    this.title = '',
    this.status = '',
    this.toolKind = '',
    this.rawInput,
    this.rawOutput,
    this.delta = false,
  });

  final String type; // message | thought | tool | plan | stderr | system
  String text;
  String title;
  String status;
  String toolKind;
  dynamic rawInput;
  dynamic rawOutput;
  bool delta;
}

String _resolveKind(RunLogChunk c) {
  final k = c.kind.toLowerCase();
  if (k == 'message' ||
      k == 'thought' ||
      k == 'tool' ||
      k == 'plan' ||
      k == 'system' ||
      k == 'stderr') {
    return k;
  }
  if (c.text.startsWith('[thought]')) return 'thought';
  if (c.text.startsWith('[tool]')) return 'tool';
  if (c.text.startsWith('[plan]')) return 'plan';
  if (c.stream == 'stderr') return 'stderr';
  if (c.stream == 'system') return 'system';
  return 'message';
}

String _cleanPrefix(String raw) {
  for (final p in const [
    '[thought] ',
    '[tool] ',
    '[plan] ',
    '[assistant] ',
    '[result] ',
    '[codex] ',
  ]) {
    if (raw.startsWith(p)) return raw.substring(p.length);
  }
  return raw;
}

List<_TimelineItem> _buildTimeline(List<RunLogChunk> chunks) {
  final items = <_TimelineItem>[];
  final toolIndex = <String, int>{};

  for (final chunk in chunks) {
    final type = _resolveKind(chunk);
    final text = _cleanPrefix(chunk.text);

    if (type == 'message' || type == 'thought') {
      if (text.isEmpty) continue;
      final isDelta = chunk.meta?['delta'] == true;
      if (items.isNotEmpty && items.last.type == type) {
        final last = items.last;
        if (type == 'thought' || (last.delta && isDelta)) {
          last.text += text;
        } else {
          last.text += (last.text.isNotEmpty ? '\n' : '') + text;
        }
        last.delta = isDelta;
        continue;
      }
      items.add(_TimelineItem(type: type, text: text, delta: isDelta));
      continue;
    }

    if (type == 'tool') {
      final meta = chunk.meta;
      final callId = (meta?['tool_call_id'] ?? meta?['toolCallId'])?.toString() ?? '';
      final title = (meta?['title']?.toString() ?? '').isNotEmpty
          ? meta!['title'].toString()
          : text;
      final status = meta?['status']?.toString() ?? '';
      final toolKind = (meta?['tool_kind'] ?? meta?['toolKind'])?.toString() ?? '';
      final rawInput = meta?['raw_input'] ?? meta?['rawInput'];
      final rawOutput = meta?['raw_output'] ?? meta?['rawOutput'];

      final key = callId.isNotEmpty ? callId : title;
      final existing = key.isNotEmpty ? toolIndex[key] : null;
      if (existing != null) {
        final item = items[existing];
        if (title.isNotEmpty) item.title = title;
        if (status.isNotEmpty) item.status = status;
        if (toolKind.isNotEmpty) item.toolKind = toolKind;
        if (rawInput != null) item.rawInput = rawInput;
        if (rawOutput != null) item.rawOutput = rawOutput;
        continue;
      }
      if (key.isNotEmpty) toolIndex[key] = items.length;
      items.add(
        _TimelineItem(
          type: 'tool',
          text: text,
          title: title.isNotEmpty ? title : toolKind,
          status: status,
          toolKind: toolKind,
          rawInput: rawInput,
          rawOutput: rawOutput,
        ),
      );
      continue;
    }

    if (text.isEmpty) continue;
    items.add(_TimelineItem(type: type, text: text));
  }
  return items;
}

class RunLogTimeline extends StatelessWidget {
  const RunLogTimeline({
    super.key,
    required this.chunks,
    required this.strings,
    this.compact = false,
    this.dark = false,
  });

  final List<RunLogChunk> chunks;
  final S strings;
  final bool compact;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final items = _buildTimeline(chunks);
    if (items.isEmpty) return const SizedBox.shrink();

    final visible = compact && items.length > 6
        ? items.sublist(items.length - 6)
        : items;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _TimelineRow(item: visible[i], strings: strings, dark: dark),
        ],
      ],
    );
  }
}

class _TimelineRow extends StatefulWidget {
  const _TimelineRow({required this.item, required this.strings, this.dark = false});

  final _TimelineItem item;
  final S strings;
  final bool dark;

  @override
  State<_TimelineRow> createState() => _TimelineRowState();
}

class _TimelineRowState extends State<_TimelineRow> {
  bool _expanded = false;

  String _formatJson(dynamic v) {
    if (v is String) return v;
    try {
      return const JsonEncoder.withIndent('  ').convert(v);
    } catch (_) {
      return v.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = ATeamColors.of(context);
    final isDark = widget.dark || Theme.of(context).brightness == Brightness.dark;
    final c = isDark
        ? ATeamColors.dark
        : base;
    final item = widget.item;

    if (item.type == 'tool') {
      final hasDetails = item.rawInput != null || item.rawOutput != null;
      final statusColor = switch (item.status) {
        'completed' => c.emerald,
        'failed' || 'canceled' || 'cancelled' => c.rose,
        _ => c.accent,
      };
      return Container(
        decoration: BoxDecoration(
          color: c.controlBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: hasDetails
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      item.status == 'completed'
                          ? Icons.check_circle_outline_rounded
                          : item.status == 'failed'
                              ? Icons.cancel_outlined
                              : Icons.build_outlined,
                      size: 13.5,
                      color: statusColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.title.isNotEmpty ? item.title : widget.strings.toolCall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (item.status.isNotEmpty)
                      Text(
                        item.status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    if (hasDetails) ...[
                      const SizedBox(width: 4),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: c.textMuted,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_expanded && hasDetails)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: SelectableText(
                  [
                    if (item.rawInput != null) _formatJson(item.rawInput),
                    if (item.rawOutput != null) _formatJson(item.rawOutput),
                  ].join('\n---\n'),
                  style: TextStyle(
                    fontFamily: ATeamFonts.mono,
                    fontFamilyFallback: ATeamFonts.monoFallback,
                    fontSize: 11,
                    color: c.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (item.type == 'thought') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: c.controlBg.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.psychology_outlined, size: 13, color: c.textMuted),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                item.text,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (item.type == 'stderr') {
      return Text(
        item.text,
        style: TextStyle(
          fontFamily: ATeamFonts.mono,
          fontFamilyFallback: ATeamFonts.monoFallback,
          fontSize: 11,
          color: c.rose,
        ),
      );
    }

    return Text(
      item.text,
      style: TextStyle(
        fontSize: 12,
        height: 1.45,
        color: c.textPrimary,
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/xterm.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../../services/arbor_ws.dart';
import '../widgets/app_components.dart';

const _kTerminalShellKey = 'arbor.terminal_shell_id';

class TerminalPanel extends ConsumerStatefulWidget {
  const TerminalPanel({
    super.key,
    required this.teamId,
    this.agentId,
    this.agent,
    this.compact = false,
    this.hideHeader = false,
  });

  final String teamId;
  final String? agentId;
  final Agent? agent;
  final bool compact;
  final bool hideHeader;

  bool get shell => agentId == null || agentId!.isEmpty;

  @override
  ConsumerState<TerminalPanel> createState() => _TerminalPanelState();
}

class _TerminalPanelState extends ConsumerState<TerminalPanel> {
  late Terminal _terminal;
  ArborTerminalSocket? _socket;
  Timer? _statusTimer;
  Timer? _resizeDebounce;

  List<TerminalShell> _shells = const [];
  String _shellId = '';
  bool _connected = false;
  bool _running = false;
  String? _error;
  String? _command;
  int? _exitCode;
  bool _exited = false;
  int _sessionNonce = 0;

  @override
  void initState() {
    super.initState();
    _terminal = _buildTerminal();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Terminal _buildTerminal() {
    return Terminal(
      maxLines: 3000,
      onOutput: (data) {
        if (_connected) _socket?.send({'type': 'input', 'data': data});
      },
      onResize: (width, height, pixelWidth, pixelHeight) {
        if (!_connected) return;
        _resizeDebounce?.cancel();
        _resizeDebounce = Timer(const Duration(milliseconds: 120), () {
          _socket?.send({'type': 'resize', 'cols': width, 'rows': height});
        });
      },
    );
  }

  Future<void> _initialize() async {
    if (widget.shell) {
      await _loadShells();
    } else {
      _refreshAgentStatus();
      _statusTimer = Timer.periodic(
        const Duration(seconds: 4),
        (_) => _refreshAgentStatus(),
      );
    }
    if (mounted) _connect();
  }

  Future<void> _loadShells() async {
    final api = ref.read(arborApiProvider);
    if (api == null) {
      return;
    }
    try {
      final info = await api.listTerminalShells();
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kTerminalShellKey) ?? '';
      final available = info.shells.where((s) => s.available).toList();
      final resolved = available.any((s) => s.id == saved)
          ? saved
          : (info.defaultId.isNotEmpty ? info.defaultId : (available.isNotEmpty ? available.first.id : ''));
      if (!mounted) return;
      setState(() {
        _shells = info.shells;
        _shellId = resolved;
      });
    } catch (_) {
      // shell discovery is best-effort
    }
  }

  Future<void> _refreshAgentStatus() async {
    final api = ref.read(arborApiProvider);
    final teamId = ref.read(workspaceProvider).selectedTeamId ?? widget.teamId;
    if (api == null) return;
    try {
      final list = await api.listAgentTerminals(teamId);
      if (!mounted) return;
      final found = list.where((s) => s.agentId == widget.agentId).toList();
      if (found.isNotEmpty) {
        final status = found.first;
        setState(() {
          _running = status.running;
          _command = status.command;
          _exitCode = status.exitCode;
          _exited = status.exitedAt != null;
          if (status.error.isNotEmpty) _error = status.error;
        });
      }
    } catch (_) {
      // best-effort status polling
    }
  }

  void _connect() {
    final profile = ref.read(serverStoreProvider).activeProfile;
    if (profile == null) return;
    _disposeSocket();
    final teamId = ref.read(workspaceProvider).selectedTeamId ?? widget.teamId;
    final socket = ArborTerminalSocket(
      profile: profile,
      teamId: teamId,
      agentId: widget.shell ? null : widget.agentId,
      shellId: widget.shell ? _shellId : null,
      onEvent: _handleEvent,
      onStatusChanged: (connected) {
        if (!mounted) return;
        setState(() {
          _connected = connected;
        });
        if (connected) _sendResize();
      },
    );
    _socket = socket;
    socket.connect();
  }

  void _disposeSocket() {
    _resizeDebounce?.cancel();
    _socket?.dispose();
    _socket = null;
  }

  void _sendResize() {
    _socket?.send({
      'type': 'resize',
      'cols': _terminal.viewWidth > 0 ? _terminal.viewWidth : 120,
      'rows': _terminal.viewHeight > 0 ? _terminal.viewHeight : 32,
    });
  }

  void _handleEvent(Map<String, dynamic> ev) {
    final type = ev['type']?.toString() ?? '';
    final statusRaw = ev['status'];
    if (type == 'state' && statusRaw is Map) {
      final status = AgentTerminalStatus.fromJson(Map<String, dynamic>.from(statusRaw));
      if (status.running) {
        _terminal.write('\x1bc');
      }
      if (mounted) {
        setState(() {
          _running = status.running;
          _command = status.command;
          _exitCode = status.exitCode;
          _exited = status.exitedAt != null;
          if (status.error.isNotEmpty) _error = status.error;
        });
      }
      return;
    }
    if (type == 'history' && ev['data'] is String) {
      final text = _decode(ev['data'] as String);
      _terminal.write('\x1bc$text');
      return;
    }
    if (type == 'output' && ev['data'] is String) {
      _terminal.write(_decode(ev['data'] as String));
      return;
    }
    if (type == 'exit') {
      if (statusRaw is Map) {
        final status = AgentTerminalStatus.fromJson(Map<String, dynamic>.from(statusRaw));
        if (mounted) {
          setState(() {
            _running = status.running;
            _exitCode = status.exitCode ?? (ev['exit_code'] is num ? (ev['exit_code'] as num).toInt() : null);
            _exited = true;
          });
        }
      } else if (mounted) {
        setState(() {
          _running = false;
          _exited = true;
          if (ev['exit_code'] is num) _exitCode = (ev['exit_code'] as num).toInt();
        });
      }
      final isZh = ref.read(stringsProvider).isZh;
      final code = _exitCode;
      _terminal.write(
        '\r\n\x1b[90m[${isZh ? '进程已退出' : 'process exited'}${code != null ? ' · code $code' : ''}]\x1b[0m\r\n',
      );
      if (!widget.shell) _refreshAgentStatus();
      return;
    }
    if (type == 'error') {
      if (mounted) setState(() => _error = ev['error']?.toString());
    }
  }

  String _decode(String data) {
    try {
      return utf8.decode(base64Decode(data), allowMalformed: true);
    } catch (_) {
      return '';
    }
  }

  void _start({bool restart = false}) {
    setState(() {
      _error = null;
      _exited = false;
    });
    _socket?.send({
      'type': restart ? 'restart' : 'start',
      'cols': _terminal.viewWidth > 0 ? _terminal.viewWidth : 120,
      'rows': _terminal.viewHeight > 0 ? _terminal.viewHeight : 32,
    });
  }

  Future<void> _stop() async {
    final s = ref.read(stringsProvider);
    final ok = await showAppConfirm(
      context,
      title: s.t('terminalStop'),
      message: s.t('terminalConfirmStop'),
      confirmLabel: s.t('terminalStop'),
      cancelLabel: s.cancel,
      danger: true,
    );
    if (ok) _socket?.send({'type': 'stop'});
  }

  void _clear() {
    _terminal.write('\x1b[2J\x1b[H');
  }

  void _reconnect() {
    setState(() {
      _error = null;
      _sessionNonce++;
    });
    _disposeSocket();
    _connect();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _disposeSocket();
    super.dispose();
  }

  TerminalTheme _terminalTheme(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF0B0B0C) : const Color(0xFFFFFFFF);
    final fg = dark ? const Color(0xFFE5E7EB) : const Color(0xFF1F2937);
    return dark
        ? TerminalTheme(
            cursor: const Color(0xFFB3C5DF),
            selection: const Color(0xFF334155),
            foreground: fg,
            background: bg,
            black: const Color(0xFF1F2937),
            red: const Color(0xFFF87171),
            green: const Color(0xFF34D399),
            yellow: const Color(0xFFFBBF24),
            blue: const Color(0xFF60A5FA),
            magenta: const Color(0xFFC084FC),
            cyan: const Color(0xFF22D3EE),
            white: const Color(0xFFE5E7EB),
            brightBlack: const Color(0xFF6B7280),
            brightRed: const Color(0xFFFCA5A5),
            brightGreen: const Color(0xFF6EE7B7),
            brightYellow: const Color(0xFFFDE68A),
            brightBlue: const Color(0xFF93C5FD),
            brightMagenta: const Color(0xFFD8B4FE),
            brightCyan: const Color(0xFF67E8F9),
            brightWhite: const Color(0xFFF9FAFB),
            searchHitBackground: const Color(0xFFFFFF2B),
            searchHitBackgroundCurrent: const Color(0xFF31FF26),
            searchHitForeground: const Color(0xFF000000),
          )
        : TerminalTheme(
            cursor: const Color(0xFF5272A2),
            selection: const Color(0xFFD5E0EE),
            foreground: fg,
            background: bg,
            black: const Color(0xFF111827),
            red: const Color(0xFFDC2626),
            green: const Color(0xFF059669),
            yellow: const Color(0xFFB45309),
            blue: const Color(0xFF2563EB),
            magenta: const Color(0xFF9333EA),
            cyan: const Color(0xFF0891B2),
            white: const Color(0xFFF9FAFB),
            brightBlack: const Color(0xFF6B7280),
            brightRed: const Color(0xFFEF4444),
            brightGreen: const Color(0xFF10B981),
            brightYellow: const Color(0xFFD97706),
            brightBlue: const Color(0xFF3B82F6),
            brightMagenta: const Color(0xFFA855F7),
            brightCyan: const Color(0xFF06B6D4),
            brightWhite: const Color(0xFFFFFFFF),
            searchHitBackground: const Color(0xFFFFFF2B),
            searchHitBackgroundCurrent: const Color(0xFF31FF26),
            searchHitForeground: const Color(0xFF000000),
          );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = ArborColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final agent = widget.agent;
    final title = widget.shell
        ? s.t('terminalShellTitle')
        : (agent != null && agent.name.isNotEmpty
            ? '${agent.name} · ${runtimeLabel(agent.agentRuntimeType, s.isZh)}'
            : (s.t('navTerminal')));

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(widget.compact ? 0 : AppRadius.xxl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (!widget.hideHeader)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
              child: Row(
                children: [
                  Icon(Icons.terminal_rounded, size: 16, color: c.textMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.shell && _shells.where((e) => e.available).length > 1)
                    AppSelect<String>(
                      value: _shells.any((e) => e.id == _shellId) ? _shellId : '',
                      dense: true,
                      width: 110,
                      options: [
                        for (final shell in _shells.where((e) => e.available))
                          AppSelectOption(value: shell.id, label: shell.label),
                      ],
                      onChanged: (value) async {
                        setState(() => _shellId = value);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString(_kTerminalShellKey, value);
                        _reconnect();
                      },
                    ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: (_running ? c.emerald : c.textMuted).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      _running
                          ? s.t('terminalStatusRunning')
                          : (_exited ? s.t('terminalStatusExited') : s.t('terminalStatusStopped')),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _running ? c.emerald : c.textMuted,
                      ),
                    ),
                  ),
                  if (_running) ...[
                    const SizedBox(width: 4),
                    AppIconButton(
                      icon: Icons.restart_alt_rounded,
                      tooltip: s.t('terminalRestart'),
                      onTap: () => _start(restart: true),
                    ),
                    AppIconButton(
                      icon: Icons.stop_circle_outlined,
                      tooltip: s.t('terminalStop'),
                      color: c.rose,
                      onTap: _stop,
                    ),
                  ] else ...[
                    const SizedBox(width: 4),
                    AppIconButton(
                      icon: _exited ? Icons.restart_alt_rounded : Icons.play_arrow_rounded,
                      tooltip: _exited ? s.t('terminalRestart') : s.t('terminalStart'),
                      color: c.accent,
                      onTap: () => _start(restart: _exited),
                    ),
                  ],
                  AppIconButton(
                    icon: Icons.cleaning_services_outlined,
                    tooltip: s.t('terminalClear'),
                    onTap: _clear,
                  ),
                  if (!_connected)
                    AppIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: s.t('terminalReconnect'),
                      onTap: _reconnect,
                    ),
                ],
              ),
            ),
          if (_error != null && _error!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
              child: ErrorBanner(message: _error!),
            ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: dark ? const Color(0xFF0B0B0C) : Colors.white,
                    child: TerminalView(
                      _terminal,
                      key: ValueKey('term-${widget.agentId ?? 'shell'}-$_shellId-$_sessionNonce'),
                      theme: _terminalTheme(context),
                      textStyle: const TerminalStyle(
                        fontSize: 13,
                        fontFamily: ArborFonts.mono,
                        fontFamilyFallback: ArborFonts.monoFallback,
                      ),
                      padding: const EdgeInsets.all(8),
                      autofocus: false,
                      deleteDetection: true,
                    ),
                  ),
                ),
                if (!_connected)
                  Positioned.fill(
                    child: ColoredBox(
                      color: c.surface.withValues(alpha: 0.85),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off_rounded, size: 24, color: c.textMuted),
                            const SizedBox(height: 6),
                            Text(
                              s.t('terminalDisconnected'),
                              style: TextStyle(fontSize: 11.5, color: c.textMuted),
                            ),
                            const SizedBox(height: 8),
                            AppButton(
                              label: s.t('terminalReconnect'),
                              icon: Icons.refresh_rounded,
                              compact: true,
                              onPressed: _reconnect,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (!_running)
                  Positioned.fill(
                    child: ColoredBox(
                      color: c.surface.withValues(alpha: 0.82),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.terminal_rounded, size: 28, color: c.textMuted.withValues(alpha: 0.6)),
                            if (_exited && _exitCode != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                s.t('terminalExitedCode', {'code': _exitCode}),
                                style: TextStyle(fontSize: 11.5, color: c.textMuted),
                              ),
                            ],
                            const SizedBox(height: 8),
                            AppButton(
                              label: _exited ? s.t('terminalRestart') : s.t('terminalStart'),
                              icon: _exited ? Icons.restart_alt_rounded : Icons.play_arrow_rounded,
                              compact: true,
                              onPressed: () => _start(restart: _exited),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_command != null && _command!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _command!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

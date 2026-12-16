import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/server_profile.dart';

typedef ArborWsEventHandler = void Function(String type, dynamic payload);
typedef ArborWsStatusHandler = void Function(bool connected);

class ArborWebSocket {
  ArborWebSocket({
    required this.profile,
    required this.teamId,
    required this.onEvent,
    required this.onStatusChanged,
  });

  final ServerProfile profile;
  final String teamId;
  final ArborWsEventHandler onEvent;
  final ArborWsStatusHandler onStatusChanged;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnectTimer;
  bool _closed = false;

  Uri _buildUri() {
    final base = Uri.parse(profile.normalizedBaseUrl);
    final wsScheme = base.scheme == 'https' ? 'wss' : 'ws';
    return base.replace(
      scheme: wsScheme,
      path: '${base.path}/api/v1/ws',
      queryParameters: {
        'team_id': teamId,
        if (profile.token.trim().isNotEmpty) 'token': profile.token.trim(),
      },
    );
  }

  void connect() {
    if (_closed) return;
    _cleanupSocket();
    try {
      final channel = WebSocketChannel.connect(_buildUri());
      _channel = channel;
      onStatusChanged(true);
      _sub = channel.stream.listen(
        (raw) {
          if (raw is! String) return;
          try {
            final parsed = jsonDecode(raw);
            if (parsed is Map<String, dynamic>) {
              final type = (parsed['type'] as String?) ?? '';
              onEvent(type, parsed['payload']);
            }
          } catch (_) {
            // ignore malformed event frames
          }
        },
        onError: (_) {
          onStatusChanged(false);
          _scheduleReconnect();
        },
        onDone: () {
          onStatusChanged(false);
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (_) {
      onStatusChanged(false);
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_closed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), connect);
  }

  void _cleanupSocket() {
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _closed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanupSocket();
  }
}

typedef TerminalEventHandler = void Function(Map<String, dynamic> event);
typedef TerminalStatusHandler = void Function(bool connected);

/// WebSocket client for persistent agent terminals and generic local shells.
class ArborTerminalSocket {
  ArborTerminalSocket({
    required this.profile,
    required this.teamId,
    this.agentId,
    this.shellId,
    required this.onEvent,
    required this.onStatusChanged,
  });

  final ServerProfile profile;
  final String teamId;
  final String? agentId;
  final String? shellId;
  final TerminalEventHandler onEvent;
  final TerminalStatusHandler onStatusChanged;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  bool _closed = false;

  Uri _buildUri() {
    final base = Uri.parse(profile.normalizedBaseUrl);
    final wsScheme = base.scheme == 'https' ? 'wss' : 'ws';
    final path = agentId != null && agentId!.isNotEmpty
        ? '${base.path}/api/v1/teams/${Uri.encodeComponent(teamId)}/agents/${Uri.encodeComponent(agentId!)}/terminal'
        : '${base.path}/api/v1/teams/${Uri.encodeComponent(teamId)}/terminal';
    final query = <String, String>{
      if (profile.token.trim().isNotEmpty) 'token': profile.token.trim(),
      if (shellId != null && shellId!.isNotEmpty) 'shell': shellId!,
    };
    return base.replace(scheme: wsScheme, path: path, queryParameters: query);
  }

  void connect() {
    if (_closed) return;
    _cleanup();
    try {
      final channel = WebSocketChannel.connect(_buildUri());
      _channel = channel;
      onStatusChanged(true);
      _sub = channel.stream.listen(
        (raw) {
          if (raw is! String) return;
          try {
            final parsed = jsonDecode(raw);
            if (parsed is Map) {
              onEvent(Map<String, dynamic>.from(parsed));
            }
          } catch (_) {
            // ignore malformed frame
          }
        },
        onError: (_) {
          onStatusChanged(false);
          _cleanup();
        },
        onDone: () {
          onStatusChanged(false);
          _cleanup();
        },
        cancelOnError: true,
      );
    } catch (_) {
      onStatusChanged(false);
    }
  }

  void send(Map<String, dynamic> message) {
    try {
      _channel?.sink.add(jsonEncode(message));
    } catch (_) {
      // ignore send on closed socket
    }
  }

  void _cleanup() {
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _closed = true;
    _cleanup();
  }
}

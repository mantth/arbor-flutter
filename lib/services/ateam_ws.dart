import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/server_profile.dart';

typedef ATeamWsEventHandler = void Function(String type, dynamic payload);
typedef ATeamWsStatusHandler = void Function(bool connected);

class ATeamWebSocket {
  ATeamWebSocket({
    required this.profile,
    required this.teamId,
    required this.onEvent,
    required this.onStatusChanged,
  });

  final ServerProfile profile;
  final String teamId;
  final ATeamWsEventHandler onEvent;
  final ATeamWsStatusHandler onStatusChanged;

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

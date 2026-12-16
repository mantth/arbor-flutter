import 'package:arbor_flutter/app.dart';
import 'package:arbor_flutter/core/server_profile.dart';
import 'package:arbor_flutter/models/models.dart';
import 'package:arbor_flutter/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ServerProfile normalizes URL and round-trips JSON list', () {
    const profile = ServerProfile(
      id: 'srv-1',
      name: 'Local',
      baseUrl: '192.168.1.10:8090///',
      token: 'secret',
    );
    expect(profile.normalizedBaseUrl, 'http://192.168.1.10:8090');

    final encoded = ServerProfile.encodeList([profile]);
    final decoded = ServerProfile.decodeList(encoded);
    expect(decoded.length, 1);
    expect(decoded.first.id, 'srv-1');
    expect(decoded.first.token, 'secret');
  });

  test('Domain models parse DM and Group sessions', () {
    final dm = DMSession.fromJson({
      'id': 'dm-1',
      'team_id': 't-1',
      'agent_id': 'a-1',
      'title': 'Review',
      'runtime_session_id': 'acp-123',
    });
    expect(dm.id, 'dm-1');
    expect(dm.runtimeSessionId, 'acp-123');

    final gs = GroupSession.fromJson({
      'id': 'gs-1',
      'team_id': 't-1',
      'group_id': 'g-1',
      'title': 'Sprint',
      'agent_sessions': {'a-1': 'acp-1', 'a-2': 'acp-2'},
    });
    expect(gs.agentSessions['a-1'], 'acp-1');
    expect(gs.agentSessions['a-2'], 'acp-2');

    final file = ArtifactFile.fromJson({
      'id': 'f-1',
      'team_id': 't-1',
      'name': 'spec.md',
      'size_bytes': 2048,
      'uploader_name': 'Alice',
    });
    expect(file.name, 'spec.md');
    expect(file.sizeBytes, 2048);
  });

  testWidgets('ArborApp renders ConnectScreen when no server is active',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const ArborApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arbor Hub'), findsOneWidget);
    expect(find.text('连接到 Arbor 服务器'), findsOneWidget);
  });
}

import 'package:dio/dio.dart';

import '../core/server_profile.dart';
import '../models/models.dart';

class ATeamApiException implements Exception {
  ATeamApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ATeamApi {
  ATeamApi(this.profile)
      : _dio = Dio(
          BaseOptions(
            baseUrl: profile.normalizedBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 20),
            headers: {
              'Content-Type': 'application/json',
              if (profile.token.trim().isNotEmpty)
                'Authorization': 'Bearer ${profile.token.trim()}',
            },
          ),
        );

  final ServerProfile profile;
  final Dio _dio;

  Future<T> _wrap<T>(Future<Response<dynamic>> Function() call, T Function(dynamic data) parse) async {
    try {
      final resp = await call();
      return parse(resp.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      if (data is Map && data['error'] is String && (data['error'] as String).isNotEmpty) {
        throw ATeamApiException(data['error'] as String, statusCode: status);
      }
      throw ATeamApiException(e.message ?? 'Network error', statusCode: status);
    }
  }

  Future<HealthInfo> health() {
    return _wrap(
      () => _dio.get('/api/v1/health'),
      (data) => HealthInfo.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<Map<String, dynamic>> me() {
    return _wrap(
      () => _dio.get('/api/v1/me'),
      (data) => Map<String, dynamic>.from(data as Map),
    );
  }

  Future<List<Team>> listTeams() {
    return _wrap(
      () => _dio.get('/api/v1/teams'),
      (data) => ((data as Map)['teams'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Team.fromJson)
          .toList(),
    );
  }

  Future<List<Project>> listProjects(String teamId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/projects'),
      (data) => ((data as Map)['projects'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Project.fromJson)
          .toList(),
    );
  }

  Future<List<Agent>> listAgents(String teamId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/agents'),
      (data) => ((data as Map)['agents'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Agent.fromJson)
          .toList(),
    );
  }

  Future<Agent> resetAgentSharedSession(String teamId, String agentId) {
    return _wrap(
      () => _dio.patch('/api/v1/teams/$teamId/agents/$agentId', data: {'session_id': ''}),
      (data) => Agent.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<List<ChatGroup>> listChatGroups(String teamId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/groups'),
      (data) => ((data as Map)['groups'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ChatGroup.fromJson)
          .toList(),
    );
  }

  // ---------- DM Sessions ----------

  Future<List<DMSession>> listDMSessions(String teamId, {String? agentId}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/dm-sessions',
        queryParameters: {
          if (agentId != null && agentId.isNotEmpty) 'agent_id': agentId,
        },
      ),
      (data) => ((data as Map)['dm_sessions'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DMSession.fromJson)
          .toList(),
    );
  }

  Future<DMSession> createDMSession(String teamId, String agentId, {String title = ''}) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/agents/$agentId/dm-sessions',
        data: {'title': title},
      ),
      (data) => DMSession.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<DMSession> resetDMSession(String teamId, String sessionId) {
    return _wrap(
      () => _dio.post('/api/v1/teams/$teamId/dm-sessions/$sessionId/reset'),
      (data) => DMSession.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteDMSession(String teamId, String sessionId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/dm-sessions/$sessionId'),
      (_) {},
    );
  }

  // ---------- Group Sessions ----------

  Future<List<GroupSession>> listGroupSessions(String teamId, {String? groupId}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/group-sessions',
        queryParameters: {
          if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
        },
      ),
      (data) => ((data as Map)['group_sessions'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(GroupSession.fromJson)
          .toList(),
    );
  }

  Future<GroupSession> createGroupSession(String teamId, String groupId, {String title = ''}) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/groups/$groupId/sessions',
        data: {'title': title},
      ),
      (data) => GroupSession.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<GroupSession> resetGroupSessionAgent(String teamId, String sessionId, String agentId) {
    return _wrap(
      () => _dio.post('/api/v1/teams/$teamId/group-sessions/$sessionId/agents/$agentId/reset'),
      (data) => GroupSession.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteGroupSession(String teamId, String sessionId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/group-sessions/$sessionId'),
      (_) {},
    );
  }

  // ---------- Messages ----------

  Future<List<ChatMessage>> listMessages(
    String teamId, {
    int limit = 40,
    int? beforeSeq,
    String? groupId,
    String? groupSessionId,
    String? dmSessionId,
    String? project,
    String? kind,
    String? query,
  }) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/messages',
        queryParameters: {
          'limit': limit,
          if (beforeSeq != null && beforeSeq > 0) 'before_seq': beforeSeq,
          if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
          if (groupSessionId != null && groupSessionId.isNotEmpty)
            'group_session_id': groupSessionId,
          if (dmSessionId != null && dmSessionId.isNotEmpty) 'dm_session_id': dmSessionId,
          if (project != null && project.isNotEmpty) 'project': project,
          if (kind != null && kind.isNotEmpty && kind != 'all') 'kind': kind,
          if (query != null && query.isNotEmpty) 'q': query,
        },
      ),
      (data) => ((data as Map)['messages'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList(),
    );
  }

  Future<ChatMessage> sendMessage(
    String teamId, {
    required String targetType,
    List<String>? targetAgentIds,
    String? groupId,
    String? groupSessionId,
    String? dmSessionId,
    String? project,
    String kind = 'task',
    String title = '',
    required String body,
    String? parentId,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/messages',
        data: {
          'target_type': targetType,
          if (targetAgentIds != null && targetAgentIds.isNotEmpty)
            'target_agent_ids': targetAgentIds,
          if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
          if (groupSessionId != null && groupSessionId.isNotEmpty)
            'group_session_id': groupSessionId,
          if (dmSessionId != null && dmSessionId.isNotEmpty) 'dm_session_id': dmSessionId,
          if (project != null && project.isNotEmpty) 'project': project,
          'kind': kind,
          'title': title,
          'body': body,
          if (parentId != null && parentId.isNotEmpty) 'parent_id': parentId,
        },
      ),
      (data) => ChatMessage.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  // ---------- Approvals & Runs ----------

  Future<List<Approval>> listApprovals(String teamId, {String status = 'all'}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/approvals',
        queryParameters: {'status': status},
      ),
      (data) => ((data as Map)['approvals'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Approval.fromJson)
          .toList(),
    );
  }

  Future<void> reviewApproval(
    String teamId,
    String approvalId, {
    required String decision,
    String note = '',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/approvals/$approvalId/review',
        data: {'decision': decision, 'note': note},
      ),
      (_) {},
    );
  }

  Future<List<AgentRun>> listAgentRuns(String teamId, {int limit = 25}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/runs',
        queryParameters: {'limit': limit},
      ),
      (data) => ((data as Map)['runs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AgentRun.fromJson)
          .toList(),
    );
  }

  Future<String> getRunLogs(String teamId, String runId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/runs/$runId/logs'),
      (data) {
        if (data is Map && data['logs'] is String) {
          return data['logs'] as String;
        }
        return data?.toString() ?? '';
      },
    );
  }

  // ---------- Teams CRUD ----------

  Future<Team> createTeam({required String name, String description = ''}) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams',
        data: {'name': name, 'description': description},
      ),
      (data) => Team.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<Team> updateTeam(
    String teamId, {
    required String name,
    String description = '',
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId',
        data: {'name': name, 'description': description},
      ),
      (data) => Team.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteTeam(String teamId) {
    return _wrap(() => _dio.delete('/api/v1/teams/$teamId'), (_) {});
  }

  // ---------- Projects CRUD ----------

  Future<Project> createProject(
    String teamId, {
    required String name,
    String key = '',
    String description = '',
    String workingDir = '',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/projects',
        data: {
          'name': name,
          if (key.isNotEmpty) 'key': key,
          'description': description,
          'working_dir': workingDir,
        },
      ),
      (data) => Project.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<Project> updateProject(
    String teamId,
    String projectId, {
    required String name,
    String description = '',
    String workingDir = '',
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/projects/$projectId',
        data: {
          'name': name,
          'description': description,
          'working_dir': workingDir,
        },
      ),
      (data) => Project.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteProject(String teamId, String projectId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/projects/$projectId'),
      (_) {},
    );
  }

  // ---------- Chat Groups CRUD ----------

  Future<ChatGroup> createChatGroup(
    String teamId, {
    required String name,
    String description = '',
    required List<String> memberAgentIds,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/groups',
        data: {
          'name': name,
          'description': description,
          'member_agent_ids': memberAgentIds,
        },
      ),
      (data) => ChatGroup.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<ChatGroup> updateChatGroup(
    String teamId,
    String groupId, {
    required String name,
    String description = '',
    required List<String> memberAgentIds,
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/groups/$groupId',
        data: {
          'name': name,
          'description': description,
          'member_agent_ids': memberAgentIds,
        },
      ),
      (data) => ChatGroup.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteChatGroup(String teamId, String groupId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/groups/$groupId'),
      (_) {},
    );
  }

  // ---------- Agents CRUD ----------

  Future<Agent> createAgent(
    String teamId, {
    required String name,
    required String role,
    String project = '',
    String description = '',
    String approvalMode = 'auto',
    String approverScope = 'human',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/agents',
        data: {
          'name': name,
          'role': role,
          if (project.isNotEmpty) 'project': project,
          'description': description,
          'approval_mode': approvalMode,
          'approver_scope': approverScope,
        },
      ),
      (data) => Agent.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<Agent> updateAgent(
    String teamId,
    String agentId, {
    required String name,
    required String role,
    String project = '',
    String description = '',
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/agents/$agentId',
        data: {
          'name': name,
          'role': role,
          'project': project,
          'description': description,
        },
      ),
      (data) => Agent.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteAgent(String teamId, String agentId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/agents/$agentId'),
      (_) {},
    );
  }

  // ---------- File Vault ----------

  Future<List<ArtifactFile>> listFiles(String teamId, {String? query}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/files',
        queryParameters: {
          if (query != null && query.isNotEmpty) 'q': query,
        },
      ),
      (data) => ((data as Map)['files'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ArtifactFile.fromJson)
          .toList(),
    );
  }

  Future<String> getFileContent(String teamId, String fileId) {
    return _wrap(
      () => _dio.get<String>(
        '/api/v1/teams/$teamId/files/$fileId/content',
        options: Options(responseType: ResponseType.plain),
      ),
      (data) => data?.toString() ?? '',
    );
  }

  Future<ArtifactFile> createTextFile(
    String teamId, {
    required String name,
    required String content,
    String description = '',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/files',
        data: {
          'name': name,
          'content': content,
          'description': description,
          'content_type': 'text/plain',
        },
      ),
      (data) => ArtifactFile.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteFile(String teamId, String fileId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/files/$fileId'),
      (_) {},
    );
  }
}

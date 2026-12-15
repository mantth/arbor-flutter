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
  ATeamApi(this.profile, {this.actorName = ''})
      : _dio = Dio(
          BaseOptions(
            baseUrl: profile.normalizedBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 30),
            headers: {
              'Content-Type': 'application/json',
              if (profile.token.trim().isNotEmpty)
                'Authorization': 'Bearer ${profile.token.trim()}',
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (actorName.trim().isNotEmpty) {
            options.headers['X-Actor-Name'] = actorName.trim();
          }
          handler.next(options);
        },
      ),
    );
  }

  final ServerProfile profile;
  final Dio _dio;
  String actorName;

  String getFileDownloadUrl(String teamId, String fileId) =>
      '${profile.normalizedBaseUrl}/api/v1/teams/$teamId/files/$fileId/content';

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

  Future<DMSession> createDMSession(
    String teamId,
    String agentId, {
    String title = '',
    String workingDir = '',
    bool worktreeEnabled = false,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/agents/$agentId/dm-sessions',
        data: {
          'title': title,
          if (workingDir.isNotEmpty) 'working_dir': workingDir,
          if (worktreeEnabled) 'worktree_enabled': true,
        },
      ),
      (data) => DMSession.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<DMSession> updateDMSession(String teamId, String sessionId, String title) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/dm-sessions/$sessionId',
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

  Future<GroupSession> updateGroupSession(String teamId, String sessionId, String title) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/group-sessions/$sessionId',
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
    String? targetRole,
    String? groupId,
    String? groupSessionId,
    String? dmSessionId,
    String? project,
    String kind = 'task',
    String title = '',
    required String body,
    String? parentId,
    List<String>? fileIds,
    String? forceApprovalScope,
    Map<String, dynamic>? metadata,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/messages',
        data: {
          'target_type': targetType,
          if (targetAgentIds != null && targetAgentIds.isNotEmpty)
            'target_agent_ids': targetAgentIds,
          if (targetRole != null && targetRole.isNotEmpty) 'target_role': targetRole,
          if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
          if (groupSessionId != null && groupSessionId.isNotEmpty)
            'group_session_id': groupSessionId,
          if (dmSessionId != null && dmSessionId.isNotEmpty) 'dm_session_id': dmSessionId,
          if (project != null && project.isNotEmpty) 'project': project,
          'kind': kind,
          'title': title,
          'body': body,
          if (parentId != null && parentId.isNotEmpty) 'parent_id': parentId,
          if (fileIds != null && fileIds.isNotEmpty) 'file_ids': fileIds,
          if (forceApprovalScope != null && forceApprovalScope.isNotEmpty) ...{
            'force_approval': true,
            'approver_scope': forceApprovalScope,
          },
          if (metadata != null && metadata.isNotEmpty) 'metadata': metadata,
        },
      ),
      (data) => ChatMessage.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<ChatMessage> updateMessage(
    String teamId,
    String messageId, {
    String? title,
    String? body,
    bool requeue = false,
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/messages/$messageId',
        data: {
          'title': ?title,
          'body': ?body,
          if (requeue) 'requeue': true,
        },
      ),
      (data) => ChatMessage.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteMessage(String teamId, String messageId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/messages/$messageId'),
      (_) {},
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

  Future<void> deleteApproval(String teamId, String approvalId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/approvals/$approvalId'),
      (_) {},
    );
  }

  Future<List<AgentRun>> listAgentRuns(
    String teamId, {
    int limit = 20,
    int offset = 0,
    String? agentId,
    String? status,
  }) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/runs',
        queryParameters: {
          'limit': limit,
          if (offset > 0) 'offset': offset,
          if (agentId != null && agentId.isNotEmpty) 'agent_id': agentId,
          if (status != null && status.isNotEmpty) 'status': status,
        },
      ),
      (data) => ((data as Map)['runs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AgentRun.fromJson)
          .toList(),
    );
  }

  Future<String> getRunLogs(String teamId, String runId) async {
    final details = await getRunLogDetails(teamId, runId);
    return details.logs;
  }

  Future<({String logs, List<RunLogChunk> entries})> getRunLogDetails(
    String teamId,
    String runId,
  ) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/runs/$runId/logs'),
      (data) {
        if (data is Map) {
          final raw = data['logs'];
          final entries = (data['entries'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map((e) => RunLogChunk.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          return (logs: raw is String ? raw : '', entries: entries);
        }
        return (logs: data?.toString() ?? '', entries: const <RunLogChunk>[]);
      },
    );
  }

  Future<void> cancelAgentRun(String teamId, String runId) {
    return _wrap(
      () => _dio.post('/api/v1/teams/$teamId/runs/$runId/cancel'),
      (_) {},
    );
  }

  Future<void> deleteAgentRun(String teamId, String runId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/runs/$runId'),
      (_) {},
    );
  }

  Future<void> clearAgentRuns(String teamId, {String? agentId, String? status}) {
    return _wrap(
      () => _dio.delete(
        '/api/v1/teams/$teamId/runs',
        queryParameters: {
          if (agentId != null && agentId.isNotEmpty) 'agent_id': agentId,
          if (status != null && status.isNotEmpty) 'status': status,
        },
      ),
      (_) {},
    );
  }

  // ---------- Team Roles ----------

  Future<List<TeamRole>> listRoles(String teamId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/roles'),
      (data) => ((data as Map)['roles'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => TeamRole.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Future<TeamRole> createRole(
    String teamId, {
    required String name,
    String description = '',
    List<String> permissions = const [],
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/roles',
        data: {
          'name': name,
          'description': description,
          'permissions': permissions,
        },
      ),
      (data) => TeamRole.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<TeamRole> updateRole(
    String teamId,
    String roleId, {
    required String name,
    String description = '',
    List<String> permissions = const [],
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/roles/$roleId',
        data: {
          'name': name,
          'description': description,
          'permissions': permissions,
        },
      ),
      (data) => TeamRole.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> deleteRole(String teamId, String roleId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/roles/$roleId'),
      (_) {},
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
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/projects',
        data: {
          'name': name,
          if (key.isNotEmpty) 'key': key,
          'description': description,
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
  }) {
    return _wrap(
      () => _dio.patch(
        '/api/v1/teams/$teamId/projects/$projectId',
        data: {
          'name': name,
          'description': description,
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
    List<String> permissions = const [],
    String approvalMode = 'auto',
    String approverScope = 'human_or_agent',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/agents',
        data: {
          'name': name,
          'role': role,
          if (project.isNotEmpty) 'project': project,
          'description': description,
          if (permissions.isNotEmpty) 'permissions': permissions,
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

  Future<Agent> patchAgent(String teamId, String agentId, Map<String, dynamic> payload) {
    return _wrap(
      () => _dio.patch('/api/v1/teams/$teamId/agents/$agentId', data: payload),
      (data) => Agent.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<Agent> rotateAgentToken(String teamId, String agentId) {
    return _wrap(
      () => _dio.post('/api/v1/teams/$teamId/agents/$agentId/rotate-token'),
      (data) => Agent.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<void> dispatchAgent(String teamId, String agentId) {
    return _wrap(
      () => _dio.post('/api/v1/teams/$teamId/agents/$agentId/dispatch'),
      (_) {},
    );
  }

  Future<WorktreeStatus> getAgentWorktree(String teamId, String agentId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/agents/$agentId/worktree'),
      (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final st = map['status'];
        final source = st is Map ? Map<String, dynamic>.from(st) : map;
        return WorktreeStatus(
          repoRoot: (source['repo_root'] as String?) ?? '',
          worktreePath: (source['worktree_path'] as String?) ?? '',
          branch: (source['branch'] as String?) ?? '',
          exists: source['exists'] == true,
          dirtyFiles: (source['dirty_files'] as num?)?.toInt() ?? 0,
        );
      },
    );
  }

  Future<void> removeAgentWorktree(String teamId, String agentId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/agents/$agentId/worktree'),
      (_) {},
    );
  }

  Future<AgentDiffSummary> getAgentDiff(String teamId, String agentId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/agents/$agentId/diff'),
      (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final inner = map['diff'] ?? map['summary'] ?? map;
        return AgentDiffSummary.fromJson(Map<String, dynamic>.from(inner as Map));
      },
    );
  }

  Future<AgentFileDiff> getAgentFileDiff(String teamId, String agentId, String path) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/agents/$agentId/diff/file',
        queryParameters: {'path': path},
      ),
      (data) {
        final map = Map<String, dynamic>.from(data as Map);
        final inner = map['diff'] ?? map['file'] ?? map;
        return AgentFileDiff.fromJson(Map<String, dynamic>.from(inner as Map));
      },
    );
  }

  Future<void> deleteAgent(String teamId, String agentId) {
    return _wrap(
      () => _dio.delete('/api/v1/teams/$teamId/agents/$agentId'),
      (_) {},
    );
  }

  // ---------- File Vault ----------

  Future<List<ArtifactFile>> listFiles(String teamId, {String? query, int limit = 100}) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/files',
        queryParameters: {
          if (query != null && query.isNotEmpty) 'q': query,
          'limit': limit,
        },
      ),
      (data) => ((data as Map)['files'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => ArtifactFile.fromJson(Map<String, dynamic>.from(e)))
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

  Future<List<int>> getFileBytes(String teamId, String fileId) {
    return _wrap(
      () => _dio.get<List<int>>(
        '/api/v1/teams/$teamId/files/$fileId/content',
        options: Options(responseType: ResponseType.bytes),
      ),
      (data) => data ?? const <int>[],
    );
  }

  Future<ArtifactFile> uploadFile(
    String teamId, {
    required String filename,
    required List<int> bytes,
    String description = '',
    String contentType = 'application/octet-stream',
  }) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(contentType),
      ),
      if (description.isNotEmpty) 'description': description,
    });
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/files',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      ),
      (data) => ArtifactFile.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<ArtifactFile> createTextFile(
    String teamId, {
    required String name,
    required String content,
    String description = '',
    String contentType = 'text/markdown',
  }) async {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/files',
        data: {
          'name': name,
          'content': content,
          'description': description,
          'content_type': contentType,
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

  // ---------- Feedback ----------

  Future<List<Feedback>> listFeedbacks(
    String teamId, {
    String? messageId,
    String? fileId,
  }) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/feedbacks',
        queryParameters: {
          if (messageId != null && messageId.isNotEmpty) 'message_id': messageId,
          if (fileId != null && fileId.isNotEmpty) 'file_id': fileId,
        },
      ),
      (data) => ((data as Map)['feedbacks'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Feedback.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Future<Feedback> createFeedback(
    String teamId, {
    String? messageId,
    String? fileId,
    String? approvalId,
    required String kind,
    required String content,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/feedbacks',
        data: {
          if (messageId != null && messageId.isNotEmpty) 'message_id': messageId,
          if (fileId != null && fileId.isNotEmpty) 'file_id': fileId,
          if (approvalId != null && approvalId.isNotEmpty) 'approval_id': approvalId,
          'kind': kind,
          'content': content,
        },
      ),
      (data) => Feedback.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  // ---------- Terminals ----------

  Future<List<AgentTerminalStatus>> listAgentTerminals(String teamId) {
    return _wrap(
      () => _dio.get('/api/v1/teams/$teamId/terminals'),
      (data) => ((data as Map)['terminals'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => AgentTerminalStatus.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  // ---------- Local runtime / IDE / MCP / Access ----------

  Future<List<DetectedRuntime>> listLocalRuntimes() {
    return _wrap(
      () => _dio.get('/api/v1/local/runtimes'),
      (data) {
        final list = data is Map ? (data['runtimes'] as List<dynamic>? ?? const []) : const [];
        return list
            .whereType<Map>()
            .map((e) => DetectedRuntime.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
  }

  Future<DetectedRuntime> testLocalRuntime({
    required String runtimeType,
    String? binaryPath,
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/local/runtimes/test',
        data: {
          'runtime_type': runtimeType,
          if (binaryPath != null && binaryPath.isNotEmpty) 'binary_path': binaryPath,
        },
      ),
      (data) => DetectedRuntime.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<TerminalShellsInfo> listTerminalShells() {
    return _wrap(
      () => _dio.get('/api/v1/local/terminal-shells'),
      (data) => TerminalShellsInfo.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<List<IDEClientInfo>> listIDEClients() {
    return _wrap(
      () => _dio.get('/api/v1/local/ide-clients'),
      (data) {
        final list = data is Map ? (data['clients'] as List<dynamic>? ?? data['ide_clients'] as List<dynamic>? ?? const []) : const [];
        return list
            .whereType<Map>()
            .map((e) => IDEClientInfo.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
  }

  Future<MCPSettings> getMCPSettings() {
    return _wrap(
      () => _dio.get('/api/v1/local/mcp-settings'),
      (data) => MCPSettings.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<MCPSettings> updateMCPSettings(int port) {
    return _wrap(
      () => _dio.put('/api/v1/local/mcp-settings', data: {'port': port}),
      (data) => MCPSettings.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  Future<AgentAccessInfo> getAgentAccess(String teamId, String agentId, String lang) {
    return _wrap(
      () => _dio.get(
        '/api/v1/teams/$teamId/agents/$agentId/access',
        queryParameters: {'lang': lang},
      ),
      (data) {
        final map = Map<String, dynamic>.from(data as Map);
        return AgentAccessInfo(
          plugins: (map['plugins'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map((e) => AccessPlugin.fromJson(Map<String, dynamic>.from(e)))
              .toList(),
          syncTargets: (map['sync_targets'] as List<dynamic>? ?? map['syncTargets'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map((e) => IDEClientInfo.fromJson(Map<String, dynamic>.from(e)))
              .toList(),
        );
      },
    );
  }

  Future<void> syncAgentAccess(
    String teamId,
    String agentId, {
    required String clientType,
    String serverUrl = '',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/teams/$teamId/agents/$agentId/access/sync',
        data: {
          'client_type': clientType,
          if (serverUrl.isNotEmpty) 'server_url': serverUrl,
        },
      ),
      (_) {},
    );
  }

  Future<void> syncIDEConfig({
    required String clientType,
    required String teamId,
    required String agentId,
    String serverUrl = '',
  }) {
    return _wrap(
      () => _dio.post(
        '/api/v1/local/ide-config/sync',
        data: {
          'client_type': clientType,
          'team_id': teamId,
          'agent_id': agentId,
          if (serverUrl.isNotEmpty) 'server_url': serverUrl,
        },
      ),
      (_) {},
    );
  }
}

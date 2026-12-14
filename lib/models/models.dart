DateTime? _parseDate(dynamic v) {
  if (v is String && v.isNotEmpty) {
    return DateTime.tryParse(v)?.toLocal();
  }
  return null;
}

List<String> _parseStringList(dynamic v) {
  if (v is List) {
    return v.map((e) => e.toString()).toList();
  }
  return const [];
}

Map<String, String> _parseStringMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), val?.toString() ?? ''));
  }
  return const {};
}

class HealthInfo {
  const HealthInfo({
    required this.status,
    required this.dbDriver,
    required this.brokerBackend,
  });

  final String status;
  final String dbDriver;
  final String brokerBackend;

  factory HealthInfo.fromJson(Map<String, dynamic> json) => HealthInfo(
        status: (json['status'] as String?) ?? '',
        dbDriver: (json['db_driver'] as String?) ?? '',
        brokerBackend: (json['broker_backend'] as String?) ?? '',
      );
}

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    this.agentCount = 0,
    this.pendingApprovals = 0,
  });

  final String id;
  final String name;
  final String slug;
  final String description;
  final int agentCount;
  final int pendingApprovals;

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        slug: (json['slug'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        agentCount: (json['agent_count'] as num?)?.toInt() ?? 0,
        pendingApprovals: (json['pending_approvals'] as num?)?.toInt() ?? 0,
      );
}

class Project {
  const Project({
    required this.id,
    required this.teamId,
    required this.key,
    required this.name,
    required this.description,
    this.workingDir = '',
    this.agentCount = 0,
    this.messageCount = 0,
  });

  final String id;
  final String teamId;
  final String key;
  final String name;
  final String description;
  final String workingDir;
  final int agentCount;
  final int messageCount;

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        key: (json['key'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        workingDir: (json['working_dir'] as String?) ?? '',
        agentCount: (json['agent_count'] as num?)?.toInt() ?? 0,
        messageCount: (json['message_count'] as num?)?.toInt() ?? 0,
      );
}

class Agent {
  const Agent({
    required this.id,
    required this.teamId,
    required this.name,
    required this.role,
    this.project = '',
    this.description = '',
    this.online = false,
    this.pendingCount = 0,
    this.agentRuntimeType = 'external',
    this.sessionId = '',
    this.workingDir = '',
    this.approvalMode = 'auto',
  });

  final String id;
  final String teamId;
  final String name;
  final String role;
  final String project;
  final String description;
  final bool online;
  final int pendingCount;
  final String agentRuntimeType;
  final String sessionId;
  final String workingDir;
  final String approvalMode;

  factory Agent.fromJson(Map<String, dynamic> json) => Agent(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        role: (json['role'] as String?) ?? '',
        project: (json['project'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        online: (json['online'] as bool?) ?? false,
        pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
        agentRuntimeType: (json['runtime_type'] as String?) ?? 'external',
        sessionId: (json['session_id'] as String?) ?? '',
        workingDir: (json['working_dir'] as String?) ?? '',
        approvalMode: (json['approval_mode'] as String?) ?? 'auto',
      );
}

class ChatGroup {
  const ChatGroup({
    required this.id,
    required this.teamId,
    required this.name,
    this.description = '',
    this.memberAgentIds = const [],
  });

  final String id;
  final String teamId;
  final String name;
  final String description;
  final List<String> memberAgentIds;

  factory ChatGroup.fromJson(Map<String, dynamic> json) => ChatGroup(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        memberAgentIds: _parseStringList(json['member_agent_ids']),
      );
}

class DMSession {
  const DMSession({
    required this.id,
    required this.teamId,
    required this.agentId,
    this.title = '',
    this.runtimeSessionId = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String teamId;
  final String agentId;
  final String title;
  final String runtimeSessionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DMSession.fromJson(Map<String, dynamic> json) => DMSession(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        agentId: (json['agent_id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        runtimeSessionId: (json['runtime_session_id'] as String?) ?? '',
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
      );
}

class GroupSession {
  const GroupSession({
    required this.id,
    required this.teamId,
    required this.groupId,
    this.title = '',
    this.agentSessions = const {},
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String teamId;
  final String groupId;
  final String title;
  final Map<String, String> agentSessions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory GroupSession.fromJson(Map<String, dynamic> json) => GroupSession(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        groupId: (json['group_id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        agentSessions: _parseStringMap(json['agent_sessions']),
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
      );
}

class Delivery {
  const Delivery({
    required this.id,
    required this.recipientAgentId,
    this.recipientName = '',
    required this.status,
  });

  final String id;
  final String recipientAgentId;
  final String recipientName;
  final String status;

  factory Delivery.fromJson(Map<String, dynamic> json) => Delivery(
        id: (json['id'] as String?) ?? '',
        recipientAgentId: (json['recipient_agent_id'] as String?) ?? '',
        recipientName: (json['recipient_name'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.teamId,
    required this.seq,
    this.groupId = '',
    this.groupSessionId = '',
    this.dmSessionId = '',
    this.project = '',
    required this.senderType,
    required this.senderId,
    required this.senderName,
    this.senderRole = '',
    required this.targetType,
    this.targetAgentIds = const [],
    this.kind = 'update',
    this.title = '',
    this.body = '',
    this.parentId = '',
    this.deliveries = const [],
    this.createdAt,
  });

  final String id;
  final String teamId;
  final int seq;
  final String groupId;
  final String groupSessionId;
  final String dmSessionId;
  final String project;
  final String senderType;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String targetType;
  final List<String> targetAgentIds;
  final String kind;
  final String title;
  final String body;
  final String parentId;
  final List<Delivery> deliveries;
  final DateTime? createdAt;

  bool isDirectHumanAgent(String agentId) {
    return (senderType == 'human' &&
            targetType == 'agent' &&
            targetAgentIds.contains(agentId)) ||
        (senderType == 'agent' &&
            senderId == agentId &&
            targetType == 'human');
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawDeliveries = json['deliveries'] as List<dynamic>? ?? const [];
    return ChatMessage(
      id: (json['id'] as String?) ?? '',
      teamId: (json['team_id'] as String?) ?? '',
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      groupId: (json['group_id'] as String?) ?? '',
      groupSessionId: (json['group_session_id'] as String?) ?? '',
      dmSessionId: (json['dm_session_id'] as String?) ?? '',
      project: (json['project'] as String?) ?? '',
      senderType: (json['sender_type'] as String?) ?? '',
      senderId: (json['sender_id'] as String?) ?? '',
      senderName: (json['sender_name'] as String?) ?? '',
      senderRole: (json['sender_role'] as String?) ?? '',
      targetType: (json['target_type'] as String?) ?? '',
      targetAgentIds: _parseStringList(json['target_agent_ids']),
      kind: (json['kind'] as String?) ?? 'update',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      parentId: (json['parent_id'] as String?) ?? '',
      deliveries: rawDeliveries
          .whereType<Map<String, dynamic>>()
          .map(Delivery.fromJson)
          .toList(),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class Approval {
  const Approval({
    required this.id,
    required this.teamId,
    required this.messageId,
    required this.senderName,
    required this.targetAgentName,
    required this.status,
    this.reviewNote = '',
    this.createdAt,
    this.message,
  });

  final String id;
  final String teamId;
  final String messageId;
  final String senderName;
  final String targetAgentName;
  final String status;
  final String reviewNote;
  final DateTime? createdAt;
  final ChatMessage? message;

  factory Approval.fromJson(Map<String, dynamic> json) => Approval(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        senderName: (json['sender_name'] as String?) ?? '',
        targetAgentName: (json['target_agent_name'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        reviewNote: (json['review_note'] as String?) ?? '',
        createdAt: _parseDate(json['created_at']),
        message: json['message'] is Map<String, dynamic>
            ? ChatMessage.fromJson(json['message'] as Map<String, dynamic>)
            : null,
      );
}

class AgentRun {
  const AgentRun({
    required this.id,
    required this.teamId,
    required this.agentId,
    this.agentName = '',
    this.messageId = '',
    this.channelType = '',
    this.groupId = '',
    this.groupSessionId = '',
    this.dmSessionId = '',
    this.project = '',
    this.agentRuntimeType = '',
    required this.status,
    this.summary = '',
    this.errorMessage = '',
    this.createdAt,
    this.finishedAt,
  });

  final String id;
  final String teamId;
  final String agentId;
  final String agentName;
  final String messageId;
  final String channelType;
  final String groupId;
  final String groupSessionId;
  final String dmSessionId;
  final String project;
  final String agentRuntimeType;
  final String status;
  final String summary;
  final String errorMessage;
  final DateTime? createdAt;
  final DateTime? finishedAt;

  factory AgentRun.fromJson(Map<String, dynamic> json) => AgentRun(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        agentId: (json['agent_id'] as String?) ?? '',
        agentName: (json['agent_name'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        channelType: (json['channel_type'] as String?) ?? '',
        groupId: (json['group_id'] as String?) ?? '',
        groupSessionId: (json['group_session_id'] as String?) ?? '',
        dmSessionId: (json['dm_session_id'] as String?) ?? '',
        project: (json['project'] as String?) ?? '',
        agentRuntimeType: (json['runtime_type'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        errorMessage: (json['error_message'] as String?) ?? '',
        createdAt: _parseDate(json['created_at']),
        finishedAt: _parseDate(json['finished_at']),
      );
}

class RunLogChunk {
  const RunLogChunk({
    required this.runId,
    required this.agentId,
    this.agentName = '',
    this.stream = 'stdout',
    this.kind = 'message',
    this.text = '',
    this.seq = 0,
    this.timestamp,
    this.meta,
  });

  final String runId;
  final String agentId;
  final String agentName;
  final String stream;
  final String kind;
  final String text;
  final int seq;
  final DateTime? timestamp;
  final Map<String, dynamic>? meta;

  factory RunLogChunk.fromJson(Map<String, dynamic> json) => RunLogChunk(
        runId: (json['run_id'] as String?) ?? '',
        agentId: (json['agent_id'] as String?) ?? '',
        agentName: (json['agent_name'] as String?) ?? '',
        stream: (json['stream'] as String?) ?? 'stdout',
        kind: (json['kind'] as String?) ?? 'message',
        text: (json['text'] as String?) ?? '',
        seq: (json['seq'] as num?)?.toInt() ?? 0,
        timestamp: _parseDate(json['timestamp']),
        meta: json['meta'] is Map
            ? Map<String, dynamic>.from(json['meta'] as Map)
            : null,
      );
}

class ArtifactFile {
  const ArtifactFile({
    required this.id,
    required this.teamId,
    required this.name,
    this.contentType = 'text/plain',
    this.sizeBytes = 0,
    this.description = '',
    this.uploaderName = '',
    this.createdAt,
  });

  final String id;
  final String teamId;
  final String name;
  final String contentType;
  final int sizeBytes;
  final String description;
  final String uploaderName;
  final DateTime? createdAt;

  factory ArtifactFile.fromJson(Map<String, dynamic> json) => ArtifactFile(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        contentType: (json['content_type'] as String?) ?? 'text/plain',
        sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
        description: (json['description'] as String?) ?? '',
        uploaderName: (json['uploader_name'] as String?) ?? '',
        createdAt: _parseDate(json['created_at']),
      );
}

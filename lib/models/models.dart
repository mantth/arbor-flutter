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

Map<String, dynamic>? _parseMap(dynamic v) {
  if (v is Map) return Map<String, dynamic>.from(v);
  return null;
}

int _parseInt(dynamic v, [int fallback = 0]) =>
    v is num ? v.toInt() : int.tryParse('$v') ?? fallback;

bool _parseBool(dynamic v, [bool fallback = false]) =>
    v is bool ? v : fallback;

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
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String slug;
  final String description;
  final int agentCount;
  final int pendingApprovals;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        slug: (json['slug'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        agentCount: _parseInt(json['agent_count']),
        pendingApprovals: _parseInt(json['pending_approvals']),
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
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
        agentCount: _parseInt(json['agent_count']),
        messageCount: _parseInt(json['message_count']),
      );
}

class TeamRole {
  const TeamRole({
    required this.id,
    required this.teamId,
    required this.name,
    this.description = '',
    this.permissions = const [],
  });

  final String id;
  final String teamId;
  final String name;
  final String description;
  final List<String> permissions;

  factory TeamRole.fromJson(Map<String, dynamic> json) => TeamRole(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        permissions: _parseStringList(json['permissions']),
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
    this.workingDir = '',
    this.worktreeEnabled = false,
    this.runtimeSessionId = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String teamId;
  final String agentId;
  final String title;
  final String workingDir;
  final bool worktreeEnabled;
  final String runtimeSessionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DMSession.fromJson(Map<String, dynamic> json) => DMSession(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        agentId: (json['agent_id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        workingDir: (json['working_dir'] as String?) ?? '',
        worktreeEnabled: _parseBool(json['worktree_enabled']),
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

class Agent {
  const Agent({
    required this.id,
    required this.teamId,
    required this.name,
    required this.role,
    this.project = '',
    this.description = '',
    this.permissions = const [],
    this.online = false,
    this.pendingCount = 0,
    this.awaitingApprovalCount = 0,
    this.agentRuntimeType = 'external',
    this.binaryPath = '',
    this.terminalCommand = '',
    this.sessionId = '',
    this.workingDir = '',
    this.worktreeEnabled = false,
    this.autoDispatch = false,
    this.extraArgs = const [],
    this.envOverrides = const {},
    this.maxHops = 6,
    this.approvalMode = 'auto',
    this.approverScope = 'human_or_agent',
    this.strictFifo = true,
    this.token = '',
  });

  final String id;
  final String teamId;
  final String name;
  final String role;
  final String project;
  final String description;
  final List<String> permissions;
  final bool online;
  final int pendingCount;
  final int awaitingApprovalCount;

  /// Wire field: `runtime_type`.
  final String agentRuntimeType;
  final String binaryPath;
  final String terminalCommand;
  final String sessionId;
  final String workingDir;
  final bool worktreeEnabled;
  final bool autoDispatch;
  final List<String> extraArgs;
  final Map<String, String> envOverrides;
  final int maxHops;
  final String approvalMode;
  final String approverScope;
  final bool strictFifo;
  final String token;

  bool get isLocalRuntime =>
      agentRuntimeType.isNotEmpty && agentRuntimeType != 'external';

  factory Agent.fromJson(Map<String, dynamic> json) => Agent(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        role: (json['role'] as String?) ?? '',
        project: (json['project'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        permissions: _parseStringList(json['permissions']),
        online: _parseBool(json['online']),
        pendingCount: _parseInt(json['pending_count']),
        awaitingApprovalCount: _parseInt(json['awaiting_approval_count']),
        agentRuntimeType: (json['runtime_type'] as String?) ?? 'external',
        binaryPath: (json['binary_path'] as String?) ?? '',
        terminalCommand: (json['terminal_command'] as String?) ?? '',
        sessionId: (json['session_id'] as String?) ?? '',
        workingDir: (json['working_dir'] as String?) ?? '',
        worktreeEnabled: _parseBool(json['worktree_enabled']),
        autoDispatch: _parseBool(json['auto_dispatch']),
        extraArgs: _parseStringList(json['extra_args']),
        envOverrides: _parseStringMap(json['env_overrides']),
        maxHops: _parseInt(json['max_hops'], 6),
        approvalMode: (json['approval_mode'] as String?) ?? 'auto',
        approverScope: (json['approver_scope'] as String?) ?? 'human_or_agent',
        strictFifo: _parseBool(json['strict_fifo'], true),
        token: (json['token'] as String?) ?? '',
      );
}

class Delivery {
  const Delivery({
    required this.id,
    required this.recipientAgentId,
    this.recipientName = '',
    required this.status,
    this.messageId = '',
    this.requiresApproval = false,
    this.approvalId = '',
    this.attempts = 0,
    this.ackNote = '',
    this.lastDeliveredAt,
    this.ackedAt,
  });

  final String id;
  final String recipientAgentId;
  final String recipientName;
  final String status;
  final String messageId;
  final bool requiresApproval;
  final String approvalId;
  final int attempts;
  final String ackNote;
  final DateTime? lastDeliveredAt;
  final DateTime? ackedAt;

  factory Delivery.fromJson(Map<String, dynamic> json) => Delivery(
        id: (json['id'] as String?) ?? '',
        recipientAgentId: (json['recipient_agent_id'] as String?) ?? '',
        recipientName: (json['recipient_name'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        requiresApproval: _parseBool(json['requires_approval']),
        approvalId: (json['approval_id'] as String?) ?? '',
        attempts: _parseInt(json['attempts']),
        ackNote: (json['ack_note'] as String?) ?? '',
        lastDeliveredAt: _parseDate(json['last_delivered_at']),
        ackedAt: _parseDate(json['acked_at']),
      );
}

class Feedback {
  const Feedback({
    required this.id,
    required this.teamId,
    this.messageId = '',
    this.fileId = '',
    this.approvalId = '',
    this.authorType = '',
    this.authorId = '',
    this.authorName = '',
    this.authorRole = '',
    this.kind = 'comment',
    this.content = '',
    this.status = '',
    this.createdAt,
  });

  final String id;
  final String teamId;
  final String messageId;
  final String fileId;
  final String approvalId;
  final String authorType;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String kind;
  final String content;
  final String status;
  final DateTime? createdAt;

  factory Feedback.fromJson(Map<String, dynamic> json) => Feedback(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        fileId: (json['file_id'] as String?) ?? '',
        approvalId: (json['approval_id'] as String?) ?? '',
        authorType: (json['author_type'] as String?) ?? '',
        authorId: (json['author_id'] as String?) ?? '',
        authorName: (json['author_name'] as String?) ?? '',
        authorRole: (json['author_role'] as String?) ?? '',
        kind: (json['kind'] as String?) ?? 'comment',
        content: (json['content'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        createdAt: _parseDate(json['created_at']),
      );
}

class ArtifactFile {
  const ArtifactFile({
    required this.id,
    required this.teamId,
    required this.name,
    this.contentType = 'text/plain',
    this.sizeBytes = 0,
    this.sha256 = '',
    this.description = '',
    this.uploaderType = '',
    this.uploaderId = '',
    this.uploaderName = '',
    this.version = 1,
    this.createdAt,
  });

  final String id;
  final String teamId;
  final String name;
  final String contentType;
  final int sizeBytes;
  final String sha256;
  final String description;
  final String uploaderType;
  final String uploaderId;
  final String uploaderName;
  final int version;
  final DateTime? createdAt;

  factory ArtifactFile.fromJson(Map<String, dynamic> json) => ArtifactFile(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        contentType: (json['content_type'] as String?) ?? 'text/plain',
        sizeBytes: _parseInt(json['size_bytes']),
        sha256: (json['sha256'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        uploaderType: (json['uploader_type'] as String?) ?? '',
        uploaderId: (json['uploader_id'] as String?) ?? '',
        uploaderName: (json['uploader_name'] as String?) ?? '',
        version: _parseInt(json['version'], 1),
        createdAt: _parseDate(json['created_at']),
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
    this.targetRole = '',
    this.kind = 'update',
    this.title = '',
    this.body = '',
    this.fileIds = const [],
    this.files = const [],
    this.parentId = '',
    this.metadata,
    this.deliveries = const [],
    this.feedbacks = const [],
    this.editedAt,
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
  final String targetRole;
  final String kind;
  final String title;
  final String body;
  final List<String> fileIds;
  final List<ArtifactFile> files;
  final String parentId;
  final Map<String, dynamic>? metadata;
  final List<Delivery> deliveries;
  final List<Feedback> feedbacks;
  final DateTime? editedAt;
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
    final rawFiles = json['files'] as List<dynamic>? ?? const [];
    final rawFeedbacks = json['feedbacks'] as List<dynamic>? ?? const [];
    return ChatMessage(
      id: (json['id'] as String?) ?? '',
      teamId: (json['team_id'] as String?) ?? '',
      seq: _parseInt(json['seq']),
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
      targetRole: (json['target_role'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'update',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      fileIds: _parseStringList(json['file_ids']),
      files: rawFiles
          .whereType<Map>()
          .map((e) => ArtifactFile.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      parentId: (json['parent_id'] as String?) ?? '',
      metadata: _parseMap(json['metadata']),
      deliveries: rawDeliveries
          .whereType<Map>()
          .map((e) => Delivery.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      feedbacks: rawFeedbacks
          .whereType<Map>()
          .map((e) => Feedback.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      editedAt: _parseDate(json['edited_at']),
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
    this.deliveryId = '',
    this.senderType = '',
    this.senderId = '',
    this.targetAgentId = '',
    this.approverScope = '',
    this.reviewerType = '',
    this.reviewerId = '',
    this.reviewerName = '',
    this.reviewNote = '',
    this.reviewedAt,
    this.createdAt,
    this.message,
  });

  final String id;
  final String teamId;
  final String messageId;
  final String senderName;
  final String targetAgentName;
  final String status;
  final String deliveryId;
  final String senderType;
  final String senderId;
  final String targetAgentId;
  final String approverScope;
  final String reviewerType;
  final String reviewerId;
  final String reviewerName;
  final String reviewNote;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final ChatMessage? message;

  factory Approval.fromJson(Map<String, dynamic> json) => Approval(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        senderName: (json['sender_name'] as String?) ?? '',
        targetAgentName: (json['target_agent_name'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        deliveryId: (json['delivery_id'] as String?) ?? '',
        senderType: (json['sender_type'] as String?) ?? '',
        senderId: (json['sender_id'] as String?) ?? '',
        targetAgentId: (json['target_agent_id'] as String?) ?? '',
        approverScope: (json['approver_scope'] as String?) ?? '',
        reviewerType: (json['reviewer_type'] as String?) ?? '',
        reviewerId: (json['reviewer_id'] as String?) ?? '',
        reviewerName: (json['reviewer_name'] as String?) ?? '',
        reviewNote: (json['review_note'] as String?) ?? '',
        reviewedAt: _parseDate(json['reviewed_at']),
        createdAt: _parseDate(json['created_at']),
        message: json['message'] is Map
            ? ChatMessage.fromJson(Map<String, dynamic>.from(json['message'] as Map))
            : null,
      );
}

class AgentRun {
  const AgentRun({
    required this.id,
    required this.teamId,
    required this.agentId,
    this.agentName = '',
    this.deliveryId = '',
    this.messageId = '',
    this.channelType = '',
    this.groupId = '',
    this.groupSessionId = '',
    this.dmSessionId = '',
    this.project = '',
    this.agentRuntimeType = '',
    required this.status,
    this.pid = 0,
    this.exitCode,
    this.workspaceDir = '',
    this.logPath = '',
    this.sessionId = '',
    this.summary = '',
    this.errorMessage = '',
    this.startedAt,
    this.finishedAt,
    this.createdAt,
  });

  final String id;
  final String teamId;
  final String agentId;
  final String agentName;
  final String deliveryId;
  final String messageId;
  final String channelType;
  final String groupId;
  final String groupSessionId;
  final String dmSessionId;
  final String project;
  final String agentRuntimeType;
  final String status;
  final int pid;
  final int? exitCode;
  final String workspaceDir;
  final String logPath;
  final String sessionId;
  final String summary;
  final String errorMessage;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime? createdAt;

  factory AgentRun.fromJson(Map<String, dynamic> json) => AgentRun(
        id: (json['id'] as String?) ?? '',
        teamId: (json['team_id'] as String?) ?? '',
        agentId: (json['agent_id'] as String?) ?? '',
        agentName: (json['agent_name'] as String?) ?? '',
        deliveryId: (json['delivery_id'] as String?) ?? '',
        messageId: (json['message_id'] as String?) ?? '',
        channelType: (json['channel_type'] as String?) ?? '',
        groupId: (json['group_id'] as String?) ?? '',
        groupSessionId: (json['group_session_id'] as String?) ?? '',
        dmSessionId: (json['dm_session_id'] as String?) ?? '',
        project: (json['project'] as String?) ?? '',
        agentRuntimeType: (json['runtime_type'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        pid: _parseInt(json['pid']),
        exitCode: json['exit_code'] == null ? null : _parseInt(json['exit_code']),
        workspaceDir: (json['workspace_dir'] as String?) ?? '',
        logPath: (json['log_path'] as String?) ?? '',
        sessionId: (json['session_id'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        errorMessage: (json['error_message'] as String?) ?? '',
        startedAt: _parseDate(json['started_at']),
        finishedAt: _parseDate(json['finished_at']),
        createdAt: _parseDate(json['created_at']),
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
        seq: _parseInt(json['seq']),
        timestamp: _parseDate(json['timestamp']),
        meta: _parseMap(json['meta']),
      );
}

class DetectedRuntime {
  const DetectedRuntime({
    required this.type,
    required this.label,
    required this.available,
    this.binaryPath = '',
    this.version = '',
    this.description = '',
    this.error = '',
  });

  final String type;
  final String label;
  final bool available;
  final String binaryPath;
  final String version;
  final String description;
  final String error;

  factory DetectedRuntime.fromJson(Map<String, dynamic> json) => DetectedRuntime(
        type: (json['type'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        available: _parseBool(json['available']),
        binaryPath: (json['binary_path'] as String?) ?? '',
        version: (json['version'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        error: (json['error'] as String?) ?? '',
      );
}

class IDEClientInfo {
  const IDEClientInfo({
    required this.type,
    required this.label,
    this.configPath = '',
    this.detected = false,
    this.exists = false,
  });

  final String type;
  final String label;
  final String configPath;
  final bool detected;
  final bool exists;

  factory IDEClientInfo.fromJson(Map<String, dynamic> json) => IDEClientInfo(
        type: (json['type'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        configPath: (json['config_path'] as String?) ?? '',
        detected: _parseBool(json['detected']),
        exists: _parseBool(json['exists']),
      );
}

class MCPSettings {
  const MCPSettings({
    required this.port,
    required this.activePort,
    this.baseUrl = '',
    this.mcpUrl = '',
    this.fixed = false,
    this.fallbackError = '',
  });

  final int port;
  final int activePort;
  final String baseUrl;
  final String mcpUrl;
  final bool fixed;
  final String fallbackError;

  factory MCPSettings.fromJson(Map<String, dynamic> json) => MCPSettings(
        port: _parseInt(json['port']),
        activePort: _parseInt(json['active_port']),
        baseUrl: (json['base_url'] as String?) ?? '',
        mcpUrl: (json['mcp_url'] as String?) ?? '',
        fixed: _parseBool(json['fixed']),
        fallbackError: (json['fallback_error'] as String?) ?? '',
      );
}

class AccessPlugin {
  const AccessPlugin({
    required this.id,
    required this.label,
    this.icon = '',
    this.order = 0,
    this.language = '',
    this.content = '',
  });

  final String id;
  final String label;
  final String icon;
  final int order;
  final String language;
  final String content;

  factory AccessPlugin.fromJson(Map<String, dynamic> json) => AccessPlugin(
        id: (json['id'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        icon: (json['icon'] as String?) ?? '',
        order: _parseInt(json['order']),
        language: (json['language'] as String?) ?? '',
        content: (json['content'] as String?) ?? '',
      );
}

class AgentAccessInfo {
  const AgentAccessInfo({this.plugins = const [], this.syncTargets = const []});
  final List<AccessPlugin> plugins;
  final List<IDEClientInfo> syncTargets;
}

class WorktreeStatus {
  const WorktreeStatus({
    this.repoRoot = '',
    this.worktreePath = '',
    this.branch = '',
    this.exists = false,
    this.dirtyFiles = 0,
  });

  final String repoRoot;
  final String worktreePath;
  final String branch;
  final bool exists;
  final int dirtyFiles;
}

class FileDiffFile {
  const FileDiffFile({
    required this.path,
    this.oldPath = '',
    required this.status,
    this.additions = 0,
    this.deletions = 0,
    this.binary = false,
  });

  final String path;
  final String oldPath;
  final String status;
  final int additions;
  final int deletions;
  final bool binary;

  factory FileDiffFile.fromJson(Map<String, dynamic> json) => FileDiffFile(
        path: (json['path'] as String?) ?? '',
        oldPath: (json['old_path'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'modified',
        additions: _parseInt(json['additions']),
        deletions: _parseInt(json['deletions']),
        binary: _parseBool(json['binary']),
      );
}

class AgentDiffSummary {
  const AgentDiffSummary({
    required this.agentId,
    this.agentName = '',
    this.workingDir = '',
    this.workspacePath = '',
    this.repoRoot = '',
    this.branch = '',
    this.baseRef = '',
    this.worktreeEnabled = false,
    this.worktreeExists = false,
    this.isGitRepo = false,
    this.files = const [],
    this.additions = 0,
    this.deletions = 0,
    this.commitsAhead = 0,
    this.truncated = false,
  });

  final String agentId;
  final String agentName;
  final String workingDir;
  final String workspacePath;
  final String repoRoot;
  final String branch;
  final String baseRef;
  final bool worktreeEnabled;
  final bool worktreeExists;
  final bool isGitRepo;
  final List<FileDiffFile> files;
  final int additions;
  final int deletions;
  final int commitsAhead;
  final bool truncated;

  factory AgentDiffSummary.fromJson(Map<String, dynamic> json) => AgentDiffSummary(
        agentId: (json['agent_id'] as String?) ?? '',
        agentName: (json['agent_name'] as String?) ?? '',
        workingDir: (json['working_dir'] as String?) ?? '',
        workspacePath: (json['workspace_path'] as String?) ?? '',
        repoRoot: (json['repo_root'] as String?) ?? '',
        branch: (json['branch'] as String?) ?? '',
        baseRef: (json['base_ref'] as String?) ?? '',
        worktreeEnabled: _parseBool(json['worktree_enabled']),
        worktreeExists: _parseBool(json['worktree_exists']),
        isGitRepo: _parseBool(json['is_git_repo']),
        files: (json['files'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => FileDiffFile.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        additions: _parseInt(json['additions']),
        deletions: _parseInt(json['deletions']),
        commitsAhead: _parseInt(json['commits_ahead']),
        truncated: _parseBool(json['truncated']),
      );
}

class AgentFileDiff {
  const AgentFileDiff({
    required this.path,
    this.oldPath = '',
    this.status = 'modified',
    this.patch = '',
    this.additions = 0,
    this.deletions = 0,
    this.binary = false,
    this.truncated = false,
  });

  final String path;
  final String oldPath;
  final String status;
  final String patch;
  final int additions;
  final int deletions;
  final bool binary;
  final bool truncated;

  factory AgentFileDiff.fromJson(Map<String, dynamic> json) => AgentFileDiff(
        path: (json['path'] as String?) ?? '',
        oldPath: (json['old_path'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'modified',
        patch: (json['patch'] as String?) ?? '',
        additions: _parseInt(json['additions']),
        deletions: _parseInt(json['deletions']),
        binary: _parseBool(json['binary']),
        truncated: _parseBool(json['truncated']),
      );
}

class AgentTerminalStatus {
  const AgentTerminalStatus({
    required this.agentId,
    required this.running,
    this.pid = 0,
    this.command = '',
    this.startedAt,
    this.exitedAt,
    this.exitCode,
    this.cols = 0,
    this.rows = 0,
    this.error = '',
  });

  final String agentId;
  final bool running;
  final int pid;
  final String command;
  final DateTime? startedAt;
  final DateTime? exitedAt;
  final int? exitCode;
  final int cols;
  final int rows;
  final String error;

  factory AgentTerminalStatus.fromJson(Map<String, dynamic> json) => AgentTerminalStatus(
        agentId: (json['agent_id'] as String?) ?? '',
        running: _parseBool(json['running']),
        pid: _parseInt(json['pid']),
        command: (json['command'] as String?) ?? '',
        startedAt: _parseDate(json['started_at']),
        exitedAt: _parseDate(json['exited_at']),
        exitCode: json['exit_code'] == null ? null : _parseInt(json['exit_code']),
        cols: _parseInt(json['cols']),
        rows: _parseInt(json['rows']),
        error: (json['error'] as String?) ?? '',
      );
}

class TerminalShell {
  const TerminalShell({
    required this.id,
    required this.label,
    this.path = '',
    this.args = const [],
    this.available = false,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String path;
  final List<String> args;
  final bool available;
  final bool isDefault;

  factory TerminalShell.fromJson(Map<String, dynamic> json) => TerminalShell(
        id: (json['id'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        path: (json['path'] as String?) ?? '',
        args: _parseStringList(json['args']),
        available: _parseBool(json['available']),
        isDefault: _parseBool(json['default']),
      );
}

class TerminalShellsInfo {
  const TerminalShellsInfo({
    this.platform = '',
    this.defaultId = '',
    this.shells = const [],
  });

  final String platform;
  final String defaultId;
  final List<TerminalShell> shells;

  factory TerminalShellsInfo.fromJson(Map<String, dynamic> json) => TerminalShellsInfo(
        platform: (json['platform'] as String?) ?? '',
        defaultId: (json['default_id'] as String?) ?? '',
        shells: (json['shells'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => TerminalShell.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

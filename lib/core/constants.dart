class PermissionDef {
  const PermissionDef(this.key, this.zh, this.en);
  final String key;
  final String zh;
  final String en;

  String label(bool isZh) => isZh ? zh : en;
}

const List<PermissionDef> kAllPermissions = [
  PermissionDef('message.send', '发送定向/角色消息', 'Send targeted/role messages'),
  PermissionDef('message.broadcast', '项目广播', 'Project broadcast'),
  PermissionDef('file.upload', '上传协作文件', 'Upload shared files'),
  PermissionDef('file.read', '读取/下载文件', 'Read/download files'),
  PermissionDef('approval.review', '审批协作请求', 'Review approvals'),
  PermissionDef('feedback.create', '提出反馈/建议', 'Create feedback'),
  PermissionDef('agent.manage', '管理团队 Agent', 'Manage agents'),
  PermissionDef('agent.wake', '唤醒协作成员', 'Wake members'),
  PermissionDef('project.manage', '管理项目', 'Manage projects'),
  PermissionDef('project.cross', '跨项目协作', 'Cross-project collaboration'),
];

const Map<String, List<String>> kRolePresetPermissions = {
  'lead': [
    'message.send',
    'message.broadcast',
    'file.upload',
    'file.read',
    'approval.review',
    'feedback.create',
    'agent.manage',
    'agent.wake',
    'project.manage',
    'project.cross',
  ],
  'developer': [
    'message.send',
    'message.broadcast',
    'file.upload',
    'file.read',
    'feedback.create',
    'agent.wake',
  ],
  'reviewer': [
    'message.send',
    'file.upload',
    'file.read',
    'approval.review',
    'feedback.create',
    'agent.wake',
  ],
  'observer': ['file.read', 'feedback.create'],
};

const List<String> kApproverScopes = [
  'any_member',
  'target_self',
  'human_or_agent',
  'human_only',
];

const List<String> kMessageKinds = [
  'task',
  'handoff',
  'doc_sync',
  'question',
  'update',
];

const List<String> kRuntimeTypes = [
  'external',
  'claude_code',
  'codex',
  'acp',
  'custom_cmd',
];

const List<String> kFeedbackKinds = [
  'suggestion',
  'question',
  'change_request',
  'issue',
  'comment',
  'praise',
];

String runtimeLabel(String runtime, bool isZh) {
  return switch (runtime) {
    'claude_code' => 'Claude Code',
    'codex' => 'Codex',
    'acp' => isZh ? 'ACP 协议' : 'ACP',
    'custom_cmd' => isZh ? '自定义命令' : 'Custom',
    'external' => isZh ? '外部接入' : 'External',
    _ => runtime,
  };
}

String permissionLabel(String key, bool isZh) {
  for (final p in kAllPermissions) {
    if (p.key == key) return p.label(isZh);
  }
  return key;
}

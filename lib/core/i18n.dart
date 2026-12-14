enum AppLang { zh, en }

class S {
  S(this.lang);
  final AppLang lang;

  bool get isZh => lang == AppLang.zh;

  String get appTitle => 'ATeam Hub';
  String get connectTitle => isZh ? '连接到 ATeam 服务器' : 'Connect to ATeam Server';
  String get serverName => isZh ? '连接名称' : 'Profile Name';
  String get serverUrl => isZh ? '服务器地址' : 'Server URL';
  String get accessToken => isZh ? '访问令牌 (Token)' : 'Access Token';
  String get testConnection => isZh ? '测试连接' : 'Test';
  String get connect => isZh ? '连接' : 'Connect';
  String get savedServers => isZh ? '已保存的服务器' : 'Saved Servers';
  String get disconnect => isZh ? '切换服务器' : 'Switch Server';
  String get live => isZh ? '实时' : 'Live';
  String get connected => isZh ? '已连接' : 'Connected';
  String get reconnecting => isZh ? '重连中' : 'Reconnecting';
  String get teams => isZh ? '团队' : 'Teams';
  String get projects => isZh ? '项目' : 'Projects';
  String get members => isZh ? '成员' : 'Members';
  String get chatroom => isZh ? '聊天室' : 'Chatroom';
  String get groups => isZh ? '群聊' : 'Groups';
  String get directMessages => isZh ? '私聊' : 'Direct Messages';
  String get privateTag => isZh ? '私聊' : 'Private';
  String get approvals => isZh ? '审批队列' : 'Approvals';
  String get runs => isZh ? '运行记录' : 'Run History';
  String get noTeams => isZh ? '暂无团队' : 'No teams yet';
  String get noMessages => isZh ? '暂无消息' : 'No messages yet';
  String get noApprovals => isZh ? '暂无审批请求' : 'No approval requests';
  String get noRuns => isZh ? '暂无运行记录' : 'No runs yet';
  String get searchMessages => isZh ? '搜索消息…' : 'Search chat…';
  String get sendPlaceholder => isZh ? '输入消息…（输入 @ 可提及成员）' : 'Type a message… (@ to mention)';
  String get send => isZh ? '发送' : 'Send';
  String get reply => isZh ? '回复' : 'Reply';
  String get replyingTo => isZh ? '回复' : 'Replying to';
  String get filterKind => isZh ? '消息类型筛选' : 'Filter by kind';
  String get allKinds => isZh ? '全部类型' : 'All kinds';
  String get sessionSettings => isZh ? '会话设置' : 'Session Settings';
  String get resetSession => isZh ? '重置会话' : 'Reset';
  String get resetting => isZh ? '重置中…' : 'Resetting…';
  String get noActiveSession => isZh ? '未建立会话' : 'No active session';
  String get newDmSession => isZh ? '新建私聊会话' : 'New private session';
  String get newGroupSession => isZh ? '新建群聊会话' : 'New group session';
  String get removeSession => isZh ? '从侧边栏移除会话' : 'Remove from sidebar';
  String get remove => isZh ? '移除' : 'Remove';
  String get cancel => isZh ? '取消' : 'Cancel';
  String get close => isZh ? '关闭' : 'Close';
  String get approve => isZh ? '批准' : 'Approve';
  String get reject => isZh ? '拒绝' : 'Reject';
  String get online => isZh ? '在线' : 'Online';
  String get offline => isZh ? '离线' : 'Offline';
  String get refresh => isZh ? '刷新' : 'Refresh';
  String get loadOlder => isZh ? '加载更早消息' : 'Load older messages';
  String get beginningOfChat => isZh ? '已加载全部历史消息' : 'Beginning of conversation';
  String get thinking => isZh ? '思考' : 'Thinking';
  String get toolCall => isZh ? '工具' : 'Tool';
  String get plan => isZh ? '计划' : 'Plan';
  String get broadcastTeam => isZh ? '团队广播' : 'Broadcast to all';
  String get files => isZh ? '文件库' : 'Files';
  String get noAgents => isZh ? '暂无成员' : 'No agents yet';
  String get noFiles => isZh ? '暂无文件' : 'No files yet';
  String get noProjects => isZh ? '暂无项目' : 'No projects yet';
  String get createBtn => isZh ? '新建' : 'New';
  String get save => isZh ? '保存' : 'Save';
  String get edit => isZh ? '编辑' : 'Edit';
  String get delete => isZh ? '删除' : 'Delete';
  String get name => isZh ? '名称' : 'Name';
  String get description => isZh ? '描述' : 'Description';
  String get workingDir => isZh ? '工作目录' : 'Working Directory';
  String get role => isZh ? '角色' : 'Role';
  String get content => isZh ? '内容' : 'Content';
  String get newTeam => isZh ? '新建团队' : 'New Team';
  String get editTeam => isZh ? '编辑团队' : 'Edit Team';
  String get newProject => isZh ? '新建项目' : 'New Project';
  String get editProject => isZh ? '编辑项目' : 'Edit Project';
  String get newGroup => isZh ? '新建群聊' : 'New Group';
  String get editGroup => isZh ? '编辑群聊' : 'Edit Group';
  String get newAgent => isZh ? '新建成员' : 'New Agent';
  String get editAgent => isZh ? '编辑成员' : 'Edit Agent';
  String get newFile => isZh ? '新建文档' : 'New File';
  String get chat => isZh ? '私聊' : 'Chat';
  String get openChatroom => isZh ? '打开聊天室' : 'Open Chatroom';
  String confirmDelete(String name) =>
      isZh ? '确定删除「$name」吗？此操作不可撤销。' : 'Delete "$name"? This cannot be undone.';

  String kindLabel(String kind) {
    if (!isZh) {
      return switch (kind) {
        'all' => 'All kinds',
        'task' => 'Task',
        'handoff' => 'Handoff',
        'doc_sync' => 'Doc Sync',
        'question' => 'Question',
        'update' => 'Update',
        'decision' => 'Decision',
        'artifact' => 'Artifact',
        _ => kind,
      };
    }
    return switch (kind) {
      'all' => '全部类型',
      'task' => '任务',
      'handoff' => '交接',
      'doc_sync' => '文档同步',
      'question' => '提问',
      'update' => '进展',
      'decision' => '决策',
      'artifact' => '产物',
      _ => kind,
    };
  }

  String deliveryLabel(String status) {
    if (!isZh) {
      return switch (status) {
        'awaiting_approval' => 'Awaiting approval',
        'pending' => 'Pending',
        'delivered' => 'Delivered',
        'acked' => 'Acked',
        'rejected' => 'Rejected',
        'changes_requested' => 'Changes requested',
        _ => status,
      };
    }
    return switch (status) {
      'awaiting_approval' => '待审批',
      'pending' => '待送达',
      'delivered' => '已送达',
      'acked' => '已确认',
      'rejected' => '已拒绝',
      'changes_requested' => '需修改',
      _ => status,
    };
  }

  String defaultSessionName(int index) => isZh ? '会话 $index' : 'Session $index';
  String removeSessionConfirm(String name) => isZh
      ? '仅从 ATeam 侧边栏移除「$name」，不会删除 Agent 侧的会话。'
      : 'Remove "$name" from the ATeam sidebar only? The session on the agent side will not be deleted.';
}

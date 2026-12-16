import 'translations.dart';

enum AppLang { zh, en }

/// Local-only strings that do not exist in the React translation table
/// (connection screen, small compatibility aliases).
const Map<String, Map<String, String>> _extra = {
  'zh': {
    'appTitleLegacy': 'Arbor Hub',
    'connectTitle': '连接到 Arbor 服务器',
    'serverName': '连接名称',
    'serverUrl': '服务器地址',
    'accessToken': '访问令牌 (Token)',
    'testConnection': '测试连接',
    'connect': '连接',
    'savedServers': '已保存的服务器',
    'disconnect': '切换服务器',
    'teams': '团队',
    'projects': '项目',
    'members': '成员',
    'chatroom': '聊天室',
    'groups': '群聊',
    'directMessages': '私聊',
    'privateTag': '私聊',
    'approvals': '审批队列',
    'runs': '运行记录',
    'noTeams': '暂无团队',
    'noMessages': '暂无消息',
    'noApprovals': '暂无审批请求',
    'noRuns': '暂无运行记录',
    'searchMessages': '搜索消息…',
    'sendPlaceholder': '输入消息…（输入 @ 可提及成员）',
    'send': '发送',
    'reply': '回复',
    'replyingTo': '回复',
    'filterKind': '消息类型筛选',
    'sessionSettings': '会话设置',
    'resetSession': '重置',
    'resetting': '重置中…',
    'noActiveSession': '未建立会话',
    'removeSession': '从侧边栏移除会话',
    'remove': '移除',
    'cancel': '取消',
    'close': '关闭',
    'approve': '批准',
    'reject': '拒绝',
    'online': '在线',
    'offlineLegacy': '离线',
    'refresh': '刷新',
    'loadOlder': '加载更早消息',
    'beginningOfChat': '已加载全部历史消息',
    'thinking': '思考',
    'toolCall': '工具',
    'plan': '计划',
    'broadcastTeam': '团队广播',
    'files': '文件库',
    'noAgents': '暂无成员',
    'noFiles': '暂无文件',
    'noProjects': '暂无项目',
    'createBtn': '新建',
    'save': '保存',
    'edit': '编辑',
    'delete': '删除',
    'name': '名称',
    'description': '描述',
    'workingDir': '工作目录',
    'role': '角色',
    'content': '内容',
    'newTeam': '新建团队',
    'editTeamLegacy': '编辑团队',
    'newProject': '新建项目',
    'editProjectLegacy': '编辑项目',
    'newGroup': '新建群聊',
    'editGroupLegacy': '编辑群聊',
    'newAgent': '新建成员',
    'editAgent': '编辑成员',
    'newFile': '新建文档',
    'chat': '私聊',
    'openChatroom': '打开聊天室',
    'confirmDeleteSuffix': '此操作不可撤销。',
    'rotateTokenConfirm': '确定重新生成该成员的 Token 吗？旧 Token 将立即失效。',
    'wakeAgent': '唤醒',
    'agentConfig': '配置',
    'projectOrderingLabel': '项目顺序处理',
    'enabledLabel': '已开启',
    'disabledLabel': '已关闭',
    'fifoEnabledDesc': '同一项目的消息逐条处理',
    'fifoDisabledDesc': '允许同项目消息并发处理',
    'disableFifo': '关闭 FIFO',
    'enableFifo': '开启 FIFO',
    'quickWake': '快速唤醒：',
    'runHistoryTitle': '本地执行记录',
    'allMembersFilter': '全部成员',
    'noneOption': '不指定',
    'localRuntimeTitle': '本地运行时配置',
    'detectedRuntimes': '本机已探测运行时',
    'runtimeMode': '运行模式',
    'syncToIde': '写入 IDE',
    'kind_all': '全部类型',
    'sendOptions': '发送选项',
    'sendTarget': '发送对象',
    'messageKind': '消息类型',
    'messageTitleLabel': '显示消息标题',
    'messageTitlePlaceholder': '消息标题',
    'messageBodyPlaceholder': '消息正文',
    'requeueAfterSave': '保存后重新投递',
    'resubmitAfterSave': '保存后将自动重新提交审批',
    'addFeedback': '添加反馈/评论',
    'searchGroup': '搜索群消息…',
    'searchDm': '搜索私聊…',
    'searchChat': '搜索消息…',
    'chatroomEmptyHint': '在下方发送第一条消息开始协作。',
    'approvalOptions': '审批选项',
    'approvalDefault': '按 Agent 默认策略',
    'chatPlaceholder': '输入消息…（输入 @ 可提及成员）',
    'addAttachment': '添加附件',
    'selectedMembers': '已选 {n} 人',
    'edited': '已编辑',
    'preview': '预览',
    'copy': '复制',
    'copied': '已复制',
    'runCancel': '停止',
    'deleteMessage': '删除消息',
    'feedbackPlaceholder': '输入反馈建议…',
    'targetAllTeam': '全项目',
    'targetAgent': '指定成员',
    'targetRole': '按角色',
    'wsReconnectingShort': '重连中',
    'settingsTitle': '系统设置',
    'serverConnections': '后端连接',
    'mcpTitle': 'MCP 设置',
    'appearanceLanguage': '外观与语言',
    'themeLabel': '主题模式',
    'languageLabel': '界面语言',
    'collaborationSection': '协作偏好',
    'displayNameLabel': '显示名称',
    'sendShortcutLabel': '消息发送快捷键',
    'messagePageSizeLabel': '每页消息数',
    'systemStatus': '系统状态',
    'rescan': '重新扫描',
    'notFound': '未检测到',
    'editProfile': '编辑连接',
  },
  'en': {
    'appTitleLegacy': 'Arbor Hub',
    'connectTitle': 'Connect to Arbor Server',
    'serverName': 'Profile Name',
    'serverUrl': 'Server URL',
    'accessToken': 'Access Token',
    'testConnection': 'Test',
    'connect': 'Connect',
    'savedServers': 'Saved Servers',
    'disconnect': 'Switch Server',
    'teams': 'Teams',
    'projects': 'Projects',
    'members': 'Members',
    'chatroom': 'Chatroom',
    'groups': 'Groups',
    'directMessages': 'Direct Messages',
    'privateTag': 'Private',
    'approvals': 'Approvals',
    'runs': 'Run History',
    'noTeams': 'No teams yet',
    'noMessages': 'No messages yet',
    'noApprovals': 'No approval requests',
    'noRuns': 'No runs yet',
    'searchMessages': 'Search chat…',
    'sendPlaceholder': 'Type a message… (@ to mention)',
    'send': 'Send',
    'reply': 'Reply',
    'replyingTo': 'Replying to',
    'filterKind': 'Filter by kind',
    'sessionSettings': 'Session Settings',
    'resetSession': 'Reset',
    'resetting': 'Resetting…',
    'noActiveSession': 'No active session',
    'removeSession': 'Remove from sidebar',
    'remove': 'Remove',
    'cancel': 'Cancel',
    'close': 'Close',
    'approve': 'Approve',
    'reject': 'Reject',
    'online': 'Online',
    'offlineLegacy': 'Offline',
    'refresh': 'Refresh',
    'loadOlder': 'Load older messages',
    'beginningOfChat': 'Beginning of conversation',
    'thinking': 'Thinking',
    'toolCall': 'Tool',
    'plan': 'Plan',
    'broadcastTeam': 'Broadcast to all',
    'files': 'Files',
    'noAgents': 'No agents yet',
    'noFiles': 'No files yet',
    'noProjects': 'No projects yet',
    'createBtn': 'New',
    'save': 'Save',
    'edit': 'Edit',
    'delete': 'Delete',
    'name': 'Name',
    'description': 'Description',
    'workingDir': 'Working Directory',
    'role': 'Role',
    'content': 'Content',
    'newTeam': 'New Team',
    'editTeamLegacy': 'Edit Team',
    'newProject': 'New Project',
    'editProjectLegacy': 'Edit Project',
    'newGroup': 'New Group',
    'editGroupLegacy': 'Edit Group',
    'newAgent': 'New Agent',
    'editAgent': 'Edit Agent',
    'newFile': 'New File',
    'chat': 'Chat',
    'openChatroom': 'Open Chatroom',
    'confirmDeleteSuffix': 'This cannot be undone.',
    'rotateTokenConfirm': 'Rotate this member token? The old token will stop working immediately.',
    'wakeAgent': 'Wake',
    'agentConfig': 'Configure',
    'projectOrderingLabel': 'Project ordering',
    'enabledLabel': 'Enabled',
    'disabledLabel': 'Disabled',
    'fifoEnabledDesc': 'Process messages one at a time within each project',
    'fifoDisabledDesc': 'Allow concurrent processing within each project',
    'disableFifo': 'Disable FIFO',
    'enableFifo': 'Enable FIFO',
    'quickWake': 'Quick Wake:',
    'runHistoryTitle': 'Run History',
    'allMembersFilter': 'All Members',
    'noneOption': 'None',
    'localRuntimeTitle': 'Local Runtime',
    'detectedRuntimes': 'Detected Local Runtimes',
    'runtimeMode': 'Runtime Mode',
    'syncToIde': 'Write to IDE',
    'kind_all': 'All kinds',
    'sendOptions': 'Send Options',
    'sendTarget': 'Send Target',
    'messageKind': 'Message Kind',
    'messageTitleLabel': 'Show Message Title',
    'messageTitlePlaceholder': 'Message title',
    'messageBodyPlaceholder': 'Message body',
    'requeueAfterSave': 'Requeue after saving',
    'resubmitAfterSave': 'Saving will resubmit for approval',
    'addFeedback': 'Add feedback',
    'searchGroup': 'Search this group…',
    'searchDm': 'Search this chat…',
    'searchChat': 'Search chat…',
    'chatroomEmptyHint': 'Send the first message below to start collaborating.',
    'approvalOptions': 'Approval options',
    'approvalDefault': 'Use agent default policy',
    'chatPlaceholder': 'Write a message… (@ to mention)',
    'addAttachment': 'Add attachment',
    'selectedMembers': '{n} selected',
    'edited': 'edited',
    'preview': 'Preview',
    'copy': 'Copy',
    'copied': 'Copied',
    'runCancel': 'Stop',
    'deleteMessage': 'Delete Message',
    'feedbackPlaceholder': 'Write feedback…',
    'targetAllTeam': 'Project',
    'targetAgent': 'Members',
    'targetRole': 'Role',
    'wsReconnectingShort': 'Reconnecting',
    'settingsTitle': 'Settings',
    'serverConnections': 'Server Connections',
    'mcpTitle': 'MCP Settings',
    'appearanceLanguage': 'Appearance & Language',
    'themeLabel': 'Theme',
    'languageLabel': 'Interface Language',
    'collaborationSection': 'Collaboration',
    'displayNameLabel': 'Display Name',
    'sendShortcutLabel': 'Send Message Shortcut',
    'messagePageSizeLabel': 'Messages Per Page',
    'systemStatus': 'System Status',
    'rescan': 'Rescan',
    'notFound': 'Not found',
    'editProfile': 'Edit Profile',
  },
};

/// Typed access helper over the full React translation table.
class S {
  S(this.lang);

  final AppLang lang;

  bool get isZh => lang == AppLang.zh;
  String get code => isZh ? 'zh' : 'en';

  String t(String key, [Map<String, dynamic>? vars]) {
    var str = kTranslations[code]?[key] ??
        _extra[code]?[key] ??
        kTranslations['zh']?[key] ??
        _extra['zh']?[key] ??
        key;
    if (vars != null) {
      for (final entry in vars.entries) {
        str = str.replaceAll('{${entry.key}}', '${entry.value}');
      }
    }
    return str;
  }

  String tr(String key, {Map<String, dynamic>? vars}) => t(key, vars);

  bool hasKey(String key) =>
      kTranslations[code]?.containsKey(key) == true ||
      _extra[code]?.containsKey(key) == true;

  // ---------- Brand / connection ----------
  String get appTitle => t('appTitleLegacy');
  String get documentTitle => t('appTitle');
  String get appTitleLegacy => t('appTitleLegacy');
  String get connectTitle => t('connectTitle');
  String get serverName => t('serverName');
  String get serverUrl => t('serverUrl');
  String get accessToken => t('accessToken');
  String get testConnection => t('testConnection');
  String get connect => t('connect');
  String get savedServers => t('savedServers');
  String get disconnect => t('disconnect');
  String get live => t('live');
  String get connected => t('live');
  String get reconnecting => t('wsReconnectingShort');
  String get offline => t('offline');

  // ---------- Navigation ----------
  String get teams => t('teams');
  String get projects => t('projects');
  String get members => t('members');
  String get chatroom => t('chatroom');
  String get groups => t('groups');
  String get directMessages => t('directMessages');
  String get privateTag => t('privateTag');
  String get approvals => t('approvals');
  String get runs => t('runs');
  String get files => t('files');
  String get settingsTitle => t('settingsTitle');
  String get navChatroom => t('navChatroom');
  String get navProjects => t('navProjects');
  String get navAgents => t('navAgents');
  String get navApprovals => t('navApprovals');
  String get navRuns => t('navRuns');
  String get navFiles => t('navFiles');

  // ---------- Common actions ----------
  String get cancel => t('cancel');
  String get close => t('close');
  String get save => t('save');
  String get edit => t('edit');
  String get delete => t('delete');
  String get remove => t('remove');
  String get refresh => t('refresh');
  String get createBtn => t('createBtn');
  String get name => t('name');
  String get description => t('description');
  String get workingDir => t('workingDir');
  String get role => t('role');
  String get content => t('content');
  String get online => t('online');
  String get offlineLegacy => t('offlineLegacy');
  String get searchMessages => t('searchMessages');
  String get sendPlaceholder => t('sendPlaceholder');
  String get send => t('send');
  String get reply => t('reply');
  String get replyingTo => t('replyingTo');
  String get filterKind => t('filterKind');
  String get sessionSettings => t('sessionSettings');
  String get resetSession => t('resetSession');
  String get resetting => t('resetting');
  String get noActiveSession => t('noActiveSession');
  String get newDmSession => t('dmNewSession');
  String get newGroupSession => t('groupNewSession');
  String get removeSession => t('removeSession');
  String get approve => t('approve');
  String get reject => t('reject');
  String get loadOlder => t('loadOlder');
  String get beginningOfChat => t('beginningOfChat');
  String get thinking => t('thinking');
  String get toolCall => t('toolCall');
  String get plan => t('plan');
  String get broadcastTeam => t('broadcastTeam');
  String get chat => t('chat');
  String get openChatroom => t('openChatroom');

  // ---------- Empty states ----------
  String get noTeams => t('noTeams');
  String get noMessages => t('noMessages');
  String get noApprovals => t('noApprovals');
  String get noRuns => t('noRuns');
  String get noAgents => t('noAgents');
  String get noFiles => t('noFiles');
  String get noProjects => t('noProjects');

  // ---------- Entity dialogs ----------
  String get newTeam => t('newTeam');
  String get editTeam => t('editTeam');
  String get newProject => t('newProject');
  String get editProject => t('editProject');
  String get newGroup => t('newGroup');
  String get editGroup => t('editGroup');
  String get newAgent => t('newAgent');
  String get editAgent => t('editAgent');
  String get newFile => t('newFile');

  String confirmDelete(String name) => isZh
      ? '确定删除「$name」吗？${t('confirmDeleteSuffix')}'
      : 'Delete "$name"? ${t('confirmDeleteSuffix')}';

  String kindLabel(String kind) => t('kind_$kind');

  String deliveryLabel(String status) => t('del_$status');

  String defaultSessionName(int index) =>
      t('dmSessionDefaultName', {'n': index});

  String removeSessionConfirm(String name) => isZh
      ? '仅从 Arbor 侧边栏移除「$name」，不会删除 Agent 侧的会话。'
      : 'Remove "$name" from the Arbor sidebar only? The session on the agent side will not be deleted.';
}

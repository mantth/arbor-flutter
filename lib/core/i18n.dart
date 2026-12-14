enum AppLang { zh, en }

class S {
  S(this.lang);
  final AppLang lang;

  bool get isZh => lang == AppLang.zh;

  String get appTitle => 'ATeam';
  String get connectTitle => isZh ? '连接到 ATeam 服务器' : 'Connect to ATeam Server';
  String get serverName => isZh ? '连接名称' : 'Profile Name';
  String get serverUrl => isZh ? '服务器地址' : 'Server URL';
  String get accessToken => isZh ? '访问令牌 (Token)' : 'Access Token';
  String get testConnection => isZh ? '测试连接' : 'Test';
  String get connect => isZh ? '连接' : 'Connect';
  String get savedServers => isZh ? '已保存的服务器' : 'Saved Servers';
  String get disconnect => isZh ? '切换服务器' : 'Switch Server';
  String get connected => isZh ? '已连接' : 'Connected';
  String get reconnecting => isZh ? '重连中' : 'Reconnecting';
  String get chatroom => isZh ? '聊天室' : 'Chatroom';
  String get groups => isZh ? '群聊' : 'Groups';
  String get directMessages => isZh ? '私聊' : 'Direct Messages';
  String get approvals => isZh ? '审批队列' : 'Approvals';
  String get runs => isZh ? '运行记录' : 'Runs';
  String get noTeams => isZh ? '暂无团队' : 'No teams yet';
  String get noMessages => isZh ? '暂无消息' : 'No messages yet';
  String get noApprovals => isZh ? '暂无审批请求' : 'No approval requests';
  String get noRuns => isZh ? '暂无运行记录' : 'No runs yet';
  String get sendPlaceholder => isZh ? '输入消息…' : 'Type a message…';
  String get send => isZh ? '发送' : 'Send';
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
  String get approve => isZh ? '批准' : 'Approve';
  String get reject => isZh ? '拒绝' : 'Reject';
  String get online => isZh ? '在线' : 'Online';
  String get offline => isZh ? '离线' : 'Offline';
  String get refresh => isZh ? '刷新' : 'Refresh';
  String get loadOlder => isZh ? '加载更早消息' : 'Load older messages';

  String defaultSessionName(int index) => isZh ? '会话 $index' : 'Session $index';
  String removeSessionConfirm(String name) => isZh
      ? '仅从 ATeam 侧边栏移除「$name」，不会删除 Agent 侧的会话。'
      : 'Remove "$name" from the ATeam sidebar only? The session on the agent side will not be deleted.';
}

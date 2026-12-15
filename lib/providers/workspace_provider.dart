import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/ateam_api.dart';
import '../services/ateam_ws.dart';
import 'app_providers.dart';

enum WorkspaceTab { chat, projects, agents, approvals, files, runs, settings }

class WorkspaceState {
  const WorkspaceState({
    this.teams = const [],
    this.selectedTeamId,
    this.projects = const [],
    this.activeProjectKey = '',
    this.agents = const [],
    this.roles = const [],
    this.health,
    this.chatGroups = const [],
    this.groupSessions = const [],
    this.dmSessions = const [],
    this.activeGroupId,
    this.activeGroupSessionId,
    this.dmAgentId,
    this.activeDmSessionId,
    this.messages = const [],
    this.hasMoreMessages = false,
    this.loadingMore = false,
    this.approvals = const [],
    this.files = const [],
    this.runs = const [],
    this.runsHasMore = false,
    this.loadingMoreRuns = false,
    this.liveLogs = const {},
    this.wsConnected = false,
    this.activeTab = WorkspaceTab.chat,
    this.searchKind = 'all',
    this.searchQuery = '',
    this.loading = false,
    this.sending = false,
    this.error,
  });

  final List<Team> teams;
  final String? selectedTeamId;
  final List<Project> projects;
  final String activeProjectKey;
  final List<Agent> agents;
  final List<TeamRole> roles;
  final HealthInfo? health;
  final List<ChatGroup> chatGroups;
  final List<GroupSession> groupSessions;
  final List<DMSession> dmSessions;
  final String? activeGroupId;
  final String? activeGroupSessionId;
  final String? dmAgentId;
  final String? activeDmSessionId;
  final List<ChatMessage> messages;
  final bool hasMoreMessages;
  final bool loadingMore;
  final List<Approval> approvals;
  final List<ArtifactFile> files;
  final List<AgentRun> runs;
  final bool runsHasMore;
  final bool loadingMoreRuns;
  final Map<String, List<RunLogChunk>> liveLogs;
  final bool wsConnected;
  final WorkspaceTab activeTab;
  final String searchKind;
  final String searchQuery;
  final bool loading;
  final bool sending;
  final String? error;

  Team? get selectedTeam {
    if (selectedTeamId == null) return null;
    for (final t in teams) {
      if (t.id == selectedTeamId) return t;
    }
    return null;
  }

  ChatGroup? get activeGroup {
    if (activeGroupId == null) return null;
    for (final g in chatGroups) {
      if (g.id == activeGroupId) return g;
    }
    return null;
  }

  Agent? get dmAgent {
    if (dmAgentId == null) return null;
    for (final a in agents) {
      if (a.id == dmAgentId) return a;
    }
    return null;
  }

  List<DMSession> dmSessionsFor(String agentId) {
    return dmSessions.where((s) => s.agentId == agentId).toList();
  }

  List<GroupSession> groupSessionsFor(String groupId) {
    return groupSessions.where((s) => s.groupId == groupId).toList();
  }

  DMSession? get activeDmSession {
    if (dmAgentId == null) return null;
    final list = dmSessionsFor(dmAgentId!);
    if (activeDmSessionId != null) {
      for (final s in list) {
        if (s.id == activeDmSessionId) return s;
      }
    }
    return list.isNotEmpty ? list.first : null;
  }

  GroupSession? get activeGroupSession {
    if (activeGroupId == null) return null;
    final list = groupSessionsFor(activeGroupId!);
    if (activeGroupSessionId != null) {
      for (final s in list) {
        if (s.id == activeGroupSessionId) return s;
      }
    }
    return list.isNotEmpty ? list.first : null;
  }

  List<Agent> get activeChannelAgents {
    if (dmAgentId != null) {
      final a = dmAgent;
      return a != null ? [a] : const [];
    }
    if (activeGroupId != null) {
      final g = activeGroup;
      if (g == null) return const [];
      return agents.where((a) => g.memberAgentIds.contains(a.id)).toList();
    }
    if (activeProjectKey.isNotEmpty) {
      return agents
          .where((a) => a.project.isEmpty || a.project == activeProjectKey)
          .toList();
    }
    return agents;
  }

  List<ChatMessage> get visibleMessages {
    final kindFilter = searchKind;
    final q = searchQuery.trim().toLowerCase();
    return messages.where((m) {
      if (kindFilter != 'all' && m.kind != kindFilter) return false;
      if (q.isNotEmpty) {
        final hit = m.body.toLowerCase().contains(q) ||
            m.title.toLowerCase().contains(q) ||
            m.senderName.toLowerCase().contains(q);
        if (!hit) return false;
      }
      if (dmAgentId != null) {
        if (!m.isDirectHumanAgent(dmAgentId!)) return false;
        if (activeDmSessionId != null && activeDmSessionId!.isNotEmpty) {
          if (m.dmSessionId.isNotEmpty && m.dmSessionId != activeDmSessionId) {
            return false;
          }
        }
        return true;
      }
      if (activeGroupId != null) {
        if (m.groupId != activeGroupId) return false;
        if (activeGroupSessionId != null && activeGroupSessionId!.isNotEmpty) {
          if (m.groupSessionId.isNotEmpty &&
              m.groupSessionId != activeGroupSessionId) {
            return false;
          }
        }
        return true;
      }
      // Chatroom: exclude group & DM messages
      if (m.groupId.isNotEmpty || m.dmSessionId.isNotEmpty) return false;
      if (m.senderType == 'human' && m.targetType == 'agent') return false;
      if (m.senderType == 'agent' && m.targetType == 'human') return false;
      return true;
    }).toList();
  }

  int get pendingApprovalCount =>
      approvals.where((a) => a.status == 'pending').length;

  int get runningCount =>
      runs.where((r) => r.status == 'running' || r.status == 'queued').length;

  List<AgentRun> get activeChannelRunningRuns {
    return runs.where((r) {
      if (r.status != 'running' && r.status != 'queued') return false;
      if (dmAgentId != null) {
        if (r.agentId != dmAgentId) return false;
        if (activeDmSessionId != null &&
            r.dmSessionId.isNotEmpty &&
            r.dmSessionId != activeDmSessionId) {
          return false;
        }
        return r.channelType == 'dm' || r.dmSessionId.isNotEmpty;
      }
      if (activeGroupId != null) {
        if (r.groupId != activeGroupId) return false;
        if (activeGroupSessionId != null &&
            r.groupSessionId.isNotEmpty &&
            r.groupSessionId != activeGroupSessionId) {
          return false;
        }
        return true;
      }
      return r.channelType == 'team' ||
          (r.groupId.isEmpty && r.dmSessionId.isEmpty);
    }).toList();
  }

  List<Agent> activeGroupAgentsForProject(String? projectKey) {
    return agents.where((a) {
      if (projectKey != null && projectKey.isNotEmpty) {
        return a.project.isEmpty || a.project == projectKey;
      }
      return true;
    }).toList();
  }

  WorkspaceState copyWith({
    List<Team>? teams,
    String? selectedTeamId,
    bool clearSelectedTeam = false,
    List<Project>? projects,
    String? activeProjectKey,
    List<Agent>? agents,
    List<TeamRole>? roles,
    HealthInfo? health,
    List<ChatGroup>? chatGroups,
    List<GroupSession>? groupSessions,
    List<DMSession>? dmSessions,
    String? activeGroupId,
    bool clearActiveGroup = false,
    String? activeGroupSessionId,
    bool clearActiveGroupSession = false,
    String? dmAgentId,
    bool clearDmAgent = false,
    String? activeDmSessionId,
    bool clearActiveDmSession = false,
    List<ChatMessage>? messages,
    bool? hasMoreMessages,
    bool? loadingMore,
    List<Approval>? approvals,
    List<ArtifactFile>? files,
    List<AgentRun>? runs,
    bool? runsHasMore,
    bool? loadingMoreRuns,
    Map<String, List<RunLogChunk>>? liveLogs,
    bool? wsConnected,
    WorkspaceTab? activeTab,
    String? searchKind,
    String? searchQuery,
    bool? loading,
    bool? sending,
    String? error,
    bool clearError = false,
  }) {
    return WorkspaceState(
      teams: teams ?? this.teams,
      selectedTeamId:
          clearSelectedTeam ? null : (selectedTeamId ?? this.selectedTeamId),
      projects: projects ?? this.projects,
      activeProjectKey: activeProjectKey ?? this.activeProjectKey,
      agents: agents ?? this.agents,
      roles: roles ?? this.roles,
      health: health ?? this.health,
      chatGroups: chatGroups ?? this.chatGroups,
      groupSessions: groupSessions ?? this.groupSessions,
      dmSessions: dmSessions ?? this.dmSessions,
      activeGroupId:
          clearActiveGroup ? null : (activeGroupId ?? this.activeGroupId),
      activeGroupSessionId: clearActiveGroupSession
          ? null
          : (activeGroupSessionId ?? this.activeGroupSessionId),
      dmAgentId: clearDmAgent ? null : (dmAgentId ?? this.dmAgentId),
      activeDmSessionId: clearActiveDmSession
          ? null
          : (activeDmSessionId ?? this.activeDmSessionId),
      messages: messages ?? this.messages,
      hasMoreMessages: hasMoreMessages ?? this.hasMoreMessages,
      loadingMore: loadingMore ?? this.loadingMore,
      approvals: approvals ?? this.approvals,
      files: files ?? this.files,
      runs: runs ?? this.runs,
      runsHasMore: runsHasMore ?? this.runsHasMore,
      loadingMoreRuns: loadingMoreRuns ?? this.loadingMoreRuns,
      liveLogs: liveLogs ?? this.liveLogs,
      wsConnected: wsConnected ?? this.wsConnected,
      activeTab: activeTab ?? this.activeTab,
      searchKind: searchKind ?? this.searchKind,
      searchQuery: searchQuery ?? this.searchQuery,
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class WorkspaceNotifier extends Notifier<WorkspaceState> {
  ATeamWebSocket? _ws;
  Timer? _wsRefreshTimer;
  int _loadToken = 0;

  int get _pageLimit => ref.read(appSettingsProvider).messagePageSize;

  @override
  WorkspaceState build() {
    final api = ref.watch(ateamApiProvider);
    _disposeWs();
    ref.onDispose(_disposeWs);
    ref.listen(appSettingsProvider.select((s) => s.actorName), (_, next) {
      final current = ref.read(ateamApiProvider);
      if (current != null) current.actorName = next;
    });
    ref.listen(appSettingsProvider.select((s) => s.messagePageSize), (_, next) {
      final current = ref.read(ateamApiProvider);
      if (current != null) {
        current.actorName = ref.read(appSettingsProvider).actorName;
      }
    });
    if (api != null) {
      Future.microtask(loadInitial);
    }
    return WorkspaceState(loading: api != null);
  }

  ATeamApi? get _api => ref.read(ateamApiProvider);

  void _disposeWs() {
    _wsRefreshTimer?.cancel();
    _wsRefreshTimer = null;
    _ws?.dispose();
    _ws = null;
  }

  void _connectWs(String teamId) {
    _disposeWs();
    final api = _api;
    if (api == null) return;
    _ws = ATeamWebSocket(
      profile: api.profile,
      teamId: teamId,
      onStatusChanged: (connected) {
        if (!ref.mounted) return;
        state = state.copyWith(wsConnected: connected);
      },
      onEvent: _handleWsEvent,
    )..connect();
  }

  void _handleWsEvent(String type, dynamic payload) {
    if (!ref.mounted) return;
    if (type == 'agent.run.log' && payload is Map) {
      final chunk = RunLogChunk.fromJson(Map<String, dynamic>.from(payload));
      if (chunk.runId.isNotEmpty) {
        final next = Map<String, List<RunLogChunk>>.from(state.liveLogs);
        final list = [...(next[chunk.runId] ?? const <RunLogChunk>[])];
        if (chunk.seq > 0) {
          final existingIdx = list.indexWhere((e) => e.seq == chunk.seq);
          if (existingIdx >= 0) {
            list[existingIdx] = chunk;
          } else {
            list.add(chunk);
          }
        } else {
          list.add(chunk);
        }
        if (list.length > 2000) {
          list.removeRange(0, list.length - 2000);
        }
        next[chunk.runId] = list;
        state = state.copyWith(liveLogs: next);
      }
      return;
    }
    _wsRefreshTimer?.cancel();
    _wsRefreshTimer = Timer(const Duration(milliseconds: 250), () {
      if (!ref.mounted) return;
      refreshAll(silent: true);
    });
  }

  Future<void> loadInitial() async {
    final api = _api;
    if (api == null) return;
    final token = ++_loadToken;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final teams = await api.listTeams();
      if (!ref.mounted || token != _loadToken) return;
      if (teams.isEmpty) {
        state = state.copyWith(teams: const [], loading: false);
        return;
      }
      final currentTeamId = state.selectedTeamId;
      final teamId = teams.any((t) => t.id == currentTeamId)
          ? currentTeamId!
          : teams.first.id;
      state = state.copyWith(teams: teams, selectedTeamId: teamId);
      _connectWs(teamId);
      await _loadTeamData(teamId, token: token);
    } catch (e) {
      if (!ref.mounted || token != _loadToken) return;
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> _loadTeamData(String teamId, {int? token, bool silent = false}) async {
    final api = _api;
    if (api == null) return;
    if (!silent) {
      state = state.copyWith(loading: true, clearError: true);
    }
    try {
      final results = await Future.wait([
        api.listProjects(teamId),
        api.listAgents(teamId),
        api.listChatGroups(teamId),
        api.listGroupSessions(teamId),
        api.listDMSessions(teamId),
        api.listApprovals(teamId),
        api.listAgentRuns(teamId, limit: 20),
        api.listFiles(teamId).catchError((_) => const <ArtifactFile>[]),
        api.listRoles(teamId).catchError((_) => const <TeamRole>[]),
        api.health().catchError((_) => const HealthInfo(status: '', dbDriver: '', brokerBackend: '')),
      ]);
      if (!ref.mounted || (token != null && token != _loadToken)) return;

      final projects = results[0] as List<Project>;
      final agents = results[1] as List<Agent>;
      final groups = results[2] as List<ChatGroup>;
      final groupSessions = results[3] as List<GroupSession>;
      final dmSessions = results[4] as List<DMSession>;
      final approvals = results[5] as List<Approval>;
      final runs = results[6] as List<AgentRun>;
      final files = results[7] as List<ArtifactFile>;
      final roles = results[8] as List<TeamRole>;
      final health = results[9] as HealthInfo;

      var projectKey = state.activeProjectKey;
      if (projectKey.isNotEmpty && !projects.any((p) => p.key == projectKey)) {
        projectKey = '';
      }

      var activeGroupSessionId = state.activeGroupSessionId;
      if (state.activeGroupId != null) {
        final list = groupSessions.where((s) => s.groupId == state.activeGroupId).toList();
        if (activeGroupSessionId == null ||
            !list.any((s) => s.id == activeGroupSessionId)) {
          activeGroupSessionId = list.isNotEmpty ? list.first.id : null;
        }
      }

      var activeDmSessionId = state.activeDmSessionId;
      if (state.dmAgentId != null) {
        final list = dmSessions.where((s) => s.agentId == state.dmAgentId).toList();
        if (activeDmSessionId == null ||
            !list.any((s) => s.id == activeDmSessionId)) {
          activeDmSessionId = list.isNotEmpty ? list.first.id : null;
        }
      }

      state = state.copyWith(
        projects: projects,
        activeProjectKey: projectKey,
        agents: agents,
        roles: roles,
        health: health,
        chatGroups: groups,
        groupSessions: groupSessions,
        dmSessions: dmSessions,
        activeGroupSessionId: activeGroupSessionId,
        clearActiveGroupSession: activeGroupSessionId == null,
        activeDmSessionId: activeDmSessionId,
        clearActiveDmSession: activeDmSessionId == null,
        approvals: approvals,
        files: files,
        runs: runs,
        runsHasMore: runs.length >= 20,
        loadingMoreRuns: false,
      );
      await loadMessages(silent: silent);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> refreshAll({bool silent = false}) async {
    final teamId = state.selectedTeamId;
    if (teamId == null) {
      await loadInitial();
      return;
    }
    final api = _api;
    if (api != null) {
      try {
        final teams = await api.listTeams();
        if (ref.mounted) state = state.copyWith(teams: teams);
      } catch (_) {
        // keep the previous team list if refresh fails
      }
    }
    await _loadTeamData(teamId, silent: silent);
  }

  Future<void> selectTeam(String teamId) async {
    if (teamId == state.selectedTeamId) return;
    final token = ++_loadToken;
    state = state.copyWith(
      selectedTeamId: teamId,
      activeProjectKey: '',
      clearActiveGroup: true,
      clearActiveGroupSession: true,
      clearDmAgent: true,
      clearActiveDmSession: true,
      messages: const [],
      liveLogs: const {},
      activeTab: WorkspaceTab.chat,
    );
    _connectWs(teamId);
    await _loadTeamData(teamId, token: token);
  }

  Future<void> selectProject(String projectKey) async {
    state = state.copyWith(
      activeProjectKey: projectKey,
      clearActiveGroup: true,
      clearActiveGroupSession: true,
      clearDmAgent: true,
      clearActiveDmSession: true,
      activeTab: WorkspaceTab.chat,
      searchQuery: '',
    );
    await loadMessages();
  }

  Future<void> openChatroom() async {
    state = state.copyWith(
      clearActiveGroup: true,
      clearActiveGroupSession: true,
      clearDmAgent: true,
      clearActiveDmSession: true,
      activeTab: WorkspaceTab.chat,
    );
    await loadMessages();
  }

  Future<void> openGroup(
    String groupId, {
    String? sessionId,
    String? projectKey,
  }) async {
    final sessions = state.groupSessionsFor(groupId);
    final resolvedSessionId = sessionId ??
        (sessions.isNotEmpty ? sessions.first.id : null);
    state = state.copyWith(
      activeProjectKey: projectKey ?? state.activeProjectKey,
      activeGroupId: groupId,
      activeGroupSessionId: resolvedSessionId,
      clearActiveGroupSession: resolvedSessionId == null,
      clearDmAgent: true,
      clearActiveDmSession: true,
      activeTab: WorkspaceTab.chat,
      searchQuery: '',
    );
    await loadMessages();
  }

  Future<void> openDm(
    String agentId, {
    String? sessionId,
    String? projectKey,
  }) async {
    final sessions = state.dmSessionsFor(agentId);
    final resolvedSessionId = sessionId ??
        (sessions.isNotEmpty ? sessions.first.id : null);
    state = state.copyWith(
      activeProjectKey: projectKey ?? state.activeProjectKey,
      dmAgentId: agentId,
      activeDmSessionId: resolvedSessionId,
      clearActiveDmSession: resolvedSessionId == null,
      clearActiveGroup: true,
      clearActiveGroupSession: true,
      activeTab: WorkspaceTab.chat,
      searchQuery: '',
    );
    await loadMessages();
  }

  void setTab(WorkspaceTab tab) {
    state = state.copyWith(activeTab: tab);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<void> setSearchKind(String kind) async {
    state = state.copyWith(searchKind: kind);
    await loadMessages();
  }

  Future<void> loadMessages({bool silent = false}) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    if (!silent) {
      state = state.copyWith(loading: true, clearError: true);
    }
    try {
      final msgs = await api.listMessages(
        teamId,
        limit: _pageLimit,
        groupId: state.activeGroupId,
        groupSessionId: state.activeGroupSessionId,
        dmSessionId: state.activeDmSessionId,
        project: (state.activeGroupId == null && state.dmAgentId == null)
            ? state.activeProjectKey
            : null,
        kind: state.searchKind,
      );
      if (!ref.mounted) return;
      msgs.sort((a, b) => a.seq.compareTo(b.seq));
      state = state.copyWith(
        messages: msgs,
        hasMoreMessages: msgs.length >= _pageLimit,
        loading: false,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> loadOlderMessages() async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null || state.loadingMore || !state.hasMoreMessages) {
      return;
    }
    if (state.messages.isEmpty) return;
    final oldestSeq = state.messages.first.seq;
    state = state.copyWith(loadingMore: true);
    try {
      final older = await api.listMessages(
        teamId,
        limit: _pageLimit,
        beforeSeq: oldestSeq,
        groupId: state.activeGroupId,
        groupSessionId: state.activeGroupSessionId,
        dmSessionId: state.activeDmSessionId,
        project: (state.activeGroupId == null && state.dmAgentId == null)
            ? state.activeProjectKey
            : null,
        kind: state.searchKind,
      );
      if (!ref.mounted) return;
      final existingIds = state.messages.map((m) => m.id).toSet();
      final merged = [
        ...older.where((m) => !existingIds.contains(m.id)),
        ...state.messages,
      ]..sort((a, b) => a.seq.compareTo(b.seq));
      state = state.copyWith(
        messages: merged,
        hasMoreMessages: older.length >= _pageLimit,
        loadingMore: false,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(loadingMore: false, error: e.toString());
    }
  }

  Future<void> sendMessage(
    String body, {
    String kind = 'task',
    String? parentId,
    String targetType = 'team',
    List<String> targetAgentIds = const [],
    String? targetRole,
    String title = '',
    List<String> fileIds = const [],
    String? forceApprovalScope,
    String? projectOverride,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    final trimmed = body.trim();
    if (api == null || teamId == null || trimmed.isEmpty) return;

    state = state.copyWith(sending: true, clearError: true);
    try {
      String resolvedTargetType = targetType;
      List<String>? resolvedTargetAgentIds;
      String? resolvedTargetRole;
      String? groupId;
      String? groupSessionId;
      String? dmSessionId;
      String? project;

      if (state.dmAgentId != null) {
        resolvedTargetType = 'agent';
        resolvedTargetAgentIds = [state.dmAgentId!];
        dmSessionId = state.activeDmSessionId;
      } else if (state.activeGroupId != null) {
        resolvedTargetType = 'group';
        groupId = state.activeGroupId;
        groupSessionId = state.activeGroupSessionId;
      } else {
        resolvedTargetType = targetType;
        resolvedTargetAgentIds =
            targetAgentIds.isNotEmpty ? targetAgentIds : null;
        resolvedTargetRole = targetRole;
        project = projectOverride ?? state.activeProjectKey;
      }

      Map<String, dynamic>? metadata;
      if (resolvedTargetType == 'team' || resolvedTargetType == 'group') {
        final candidates = resolvedTargetType == 'group' && state.activeGroup != null
            ? state.agents
                .where((a) => state.activeGroup!.memberAgentIds.contains(a.id))
                .toList()
            : state.activeGroupAgentsForProject(project);
        final lower = trimmed.toLowerCase();
        final broadcast = RegExp(r'(^|\s)@(all|team)\b', caseSensitive: false)
            .hasMatch(lower);
        final mentionedIds = <String>[];
        for (final a in candidates) {
          final escaped = RegExp.escape(a.name.toLowerCase());
          if (RegExp('(^|\\s)@$escaped\\b', caseSensitive: false).hasMatch(lower)) {
            mentionedIds.add(a.id);
          }
        }
        metadata = {
          'delivery_policy': broadcast
              ? 'all'
              : (mentionedIds.isNotEmpty ? 'mentioned' : 'none'),
          'mention_agent_ids': broadcast ? <String>[] : mentionedIds,
        };
      }

      final created = await api.sendMessage(
        teamId,
        targetType: resolvedTargetType,
        targetAgentIds: resolvedTargetAgentIds,
        targetRole: resolvedTargetRole,
        groupId: groupId,
        groupSessionId: groupSessionId,
        dmSessionId: dmSessionId,
        project: project,
        kind: kind,
        title: title,
        body: trimmed,
        parentId: parentId,
        fileIds: fileIds,
        forceApprovalScope: forceApprovalScope,
        metadata: metadata,
      );
      if (!ref.mounted) return;

      final merged = [...state.messages];
      if (!merged.any((m) => m.id == created.id)) {
        merged.add(created);
        merged.sort((a, b) => a.seq.compareTo(b.seq));
      }
      state = state.copyWith(
        messages: merged,
        sending: false,
        activeDmSessionId:
            created.dmSessionId.isNotEmpty ? created.dmSessionId : null,
        activeGroupSessionId:
            created.groupSessionId.isNotEmpty ? created.groupSessionId : null,
      );
      // Refresh sessions/runs quietly so auto-created sessions appear
      unawaited(_loadTeamData(teamId, silent: true));
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(sending: false, error: e.toString());
    }
  }

  Future<void> updateMessage(
    String messageId, {
    required String title,
    required String body,
    bool requeue = false,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final updated = await api.updateMessage(
      teamId,
      messageId,
      title: title,
      body: body,
      requeue: requeue,
    );
    if (!ref.mounted) return;
    state = state.copyWith(
      messages: state.messages.map((m) => m.id == updated.id ? updated : m).toList(),
      clearError: true,
    );
  }

  Future<void> deleteMessage(String messageId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteMessage(teamId, messageId);
    if (!ref.mounted) return;
    state = state.copyWith(
      messages: state.messages.where((m) => m.id != messageId).toList(),
      clearError: true,
    );
  }

  Future<void> createFeedback({
    String? messageId,
    String? fileId,
    String? approvalId,
    required String kind,
    required String content,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null || content.trim().isEmpty) return;
    final fb = await api.createFeedback(
      teamId,
      messageId: messageId,
      fileId: fileId,
      approvalId: approvalId,
      kind: kind,
      content: content.trim(),
    );
    if (!ref.mounted) return;
    if (messageId != null && messageId.isNotEmpty) {
      final next = state.messages.map((m) {
        if (m.id != messageId) return m;
        return ChatMessage(
          id: m.id,
          teamId: m.teamId,
          seq: m.seq,
          groupId: m.groupId,
          groupSessionId: m.groupSessionId,
          dmSessionId: m.dmSessionId,
          project: m.project,
          senderType: m.senderType,
          senderId: m.senderId,
          senderName: m.senderName,
          senderRole: m.senderRole,
          targetType: m.targetType,
          targetAgentIds: m.targetAgentIds,
          targetRole: m.targetRole,
          kind: m.kind,
          title: m.title,
          body: m.body,
          fileIds: m.fileIds,
          files: m.files,
          parentId: m.parentId,
          metadata: m.metadata,
          deliveries: m.deliveries,
          feedbacks: [...m.feedbacks, fb],
          editedAt: m.editedAt,
          createdAt: m.createdAt,
        );
      }).toList();
      state = state.copyWith(messages: next);
    }
  }

  Future<void> cancelRun(String runId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.cancelAgentRun(teamId, runId);
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteRun(String runId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteAgentRun(teamId, runId);
    if (!ref.mounted) return;
    state = state.copyWith(
      runs: state.runs.where((r) => r.id != runId).toList(),
    );
  }

  Future<void> clearRuns({String? agentId}) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.clearAgentRuns(teamId, agentId: agentId);
    if (!ref.mounted) return;
    final remaining = state.runs
        .where((r) => r.status == 'running' && (agentId == null || r.agentId == agentId))
        .toList();
    state = state.copyWith(
      runs: agentId == null
          ? state.runs.where((r) => r.status == 'running').toList()
          : [...remaining, ...state.runs.where((r) => r.agentId != agentId)],
    );
  }

  Future<void> loadMoreRuns() async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null || state.loadingMoreRuns || !state.runsHasMore) {
      return;
    }
    state = state.copyWith(loadingMoreRuns: true);
    try {
      final more = await api.listAgentRuns(
        teamId,
        limit: 20,
        offset: state.runs.length,
      );
      if (!ref.mounted) return;
      final ids = state.runs.map((r) => r.id).toSet();
      state = state.copyWith(
        runs: [...state.runs, ...more.where((r) => !ids.contains(r.id))],
        runsHasMore: more.length >= 20,
        loadingMoreRuns: false,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(loadingMoreRuns: false, error: e.toString());
    }
  }

  Future<void> dispatchAgent(String agentId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.dispatchAgent(teamId, agentId);
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<Agent?> rotateAgentToken(String agentId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return null;
    final updated = await api.rotateAgentToken(teamId, agentId);
    if (!ref.mounted) return updated;
    state = state.copyWith(
      agents: state.agents.map((a) => a.id == updated.id ? updated : a).toList(),
    );
    return updated;
  }

  Future<void> patchAgent(String agentId, Map<String, dynamic> payload) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final updated = await api.patchAgent(teamId, agentId, payload);
    if (!ref.mounted) return;
    state = state.copyWith(
      agents: state.agents.map((a) => a.id == updated.id ? updated : a).toList(),
    );
  }

  Future<void> createRole({
    required String name,
    String description = '',
    List<String> permissions = const [],
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.createRole(
      teamId,
      name: name,
      description: description,
      permissions: permissions,
    );
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> updateRole(
    String roleId, {
    required String name,
    String description = '',
    List<String> permissions = const [],
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.updateRole(
      teamId,
      roleId,
      name: name,
      description: description,
      permissions: permissions,
    );
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteRole(String roleId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteRole(teamId, roleId);
    if (!ref.mounted) return;
    state = state.copyWith(
      roles: state.roles.where((r) => r.id != roleId).toList(),
    );
  }

  // ---------- Multi-session DM & Group operations ----------

  Future<void> createDmSession(
    String agentId, {
    String title = '',
    String workingDir = '',
    bool worktreeEnabled = false,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final created = await api.createDMSession(
      teamId,
      agentId,
      title: title,
      workingDir: workingDir,
      worktreeEnabled: worktreeEnabled,
    );
    if (!ref.mounted) return;
    final updated = [...state.dmSessions, created];
    state = state.copyWith(dmSessions: updated);
    await openDm(agentId, sessionId: created.id);
  }

  Future<void> deleteDmSession(String sessionId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteDMSession(teamId, sessionId);
    if (!ref.mounted) return;
    final updated = state.dmSessions.where((s) => s.id != sessionId).toList();
    String? nextSessionId = state.activeDmSessionId;
    if (state.activeDmSessionId == sessionId) {
      final remaining = state.dmAgentId != null
          ? updated.where((s) => s.agentId == state.dmAgentId).toList()
          : const <DMSession>[];
      nextSessionId = remaining.isNotEmpty ? remaining.first.id : null;
    }
    state = state.copyWith(
      dmSessions: updated,
      activeDmSessionId: nextSessionId,
      clearActiveDmSession: nextSessionId == null,
    );
    await loadMessages();
  }

  Future<void> resetDmSession(String sessionId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final updatedSession = await api.resetDMSession(teamId, sessionId);
    if (!ref.mounted) return;
    final updated = state.dmSessions
        .map((s) => s.id == updatedSession.id ? updatedSession : s)
        .toList();
    state = state.copyWith(dmSessions: updated);
  }

  Future<void> createGroupSession(String groupId, {String title = ''}) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final created = await api.createGroupSession(teamId, groupId, title: title);
    if (!ref.mounted) return;
    final updated = [...state.groupSessions, created];
    state = state.copyWith(groupSessions: updated);
    await openGroup(groupId, sessionId: created.id);
  }

  Future<void> deleteGroupSession(String sessionId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteGroupSession(teamId, sessionId);
    if (!ref.mounted) return;
    final updated = state.groupSessions.where((s) => s.id != sessionId).toList();
    String? nextSessionId = state.activeGroupSessionId;
    if (state.activeGroupSessionId == sessionId) {
      final remaining = state.activeGroupId != null
          ? updated.where((s) => s.groupId == state.activeGroupId).toList()
          : const <GroupSession>[];
      nextSessionId = remaining.isNotEmpty ? remaining.first.id : null;
    }
    state = state.copyWith(
      groupSessions: updated,
      activeGroupSessionId: nextSessionId,
      clearActiveGroupSession: nextSessionId == null,
    );
    await loadMessages();
  }

  Future<void> resetGroupSessionAgent(String sessionId, String agentId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final updatedSession =
        await api.resetGroupSessionAgent(teamId, sessionId, agentId);
    if (!ref.mounted) return;
    final updated = state.groupSessions
        .map((s) => s.id == updatedSession.id ? updatedSession : s)
        .toList();
    state = state.copyWith(groupSessions: updated);
  }

  Future<void> resetAgentSharedSession(String agentId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final updatedAgent = await api.resetAgentSharedSession(teamId, agentId);
    if (!ref.mounted) return;
    final updated = state.agents
        .map((a) => a.id == updatedAgent.id ? updatedAgent : a)
        .toList();
    state = state.copyWith(agents: updated);
  }

  // ---------- Approvals & Runs ----------

  Future<void> reviewApproval(
    String approvalId,
    String decision, {
    String note = '',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.reviewApproval(teamId, approvalId, decision: decision, note: note);
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteApproval(String approvalId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteApproval(teamId, approvalId);
    if (!ref.mounted) return;
    state = state.copyWith(
      approvals: state.approvals.where((a) => a.id != approvalId).toList(),
    );
  }

  Future<String> fetchRunLogs(String runId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return '';
    return api.getRunLogs(teamId, runId);
  }

  Future<({String logs, List<RunLogChunk> entries})> fetchRunLogDetails(
    String runId,
  ) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) {
      return (logs: '', entries: const <RunLogChunk>[]);
    }
    return api.getRunLogDetails(teamId, runId);
  }

  Future<List<Feedback>> fetchFileFeedbacks(String fileId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return const [];
    return api.listFeedbacks(teamId, fileId: fileId);
  }

  Future<List<int>> fetchFileBytes(String fileId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return const [];
    return api.getFileBytes(teamId, fileId);
  }

  // ---------- Teams / Projects / Groups / Agents / Files CRUD ----------

  Future<void> createTeam({required String name, String description = ''}) async {
    final api = _api;
    if (api == null) return;
    final created = await api.createTeam(name: name, description: description);
    if (!ref.mounted) return;
    final teams = await api.listTeams();
    if (!ref.mounted) return;
    state = state.copyWith(teams: teams);
    await selectTeam(created.id);
  }

  Future<void> updateTeam(
    String teamId, {
    required String name,
    String description = '',
  }) async {
    final api = _api;
    if (api == null) return;
    await api.updateTeam(teamId, name: name, description: description);
    if (!ref.mounted) return;
    final teams = await api.listTeams();
    if (!ref.mounted) return;
    state = state.copyWith(teams: teams);
  }

  Future<void> deleteTeam(String teamId) async {
    final api = _api;
    if (api == null) return;
    await api.deleteTeam(teamId);
    if (!ref.mounted) return;
    await loadInitial();
  }

  Future<void> createProject({
    required String name,
    String key = '',
    String description = '',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final created = await api.createProject(
      teamId,
      name: name,
      key: key,
      description: description,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
    if (!ref.mounted) return;
    await selectProject(created.key);
  }

  Future<void> updateProject(
    String projectId, {
    required String name,
    String description = '',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.updateProject(
      teamId,
      projectId,
      name: name,
      description: description,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteProject(String projectId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteProject(teamId, projectId);
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> createChatGroup({
    required String name,
    String description = '',
    required List<String> memberAgentIds,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final created = await api.createChatGroup(
      teamId,
      name: name,
      description: description,
      memberAgentIds: memberAgentIds,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
    if (!ref.mounted) return;
    await openGroup(created.id);
  }

  Future<void> updateChatGroup(
    String groupId, {
    required String name,
    String description = '',
    required List<String> memberAgentIds,
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.updateChatGroup(
      teamId,
      groupId,
      name: name,
      description: description,
      memberAgentIds: memberAgentIds,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteChatGroup(String groupId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteChatGroup(teamId, groupId);
    if (!ref.mounted) return;
    if (state.activeGroupId == groupId) {
      state = state.copyWith(
        clearActiveGroup: true,
        clearActiveGroupSession: true,
      );
    }
    await _loadTeamData(teamId, silent: true);
  }

  Future<Agent?> createAgent({
    required String name,
    required String role,
    String project = '',
    String description = '',
    List<String> permissions = const [],
    String approvalMode = 'auto',
    String approverScope = 'human_or_agent',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return null;
    final created = await api.createAgent(
      teamId,
      name: name,
      role: role,
      project: project,
      description: description,
      permissions: permissions,
      approvalMode: approvalMode,
      approverScope: approverScope,
    );
    if (!ref.mounted) return created;
    await _loadTeamData(teamId, silent: true);
    return created;
  }

  Future<void> updateAgent(
    String agentId, {
    required String name,
    required String role,
    String project = '',
    String description = '',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.updateAgent(
      teamId,
      agentId,
      name: name,
      role: role,
      project: project,
      description: description,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<void> deleteAgent(String agentId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteAgent(teamId, agentId);
    if (!ref.mounted) return;
    if (state.dmAgentId == agentId) {
      state = state.copyWith(clearDmAgent: true, clearActiveDmSession: true);
    }
    await _loadTeamData(teamId, silent: true);
  }

  Future<String> fetchFileContent(String fileId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return '';
    return api.getFileContent(teamId, fileId);
  }

  Future<void> createTextFile({
    required String name,
    required String content,
    String description = '',
    String contentType = 'text/markdown',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.createTextFile(
      teamId,
      name: name,
      content: content,
      description: description,
      contentType: contentType,
    );
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }

  Future<ArtifactFile?> uploadFile({
    required String filename,
    required List<int> bytes,
    String description = '',
    String contentType = 'application/octet-stream',
  }) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return null;
    final uploaded = await api.uploadFile(
      teamId,
      filename: filename,
      bytes: bytes,
      description: description,
      contentType: contentType,
    );
    if (!ref.mounted) return uploaded;
    state = state.copyWith(files: [uploaded, ...state.files.where((f) => f.id != uploaded.id)]);
    return uploaded;
  }

  Future<void> searchFiles(String query) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    final files = await api.listFiles(teamId, query: query);
    if (!ref.mounted) return;
    state = state.copyWith(files: files);
  }

  Future<void> deleteFile(String fileId) async {
    final api = _api;
    final teamId = state.selectedTeamId;
    if (api == null || teamId == null) return;
    await api.deleteFile(teamId, fileId);
    if (!ref.mounted) return;
    await _loadTeamData(teamId, silent: true);
  }
}

final workspaceProvider =
    NotifierProvider<WorkspaceNotifier, WorkspaceState>(WorkspaceNotifier.new);

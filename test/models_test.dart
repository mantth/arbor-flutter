import 'package:ateam_flutter/core/constants.dart';
import 'package:ateam_flutter/core/i18n.dart';
import 'package:ateam_flutter/core/translations.dart';
import 'package:ateam_flutter/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('models parity', () {
    test('Agent parses runtime, permissions and policy fields', () {
      final agent = Agent.fromJson({
        'id': 'a-1',
        'team_id': 't-1',
        'name': 'Backend',
        'role': 'backend',
        'project': 'core',
        'description': 'API',
        'permissions': ['message.send', 'file.read'],
        'online': true,
        'pending_count': 2,
        'awaiting_approval_count': 1,
        'runtime_type': 'claude_code',
        'binary_path': '/usr/bin/claude',
        'terminal_command': 'claude',
        'working_dir': '/repo',
        'worktree_enabled': true,
        'auto_dispatch': true,
        'extra_args': ['--print'],
        'env_overrides': {'A': '1'},
        'max_hops': 8,
        'approval_mode': 'require_approval',
        'approver_scope': 'human_only',
        'strict_fifo': false,
        'token': 'at_x',
      });
      expect(agent.agentRuntimeType, 'claude_code');
      expect(agent.permissions, ['message.send', 'file.read']);
      expect(agent.pendingCount, 2);
      expect(agent.awaitingApprovalCount, 1);
      expect(agent.worktreeEnabled, true);
      expect(agent.autoDispatch, true);
      expect(agent.maxHops, 8);
      expect(agent.approverScope, 'human_only');
      expect(agent.strictFifo, false);
      expect(agent.isLocalRuntime, true);
    });

    test('ChatMessage parses files, feedbacks, editedAt and deliveries', () {
      final msg = ChatMessage.fromJson({
        'id': 'm-1',
        'team_id': 't-1',
        'seq': 7,
        'sender_type': 'human',
        'sender_id': 'u-1',
        'sender_name': 'Alice',
        'target_type': 'agent',
        'target_agent_ids': ['a-1'],
        'kind': 'task',
        'title': 'Ship',
        'body': 'Do it',
        'file_ids': ['f-1'],
        'files': [
          {
            'id': 'f-1',
            'team_id': 't-1',
            'name': 'spec.md',
            'version': 3,
            'size_bytes': 1200,
            'sha256': 'abc',
          }
        ],
        'deliveries': [
          {
            'id': 'd-1',
            'recipient_agent_id': 'a-1',
            'recipient_name': 'Backend',
            'status': 'awaiting_approval',
            'ack_note': 'note',
          }
        ],
        'feedbacks': [
          {
            'id': 'fb-1',
            'team_id': 't-1',
            'message_id': 'm-1',
            'kind': 'suggestion',
            'content': 'Consider tests',
            'author_name': 'Bob',
          }
        ],
        'edited_at': '2026-01-02T03:04:05Z',
      });
      expect(msg.files.single.version, 3);
      expect(msg.files.single.sha256, 'abc');
      expect(msg.deliveries.single.ackNote, 'note');
      expect(msg.feedbacks.single.kind, 'suggestion');
      expect(msg.editedAt, isNotNull);
      expect(msg.isDirectHumanAgent('a-1'), true);
    });

    test('Approval parses reviewer and scope fields', () {
      final ap = Approval.fromJson({
        'id': 'ap-1',
        'team_id': 't-1',
        'message_id': 'm-1',
        'sender_name': 'Alice',
        'target_agent_name': 'Backend',
        'status': 'changes_requested',
        'approver_scope': 'any_member',
        'reviewer_name': 'Bob',
        'review_note': 'fix',
        'reviewed_at': '2026-01-02T03:04:05Z',
        'created_at': '2026-01-01T03:04:05Z',
      });
      expect(ap.approverScope, 'any_member');
      expect(ap.reviewerName, 'Bob');
      expect(ap.reviewNote, 'fix');
      expect(ap.reviewedAt, isNotNull);
    });

    test('Diff and terminal models parse', () {
      final summary = AgentDiffSummary.fromJson({
        'agent_id': 'a-1',
        'branch': 'ateam/a',
        'worktree_enabled': true,
        'files': [
          {'path': 'a.go', 'status': 'modified', 'additions': 2, 'deletions': 1}
        ],
        'additions': 2,
        'deletions': 1,
        'commits_ahead': 1,
      });
      expect(summary.files.single.path, 'a.go');
      expect(summary.commitsAhead, 1);

      final shells = TerminalShellsInfo.fromJson({
        'platform': 'linux',
        'default_id': 'bash',
        'shells': [
          {'id': 'bash', 'label': 'Bash', 'available': true, 'default': true}
        ],
      });
      expect(shells.shells.single.isDefault, true);
    });
  });

  group('i18n', () {
    test('translation table covers zh and en equally', () {
      for (final key in kTranslationKeys) {
        final zh = S(AppLang.zh).t(key);
        final en = S(AppLang.en).t(key);
        expect(zh, isNotEmpty, reason: 'zh missing $key');
        expect(en, isNotEmpty, reason: 'en missing $key');
      }
    });

    test('extra keys resolve for zh and en', () {
      expect(S(AppLang.zh).t('sendOptions'), '发送选项');
      expect(S(AppLang.en).t('sendOptions'), 'Send Options');
      expect(S(AppLang.en).t('scope_human_only_label'), isNotEmpty);
      expect(S(AppLang.zh).kindLabel('all'), '全部类型');
    });
  });

  group('constants', () {
    test('permissions and role presets are present', () {
      expect(kAllPermissions.length, 10);
      expect(kRolePresetPermissions.keys, containsAll(['lead', 'developer', 'reviewer', 'observer']));
      expect(runtimeLabel('acp', true), 'ACP 协议');
    });
  });
}

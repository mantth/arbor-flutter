import 'package:material_ui/material_ui.dart';

class RoleVisual {
  const RoleVisual(this.icon, this.label);
  final IconData icon;
  final String label;
}

const Map<String, RoleVisual> kRoleVisuals = {
  'lead': RoleVisual(Icons.workspace_premium_outlined, 'Lead'),
  'architect': RoleVisual(Icons.architecture_outlined, 'Architect'),
  'developer': RoleVisual(Icons.code_rounded, 'Developer'),
  'frontend': RoleVisual(Icons.desktop_windows_outlined, 'Frontend'),
  'backend': RoleVisual(Icons.dns_outlined, 'Backend'),
  'fullstack': RoleVisual(Icons.layers_outlined, 'Full-stack'),
  'mobile': RoleVisual(Icons.smartphone_outlined, 'Mobile'),
  'designer': RoleVisual(Icons.draw_outlined, 'Designer'),
  'product': RoleVisual(Icons.lightbulb_outline_rounded, 'Product'),
  'project': RoleVisual(Icons.checklist_rounded, 'Project'),
  'qa': RoleVisual(Icons.bug_report_outlined, 'QA'),
  'devops': RoleVisual(Icons.cloud_outlined, 'DevOps'),
  'security': RoleVisual(Icons.verified_user_outlined, 'Security'),
  'data': RoleVisual(Icons.bar_chart_rounded, 'Data'),
  'ai': RoleVisual(Icons.psychology_outlined, 'AI / ML'),
  'database': RoleVisual(Icons.storage_rounded, 'Database'),
  'docs': RoleVisual(Icons.description_outlined, 'Documentation'),
  'research': RoleVisual(Icons.biotech_outlined, 'Research'),
  'marketing': RoleVisual(Icons.campaign_outlined, 'Marketing'),
  'sales': RoleVisual(Icons.trending_up_rounded, 'Sales'),
  'support': RoleVisual(Icons.headset_mic_outlined, 'Support'),
  'operations': RoleVisual(Icons.settings_outlined, 'Operations'),
  'legal': RoleVisual(Icons.balance_outlined, 'Legal'),
  'finance': RoleVisual(Icons.paid_outlined, 'Finance'),
  'hr': RoleVisual(Icons.people_outline_rounded, 'People / HR'),
  'reviewer': RoleVisual(Icons.fact_check_outlined, 'Reviewer'),
  'observer': RoleVisual(Icons.visibility_outlined, 'Observer'),
  'consultant': RoleVisual(Icons.business_center_outlined, 'Consultant'),
  'founder': RoleVisual(Icons.rocket_launch_outlined, 'Founder'),
  'mentor': RoleVisual(Icons.school_outlined, 'Mentor'),
  'localization': RoleVisual(Icons.translate_rounded, 'Localization'),
  'community': RoleVisual(Icons.forum_outlined, 'Community'),
  'customer-success': RoleVisual(Icons.volunteer_activism_outlined, 'Customer Success'),
  'default': RoleVisual(Icons.smart_toy_outlined, 'Agent'),
};

final List<MapEntry<String, RegExp>> _matchers = [
  MapEntry('fullstack', RegExp(r'full[\s_-]?stack|全栈', caseSensitive: false)),
  MapEntry('architect', RegExp(r'architect|架构', caseSensitive: false)),
  MapEntry(
    'lead',
    RegExp(r'tech(?:nical)?\s*lead|team\s*lead|engineering\s*manager|lead|研发经理|技术经理|组长|主管',
        caseSensitive: false),
  ),
  MapEntry('mobile', RegExp(r'mobile|ios|android|flutter|react\s*native|移动端|客户端', caseSensitive: false)),
  MapEntry('frontend', RegExp(r'front[\s_-]?end|前端|web\s*(?:dev|engineer)|ui\s*engineer', caseSensitive: false)),
  MapEntry('backend', RegExp(r'back[\s_-]?end|后端|server[\s_-]?side|api\s*engineer', caseSensitive: false)),
  MapEntry('devops', RegExp(r'devops|sre|site[\s_-]?reliability|infra|运维|云平台', caseSensitive: false)),
  MapEntry('security', RegExp(r'security|secops|pentest|安全', caseSensitive: false)),
  MapEntry('qa', RegExp(r'\bqa\b|quality[\s_-]?assurance|tester|testing|测试|质量', caseSensitive: false)),
  MapEntry('database', RegExp(r'database|dba|数据库', caseSensitive: false)),
  MapEntry('data', RegExp(r'\bdata\b|analytics|数据', caseSensitive: false)),
  MapEntry('ai', RegExp(r'\bai\b|\bml\b|machine\s*learning|人工智能|算法', caseSensitive: false)),
  MapEntry('designer', RegExp(r'design|ui/ux|设计师|设计', caseSensitive: false)),
  MapEntry('product', RegExp(r'product|产品', caseSensitive: false)),
  MapEntry('project', RegExp(r'project\s*manager|pm\b|项目经理', caseSensitive: false)),
  MapEntry('reviewer', RegExp(r'review|审核|评审', caseSensitive: false)),
  MapEntry('observer', RegExp(r'observer|观察', caseSensitive: false)),
  MapEntry('docs', RegExp(r'doc|writer|文档', caseSensitive: false)),
  MapEntry('research', RegExp(r'research|研究', caseSensitive: false)),
  MapEntry('marketing', RegExp(r'marketing|市场', caseSensitive: false)),
  MapEntry('sales', RegExp(r'sales|销售', caseSensitive: false)),
  MapEntry('support', RegExp(r'support|客服|支持', caseSensitive: false)),
  MapEntry('operations', RegExp(r'operations|运营', caseSensitive: false)),
  MapEntry('consultant', RegExp(r'consultant|顾问', caseSensitive: false)),
  MapEntry('founder', RegExp(r'founder|创始人', caseSensitive: false)),
  MapEntry('mentor', RegExp(r'mentor|导师', caseSensitive: false)),
  MapEntry('localization', RegExp(r'localization|翻译|本地化', caseSensitive: false)),
];

String roleIconKey(String role) {
  final r = role.trim().toLowerCase();
  if (r.isEmpty) return 'default';
  if (kRoleVisuals.containsKey(r)) return r;
  for (final entry in _matchers) {
    if (entry.value.hasMatch(r)) return entry.key;
  }
  return 'default';
}

IconData roleIconData(String? role) => kRoleVisuals[roleIconKey(role ?? '')]!.icon;

class RoleIcon extends StatelessWidget {
  const RoleIcon({super.key, this.role, this.size = 16, this.color});

  final String? role;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Icon(
      roleIconData(role),
      size: size,
      color: color ?? ArborColorsFallback.of(context).textSecondary,
    );
  }
}

/// Small indirection so widgets can resolve colors without importing the theme
/// file everywhere.
class ArborColorsFallback {
  static dynamic of(BuildContext context) => _FallbackColors(context);
}

class _FallbackColors {
  _FallbackColors(this.context);
  final BuildContext context;
  Color get textSecondary => Theme.of(context).colorScheme.onSurfaceVariant;
}

import 'package:material_ui/material_ui.dart';

import 'role_icon.dart';

class AgentAvatar extends StatelessWidget {
  const AgentAvatar({
    super.key,
    required this.name,
    this.id = '',
    this.role = '',
    this.human = false,
    this.online = false,
    this.showStatus = true,
    this.size = 30,
  });

  final String name;
  final String id;
  final String role;
  final bool human;
  final bool online;
  final bool showStatus;
  final double size;

  static const _tones = [
    Color(0xFF5272A2), // indigo-600 (steel blue)
    Color(0xFF0891B2), // cyan-600
    Color(0xFF7C3AED), // violet-600
    Color(0xFFDB2777), // pink-600
    Color(0xFFEA580C), // orange-600
    Color(0xFF059669), // emerald-600
  ];

  Color _toneFor(String seed) {
    if (human) return _tones.first;
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash += code;
    }
    return _tones[hash % _tones.length];
  }

  @override
  Widget build(BuildContext context) {
    final seed = id.isNotEmpty ? id : name;
    final color = _toneFor(seed);
    final dotSize = size <= 22 ? size * 0.3 : size * 0.28;
    final iconSize = size >= 38 ? size * 0.48 : size * 0.52;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: human
                ? Icon(Icons.person_outline_rounded, size: iconSize, color: Colors.white)
                : role.isNotEmpty
                    ? RoleIcon(role: role, size: iconSize, color: Colors.white)
                    : Text(
                        name.trim().isEmpty
                            ? '?'
                            : name.trim().substring(
                                0,
                                name.trim().length >= 2 ? 2 : 1,
                              ).toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: size * 0.36,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
          ),
          if (showStatus)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: online ? const Color(0xFF34D399) : const Color(0xFF94A3B8),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.surface,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

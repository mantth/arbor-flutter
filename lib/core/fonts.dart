import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Font stacks and text-metric helpers tuned for consistent rendering
/// across platforms, especially Windows.
class ArborFonts {
  ArborFonts._();

  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Snap scaled font sizes to integer physical pixels on Windows to avoid
  /// blurry/jagged glyph rasterization at fractional sizes and DPI scales
  /// (e.g. 9.5px / 11.5px at 125%).
  static bool get snapTextMetrics => isWindows;

  /// Use a single CJK-capable UI family on Windows. Flutter otherwise renders
  /// Latin with Segoe UI and falls back per-glyph to mixed CJK fonts (SimSun,
  /// Yu Gothic UI, Microsoft JhengHei UI, ...), which produces inconsistent
  /// stroke weights and jagged Chinese glyphs.
  static String? get uiFamily => isWindows ? 'Microsoft YaHei UI' : null;

  static List<String>? get uiFallback => isWindows
      ? const <String>['Microsoft YaHei', 'Segoe UI', 'Arial']
      : null;

  /// Deterministic monospace stack. `monospace` is not a real font family on
  /// Windows, so Flutter falls back to the default UI font or an unhinted CJK
  /// font. Listing concrete per-platform families keeps code/diff/terminal
  /// text monospaced and crisp everywhere.
  static const String mono = 'Cascadia Mono';

  static const List<String> monoFallback = <String>[
    'Consolas',
    'Cascadia Code',
    'SF Mono',
    'Menlo',
    'Monaco',
    'DejaVu Sans Mono',
    'Liberation Mono',
    'Noto Sans Mono CJK SC',
    'Microsoft YaHei UI',
    'PingFang SC',
    'monospace',
    'Courier New',
    'sans-serif',
  ];
}

/// Wraps another [TextScaler] and rounds the resulting font size to the
/// nearest integer physical pixel.
class ArborPixelSnappedTextScaler extends TextScaler {
  const ArborPixelSnappedTextScaler(this.base, this.devicePixelRatio);

  final TextScaler base;
  final double devicePixelRatio;

  @override
  double scale(double fontSize) {
    final scaled = base.scale(fontSize);
    if (!scaled.isFinite || scaled <= 0) return scaled;
    if (!devicePixelRatio.isFinite || devicePixelRatio <= 0) return scaled;
    final physical = (scaled * devicePixelRatio).roundToDouble();
    if (physical <= 0) return scaled;
    return physical / devicePixelRatio;
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => base.textScaleFactor;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ArborPixelSnappedTextScaler &&
            other.base == base &&
            other.devicePixelRatio == devicePixelRatio;
  }

  @override
  int get hashCode => Object.hash(base, devicePixelRatio);
}

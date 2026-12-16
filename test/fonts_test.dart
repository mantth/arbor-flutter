import 'package:arbor_flutter/core/fonts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pixel-snapped text scaler rounds to integer physical pixels', () {
    const dpr1 = ArborPixelSnappedTextScaler(TextScaler.noScaling, 1.0);
    expect(dpr1.scale(11.5), 12.0);
    expect(dpr1.scale(12.0), 12.0);

    const dpr125 = ArborPixelSnappedTextScaler(TextScaler.noScaling, 1.25);
    expect(dpr125.scale(11.5), closeTo(11.2, 1e-9)); // 14.375px -> 14px
    expect(dpr125.scale(12.0), 12.0); // 15px -> 15px

    const scaled = ArborPixelSnappedTextScaler(
      TextScaler.linear(1.5),
      2.0,
    );
    expect(scaled.scale(11.0), closeTo(16.5, 1e-9)); // 33px -> 33px
  });

  test('pixel-snapped text scaler keeps value equality', () {
    const a = ArborPixelSnappedTextScaler(TextScaler.noScaling, 1.25);
    const b = ArborPixelSnappedTextScaler(TextScaler.linear(1.0), 1.25);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });
}

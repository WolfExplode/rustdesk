import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hbb/common/widgets/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

Future<double> swipe(WidgetTester tester, int milliseconds,
    {double sensitivity = 1, double maxGain = 4}) async {
  double travel = 0;
  await tester.pumpWidget(RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      CustomTouchGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<CustomTouchGestureRecognizer>(
        CustomTouchGestureRecognizer.new,
        (r) => r
          ..oneFingerMouseMotion =
              ((start) => MouseMotion(sensitivity, maxGain, start))
          ..onOneFingerPanStart = (d) {
            expect(d.kind, PointerDeviceKind.touch);
          }
          ..onOneFingerPanUpdate = (d) => travel += d.delta.dx,
      ),
    },
    child: const SizedBox.expand(),
  ));
  final finger = await tester.startGesture(const Offset(100, 100));
  for (var i = 1; i <= 8; i++) {
    await finger.moveBy(const Offset(10, 0),
        timeStamp: Duration(milliseconds: i * milliseconds));
  }
  await finger.up(timeStamp: Duration(milliseconds: 9 * milliseconds));
  await tester.pump(const Duration(milliseconds: 250));
  return travel;
}

void main() {
  testWidgets('equal swipes travel farther with speed up to the chosen limit',
      (tester) async {
    final slow = await swipe(tester, 120);
    final medium = await swipe(tester, 15);
    final fast = await swipe(tester, 5);
    expect(slow, greaterThan(0));
    expect(medium, inExclusiveRange(slow, fast));
    expect(fast, slow * 4);
  });

  testWidgets('sensitivity scales both speeds equally with acceleration off',
      (tester) async {
    final normal = await swipe(tester, 120, maxGain: 1);
    for (final interval in [5, 120]) {
      expect(await swipe(tester, interval, sensitivity: 0.5, maxGain: 1),
          normal / 2);
    }
  });
}

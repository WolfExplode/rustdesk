import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hbb/common/widgets/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _target(double factor, List<String> events) {
  return RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      TapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
        TapGestureRecognizer.new,
        (recognizer) => recognizer.onTap = () => events.add('click'),
      ),
      CustomTouchGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<CustomTouchGestureRecognizer>(
        CustomTouchGestureRecognizer.new,
        (recognizer) => recognizer
          ..oneFingerTouchPanFactor = ((_) => factor)
          ..onOneFingerPanStart = (details) {
            if (details.kind == PointerDeviceKind.touch) events.add('touch');
          }
          ..onOneFingerPanUpdate = (details) {
            if (details.delta.dx > 0) events.add('move');
          },
      ),
    },
    child: const SizedBox.expand(),
  );
}

void main() {
  testWidgets('short setting moves the cursor during a small swipe',
      (tester) async {
    final events = <String>[];
    await tester.pumpWidget(_target(0.25, events));

    final finger = await tester.startGesture(const Offset(100, 100));
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(const Offset(2, 0));
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(events, ['touch', 'move', 'move']);
    await finger.up();
    await tester.pump(kDoubleTapTimeout);
  });

  testWidgets('a small finger wobble still registers as a tap',
      (tester) async {
    final events = <String>[];
    await tester.pumpWidget(_target(0.25, events));

    final finger = await tester.startGesture(const Offset(100, 100));
    await finger.moveBy(const Offset(2, 0));
    await finger.up();
    await tester.pump(kDoubleTapTimeout);
    expect(events, ['click']);
  });

  testWidgets('default setting waits past the small swipe distance',
      (tester) async {
    final events = <String>[];
    await tester.pumpWidget(_target(1, events));

    final finger = await tester.startGesture(const Offset(100, 100));
    await finger.moveBy(const Offset(12, 0));
    expect(events, isEmpty);
    await finger.up();
    await tester.pump(kDoubleTapTimeout);
  });
}

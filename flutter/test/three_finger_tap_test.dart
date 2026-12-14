import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hbb/common/widgets/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

Widget tapTarget(List<String> clicks) {
  return RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      TapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
        TapGestureRecognizer.new,
        (recognizer) => recognizer.onTap = () => clicks.add('left'),
      ),
      DoubleTapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
        DoubleTapGestureRecognizer.new,
        (recognizer) => recognizer.onDoubleTap = () => clicks.add('double'),
      ),
      LongPressGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
        LongPressGestureRecognizer.new,
        (recognizer) => recognizer.onLongPress = () => clicks.add('long'),
      ),
      HoldTapMoveGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<HoldTapMoveGestureRecognizer>(
        HoldTapMoveGestureRecognizer.new,
        (recognizer) {
          recognizer.ignoreOverlappingTouches = true;
          recognizer.onHoldDragStart = (_) => clicks.add('drag');
          recognizer.onHoldDragUpdate = (_) => clicks.add('move');
          recognizer.onHoldDragEnd = (_) => clicks.add('release');
        },
      ),
      DoubleFinerTapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<DoubleFinerTapGestureRecognizer>(
        DoubleFinerTapGestureRecognizer.new,
        (recognizer) {
          recognizer.onDoubleFinerTapDown = (_) {};
          recognizer.onDoubleFinerTap = (_) => clicks.add('right');
          recognizer.onThreeFingerTap = (_) => clicks.add('middle');
        },
      ),
      CustomTouchGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<CustomTouchGestureRecognizer>(
        CustomTouchGestureRecognizer.new,
        (recognizer) {
          recognizer.onThreeFingerHorizontalSwipe = (direction) {
            clicks.add(direction == AxisDirection.left ? 'back' : 'forward');
          };
          recognizer.onThreeFingerVerticalDragUpdate = (details) {
            if (details.delta.dy != 0) clicks.add('scroll');
          };
        },
      ),
    },
    child: const SizedBox.expand(),
  );
}

Future<void> swipeWithThreeFingers(WidgetTester tester, Offset step) async {
  final fingers = [
    await tester.startGesture(const Offset(200, 100)),
    await tester.startGesture(const Offset(224, 100)),
    await tester.startGesture(const Offset(248, 100)),
  ];
  for (var i = 0; i < 6; i++) {
    for (final finger in fingers) {
      await finger.moveBy(step);
    }
  }
  for (final finger in fingers) {
    await finger.up();
  }
  await tester.pump(kDoubleTapTimeout);
}

void main() {
  testWidgets('tap then hold and drag works repeatedly', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(tapTarget(events));
    const position = Offset(100, 100);
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(position);
      await tester.pump(const Duration(milliseconds: 100));
      final finger = await tester.startGesture(position);
      await tester.pump(kLongPressTimeout);
      await finger.moveBy(const Offset(40, 0));
      await finger.up();
      await tester.pump(kDoubleTapTimeout);
      expect(events, ['drag', 'move', 'release']);
      events.clear();
    }
  });

  testWidgets('three overlapping taps produce one middle click',
      (tester) async {
    final clicks = <String>[];
    await tester.pumpWidget(tapTarget(clicks));

    final first = await tester.startGesture(const Offset(100, 100));
    final second = await tester.startGesture(const Offset(124, 100));
    final third = await tester.startGesture(const Offset(148, 100));
    await tester.pump(const Duration(milliseconds: 90));
    await second.up();
    await first.up();
    await third.up();
    await tester.pump(kDoubleTapTimeout);

    expect(clicks, ['middle']);
  });

  testWidgets('two overlapping taps still produce one right click',
      (tester) async {
    final clicks = <String>[];
    await tester.pumpWidget(tapTarget(clicks));

    final first = await tester.startGesture(const Offset(100, 100));
    final second = await tester.startGesture(const Offset(124, 100));
    await first.up();
    await second.up();
    await tester.pump(kDoubleTapTimeout);

    expect(clicks, ['right']);
  });

  testWidgets('a rightward three-finger swipe goes forward once',
      (tester) async {
    final clicks = <String>[];
    await tester.pumpWidget(tapTarget(clicks));
    await swipeWithThreeFingers(tester, const Offset(15, 2));
    expect(clicks, ['forward']);
  });

  testWidgets('a leftward three-finger swipe goes back once', (tester) async {
    final clicks = <String>[];
    await tester.pumpWidget(tapTarget(clicks));
    await swipeWithThreeFingers(tester, const Offset(-15, 2));
    expect(clicks, ['back']);
  });

  testWidgets('a vertical three-finger swipe only scrolls', (tester) async {
    final clicks = <String>[];
    await tester.pumpWidget(tapTarget(clicks));
    await swipeWithThreeFingers(tester, const Offset(2, 15));
    expect(clicks, isNotEmpty);
    expect(clicks, everyElement('scroll'));
  });
}

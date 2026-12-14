import 'package:flutter_hbb/common/widgets/remote_input.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> scrollSteps(double delta, int sensitivity) {
  final scroll = ThreeFingerScroll();
  return [
    for (var i = 0; i < 20; i++) scroll.update(delta, sensitivity),
  ].where((step) => step != 0).toList();
}

void main() {
  test('default three-finger scroll sends half as many steps as 100%', () {
    final sensitivity = AndroidMouseSetting.scrollSensitivity.initial;
    for (final direction in [-1, 1]) {
      final delta = direction * 5.0;
      expect(scrollSteps(delta, 100), List.filled(20, direction));
      expect(scrollSteps(delta, sensitivity), List.filled(10, direction));
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/generated_bridge.dart';
import 'package:flutter_hbb/mobile/widgets/android_session_toolbar_slot.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Binding extends Fake implements RustdeskImpl {
  String chatOption = '';

  @override
  String mainGetLocalOption({required String key, dynamic hint}) =>
      key == kOptionShowAndroidChatButton ? chatOption : '';

  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;
}

void main() {
  late _Binding binding;

  setUp(() {
    binding = _Binding();
    platformFFI.setBindingForTesting(binding);
  });

  test('Chat is off until explicitly enabled', () {
    expect(showAndroidChatButton, isFalse);
    binding.chatOption = 'Y';
    expect(showAndroidChatButton, isTrue);
    binding.chatOption = 'N';
    expect(showAndroidChatButton, isFalse);
  });

  testWidgets('The toolbar button switches input mode in both directions',
      (tester) async {
    var touchMode = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => AndroidInputModeButton(
            touchMode: touchMode,
            onSwitchMode: () => setState(() => touchMode = !touchMode),
          ),
        ),
      ),
    ));
    expect(find.byIcon(Icons.mouse), findsOneWidget);

    await tester.tap(find.byTooltip('Touch mode'));
    await tester.pump();
    expect(find.byIcon(Icons.touch_app), findsOneWidget);

    await tester.tap(find.byTooltip('Mouse mode'));
    await tester.pump();
    expect(find.byIcon(Icons.mouse), findsOneWidget);
  });
}

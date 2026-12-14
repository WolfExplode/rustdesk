import 'package:flutter/material.dart';

import '../../common.dart';
import '../../consts.dart';
import '../../models/platform_model.dart';

bool get showAndroidChatButton =>
    bind.mainGetLocalOption(key: kOptionShowAndroidChatButton) == 'Y';

class AndroidInputModeButton extends StatelessWidget {
  const AndroidInputModeButton({
    super.key,
    required this.touchMode,
    required this.onSwitchMode,
  });

  final bool touchMode;
  final VoidCallback onSwitchMode;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      color: Colors.white,
      icon: Icon(touchMode ? Icons.touch_app : Icons.mouse),
      tooltip: translate(touchMode ? 'Mouse mode' : 'Touch mode'),
      onPressed: onSwitchMode,
    );
  }
}

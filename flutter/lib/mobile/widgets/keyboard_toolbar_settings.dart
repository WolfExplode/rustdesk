import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../common.dart';
import '../../models/platform_model.dart';
import '../keyboard_toolbar.dart';

const _option = 'mobile-keyboard-toolbar-hidden';
final hiddenToolbarKeys = Rx<Set<String>>(bind
    .mainGetLocalOption(key: _option)
    .split(',')
    .where((id) => id.isNotEmpty)
    .toSet());

Future<void> showKeyboardToolbarSettings(BuildContext context) async {
  final hidden = {...hiddenToolbarKeys.value};
  final groups = toolbarRows({});
  String label(String id) {
    if (id == 'Pin') return translate('Pin Toolbar');
    if (id == 'More') return '… ${translate('More')}';
    if (id == 'Win') return 'Win / Cmd';
    if (id.startsWith('Ctrl+')) return '$id / Cmd+${id.substring(5)}';
    return id;
  }

  final save = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(translate('Keyboard toolbar')),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(translate('Choose which buttons to show')),
            for (final group in groups) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                children: [
                  for (final id in group)
                    FilterChip(
                      label: Text(label(id)),
                      selected: !hidden.contains(id),
                      showCheckmark: true,
                      onSelected: (show) => update(() {
                        if (show) {
                          hidden.remove(id);
                        } else {
                          hidden.add(id);
                        }
                      }),
                    ),
                ],
              ),
            ],
            TextButton.icon(
              icon: const Icon(Icons.restore),
              label: Text(translate('Reset to defaults')),
              onPressed: () => update(hidden.clear),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(translate('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(translate('Save')),
          ),
        ],
      ),
    ),
  );
  if (save != true) return;
  try {
    await bind.mainSetLocalOption(key: _option, value: hidden.join(','));
    hiddenToolbarKeys.value = hidden;
  } catch (error) {
    showToast(error.toString());
  }
}

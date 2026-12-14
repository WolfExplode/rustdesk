import 'package:flutter_hbb/mobile/keyboard_toolbar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all function keys appear alongside navigation by default', () {
    final keys = toolbarRows({}).expand((row) => row);
    expect(keys, containsAll([for (var i = 1; i <= 12; i++) 'F$i', 'Esc']));
  });

  test('hidden controls leave selected keys accessible', () {
    final rows = toolbarRows({'Ctrl', 'Fn', 'More', 'F2', 'Tab'},
        functions: false, more: false);
    final keys = rows.expand((row) => row);
    expect(keys, containsAll(['Alt', 'F1', 'F12', 'Esc']));
    for (final hidden in ['Ctrl', 'Fn', 'More', 'F2', 'Tab']) {
      expect(keys, isNot(contains(hidden)));
    }
  });

  test('hiding every button removes the toolbar', () {
    final all = toolbarRows({}).expand((row) => row).toSet();
    expect(toolbarRows(all), isEmpty);
  });
}

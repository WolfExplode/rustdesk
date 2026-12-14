const toolbarControls = ['Ctrl', 'Alt', 'Shift', 'Win', 'Fn', 'Pin', 'More'];
final toolbarFunctions = [for (var i = 1; i <= 12; i++) 'F$i'];
const toolbarExtended = ['PrtScr', 'ScrollLock', 'Pause', 'Menu'];
const toolbarNavigation = [
  'Esc',
  'Tab',
  'Home',
  'End',
  'Ins',
  'Del',
  'PgUp',
  'PgDn',
  ...toolbarExtended,
  'Enter',
];
const toolbarShortcuts = ['←', '↑', '↓', '→', 'Ctrl+C', 'Ctrl+V', 'Ctrl+S'];

List<List<String>> toolbarRows(Set<String> hidden,
    {bool functions = true,
    bool more = true,
    bool extended = true,
    Set<String> active = const {}}) {
  final groups = [
    toolbarControls,
    if (functions || hidden.contains('Fn')) toolbarFunctions,
    if (more || hidden.contains('More')) ...[
      toolbarNavigation,
      toolbarShortcuts
    ],
  ];
  return groups
      .map((group) {
        return group.where((id) {
          if (!extended && toolbarExtended.contains(id)) return false;
          // Keep a selected modifier reachable until the user releases it.
          return !hidden.contains(id) || active.contains(id);
        }).toList();
      })
      .where((row) => row.isNotEmpty)
      .toList();
}

#!/bin/bash
# Base variant: put back master's two lines and drop the import, which leaves master's behavior.
set -euo pipefail
f=flutter/lib/models/input_model.dart
perl -0pi -e "s/\nimport 'wheel_page_scroll.dart';//; s/      final scrollDelta = windowsWheelDelta\(e\.scrollDelta\);\r?\n      final rawDx = scrollDelta\.dx;\r?\n      final rawDy = scrollDelta\.dy;/      final rawDx = e.scrollDelta.dx;\n      final rawDy = e.scrollDelta.dy;/" "$f"
test "$(git diff --numstat -- "$f")" = "$(printf '2\t4\t%s' "$f")"
git diff -- "$f"

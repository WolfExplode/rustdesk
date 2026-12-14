#!/bin/bash
# Base variant: put back master's two lines and drop the import, which leaves master's behavior.
# Keeps each line's own ending, since a Windows checkout has CRLF.
set -euo pipefail
f=flutter/lib/models/input_model.dart
perl -0pi -e "$(cat <<'PERL'
s/\r?\nimport 'wheel_page_scroll.dart';//;
s/(\r?\n)      final scrollDelta = windowsWheelDelta\(e\.scrollDelta\);\r?\n      final rawDx = scrollDelta\.dx;\r?\n      final rawDy = scrollDelta\.dy;/$1      final rawDx = e.scrollDelta.dx;$1      final rawDy = e.scrollDelta.dy;/;
PERL
)" "$f"
test "$(git diff --numstat -- "$f")" = "$(printf '2\t4\t%s' "$f")"
git diff -- "$f"

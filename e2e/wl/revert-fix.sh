#!/bin/bash
# Base variant: drop the five lines 8a4656d added, which leaves afe9bda's input_model.dart.
# Keeps each line's own ending, since a Windows checkout has CRLF.
set -euo pipefail
f=flutter/lib/models/input_model.dart
perl -0pi -e "$(cat <<'PERL'
s/\r?\n    \/\/ Flutter reads lines per notch when it makes the window: read them now too,\r?\n    \/\/ or a change before the first scroll leaves the two apart\.\r?\n    if \(isWindows && kWindowType == WindowType\.RemoteDesktop\) \{\r?\n      _windowsWheelScrollLines;\r?\n    \}//;
PERL
)" "$f"
test "$(git diff --numstat -- "$f")" = "$(printf '0\t5\t%s' "$f")"
git diff -- "$f"

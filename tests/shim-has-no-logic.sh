#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Fail when shim.c holds a decision. The shim only passes calls between GLib and COBOL, so a
# branch or a loop there is logic that belongs in COBOL. Usage: shim-has-no-logic.sh SHIM.C
set -euo pipefail

# Remove the comments, then look for the keywords and the ternary operator.
code=$(sed -e 's|/\*.*\*/||g' -e '/\/\*/,/\*\//d' "$1")
found=$(grep -nE '\b(if|else|for|while|do|switch|case|goto)\b|\?' <<<"$code" || true)
if [ -n "$found" ]; then
  echo "shim.c has logic, which belongs in COBOL:" >&2
  echo "$found" >&2
  exit 1
fi
echo "shim.c has no branch and no loop"

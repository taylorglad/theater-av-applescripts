#!/bin/bash
# Checks every .applescript in the repo (or just the files/folders you name):
#   1. it compiles
#   2. its code is plain ASCII, so it survives being copied and pasted into QLab.
#      Characters like ¬ ≤ → « » in code get garbled on the way in and cause
#      "Expected end of line but found unknown token". Comments are allowed to have them.
#   3. it has no loops that are known to fail or crawl inside QLab (slice markers, whose searches...)
#
# Usage:  tools/check-scripts.sh                 (check everything)
#         tools/check-scripts.sh QLab/Hotkeys    (check one folder or file)

cd "$(dirname "$0")/.." || exit 1
targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=(.)

problems=0
while IFS= read -r -d '' file; do
	# 1. does it compile?
	if ! errors=$(osacompile -o "${TMPDIR:-/tmp}/check-scripts.scpt" "$file" 2>&1); then
		echo "DOES NOT COMPILE: $file"
		echo "$errors" | sed 's/^/    /'
		problems=$((problems + 1))
	fi

	# 2. any non-ASCII characters in the code? (text after -- outside quotes is a comment and is skipped)
	badLines=$(perl -CSD -ne '
		my $code = ""; my $inQuote = 0;
		for my $i (0 .. length($_) - 1) {
			my $c = substr($_, $i, 1);
			if ($c eq "\\" && $inQuote) { $code .= substr($_, $i, 2); $i++; next; }
			if ($c eq "\"") { $inQuote = !$inQuote; }
			last if !$inQuote && substr($_, $i, 2) eq "--";
			$code .= $c;
		}
		print "    line $.: $_" if $code =~ /[^\x00-\x7F]/;
	' "$file")
	if [ -n "$badLines" ]; then
		echo "SPECIAL CHARACTERS IN CODE (may break when pasted into QLab): $file"
		echo "$badLines"
		problems=$((problems + 1))
	fi

	# 3. loops that compile but go wrong when QLab runs them (see reference/qlab-scripting-notes.md)
	#    - looping straight over a list property: QLab can't hand the items over one at a time
	#    - looping straight over a "whose" search: QLab redoes the search on every pass (very slow)
	loopLines=$(grep -n -E '^[[:space:]]*repeat with [A-Za-z0-9_]+ in ' "$file" | grep -v -E '\bas list\b' | grep -E '\b(slice markers|parameter values|active cues|selected|whose)\b')
	if [ -n "$loopLines" ]; then
		echo "RISKY LOOP (compiles, but fails or crawls in QLab: save the list in a variable first): $file"
		echo "$loopLines" | sed 's/^/    line /'
		problems=$((problems + 1))
	fi
done < <(find "${targets[@]}" -name '*.applescript' -not -path './.git/*' -print0)

if [ $problems -eq 0 ]; then
	echo "All scripts compile and are safe to paste."
else
	echo "$problems problem(s) found."
	exit 1
fi

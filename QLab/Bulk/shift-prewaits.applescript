-- Name:        Shift Pre-Waits
-- Description: Adds or takes away the same number of seconds from the pre-wait of every selected cue.
--              Handy after trimming the start of an audio/video file: paste in the start time with
--              a "-" in front, and cues timed to the untrimmed file line up again.
-- Works with:  QLab 5
-- How to use:  Select the cues to shift, run the script, and type or paste the number of seconds:
--                3.5      adds 3.5 seconds to each pre-wait (cues happen later)
--                -3.5     takes 3.5 seconds off each pre-wait (cues happen earlier)
--              Times copied from QLab like 1:05.25 (1 minute 5.25 seconds) work too.
-- Notes:       - Every selected cue changes, whatever type it is. The cues inside a selected
--                group don't (only the group's own pre-wait does).
--              - A pre-wait can't go below 0. Any that would are set to 0 and listed at the end.
-- Author:      Taylor Glad, 12/8/2026

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--true = show a short report at the end (how many changed, any set to 0)
--false = only show a message if some pre-waits had to be set to 0
set showReport to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Check the selection, and ask for the number of seconds
	-- ------------------------------------------------------------

	set selectedCues to (selected as list)
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Select the cues to shift and run the script again." with title "Shift Pre-Waits" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if nothing is selected

	set typedText to text returned of (display dialog "Seconds to add to the pre-wait of " & (count of selectedCues) & " cue(s)." & return & return & "Put a - in front to take time off (-3.5 makes the cues 3.5 seconds earlier)." with title "Shift Pre-Waits" default answer "" with icon 1)

	--turn what was typed into seconds, and stop if it isn't a time
	set shiftAmount to my textToSeconds(typedText)
	if shiftAmount is missing value then
		display dialog "\"" & typedText & "\" isn't a number of seconds, so nothing was changed." with title "Shift Pre-Waits" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if it isn't a time
	if shiftAmount is 0 then
		display dialog "The amount is 0, so nothing was changed." with title "Shift Pre-Waits" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the amount is 0

	-- ------------------------------------------------------------
	-- 2. Shift each cue's pre-wait (never below 0)
	-- ------------------------------------------------------------

	set changedCount to 0
	set clippedLabels to {}
	repeat with eachCue in selectedCues
		--(rounded to a thousandth of a second, to keep tiny decimal errors out of the pre-waits)
		set newPreWait to my roundTime((pre wait of eachCue) + shiftAmount)

		--a pre-wait can't be negative: set it to 0, and remember the cue for the report
		if newPreWait < 0 then
			set newPreWait to 0
			set cueLabel to q number of eachCue
			if cueLabel is "" then set cueLabel to q display name of eachCue
			set end of clippedLabels to cueLabel
		end if --if it would go below 0

		set pre wait of eachCue to newPreWait
		set changedCount to changedCount + 1
	end repeat --each selected cue

	-- ------------------------------------------------------------
	-- 3. Report what happened
	-- ------------------------------------------------------------

	if shiftAmount > 0 then
		set reportText to "Added " & shiftAmount & " seconds to the pre-waits of " & changedCount & " cue(s)."
	else
		set reportText to "Took " & (-shiftAmount) & " seconds off the pre-waits of " & changedCount & " cue(s)."
	end if --whether time was added or taken off
	if clippedLabels is not {} then
		set oldDelimiters to AppleScript's text item delimiters
		set AppleScript's text item delimiters to ", "
		set reportText to reportText & return & return & (count of clippedLabels) & " cue(s) would have gone below 0, so they were set to 0:" & return & (clippedLabels as text)
		set AppleScript's text item delimiters to oldDelimiters
	end if --if any were set to 0

	if showReport or clippedLabels is not {} then
		display dialog reportText with title "Shift Pre-Waits" with icon 1 buttons {"OK"} default button "OK"
	end if --if there's something to report

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--turns typed text into seconds: "3.5", "-3.5", "1:05.25" (minutes:seconds) or "1:02:05" (hours too)
--gives back missing value if the text isn't a time
on textToSeconds(theText)
	--take off spaces and line breaks around what was pasted
	set cleanText to theText
	repeat while cleanText is not "" and (character 1 of cleanText) is in {" ", tab, return, linefeed}
		if (count of cleanText) is 1 then
			set cleanText to ""
		else
			set cleanText to text 2 thru -1 of cleanText
		end if --if it's the last character
	end repeat --each space at the start
	repeat while cleanText is not "" and (character -1 of cleanText) is in {" ", tab, return, linefeed}
		if (count of cleanText) is 1 then
			set cleanText to ""
		else
			set cleanText to text 1 thru -2 of cleanText
		end if --if it's the last character
	end repeat --each space at the end
	if cleanText is "" then return missing value

	--a "-" in front means take time off
	set isNegative to false
	if character 1 of cleanText is "-" then
		set isNegative to true
		if (count of cleanText) is 1 then return missing value
		set cleanText to text 2 thru -1 of cleanText
	end if --if it starts with a minus

	--split at the colons: the last piece is seconds, then minutes, then hours
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to ":"
	set timePieces to text items of cleanText
	set AppleScript's text item delimiters to oldDelimiters
	if (count of timePieces) > 3 then return missing value

	set totalSeconds to 0
	repeat with eachPiece in timePieces
		--every piece must be a plain number ("abc" or "" isn't)
		if (contents of eachPiece) is "" then return missing value
		try
			set pieceValue to (contents of eachPiece) as number
		on error
			return missing value
		end try --reading the piece as a number
		set totalSeconds to totalSeconds * 60 + pieceValue
	end repeat --each piece of the time

	if isNegative then set totalSeconds to -totalSeconds
	return my roundTime(totalSeconds)
end textToSeconds

--rounds a time to the nearest thousandth of a second (12.3456 becomes 12.346)
on roundTime(theTime)
	return (round (theTime * 1000) rounding as taught in school) / 1000
end roundTime

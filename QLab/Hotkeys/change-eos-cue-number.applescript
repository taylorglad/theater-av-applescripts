-- Name:        Change Eos Cue Number
-- Description: Changes which Eos cue a Network cue fires, using the number in the cue's name.
--              Select "LQ1700 - Lyrics start", type 250, and it becomes "LQ250 - Lyrics start",
--              firing Eos cue 250. Also repairs cues whose Eos cue number has gone missing.
-- Works with:  QLab 5, Network cues that fire an Eos cue, named like "LQ1700 - Lyrics start"
-- How to use:  Select one Network cue, run the script, and type the new Eos cue number.
--              (A Script cue with a hotkey works well.)
--              To repair a cue without changing its number, just click OK: the number from the
--              name gets written back into the message.
-- Notes:       - The old number comes from the NAME (the number right after namePrefix), not from
--                the message. Switching a patch between "Eos family" and "Eos family legacy" can
--                leave the message with no cue number in it, so the name is the reliable place.
--              - The new number goes in the last part of the message, which is where the Eos cue
--                number is in both "fire cue" and "fire cue in a cue list" messages.
--              - If the name has no namePrefix number, only the message changes (the prompt says so).
--              - Typing the prefix too ("LQ250") is fine. Anything that isn't a number is refused.
--              - The new number is read back; if QLab didn't take it, the name isn't changed.
--              - The cue's QLab number (like 450) and its patch aren't changed.
-- Author:      Taylor Glad, 12/6/2026 (fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the text in the cue name just before the Eos cue number: "LQ" for names like "LQ1700 - Lyrics start"
set namePrefix to "LQ"

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Check that one Network cue is selected
	-- ------------------------------------------------------------

	set selectedCues to (selected as list)
	if (count of selectedCues) is not 1 then
		display dialog "Please select one Network cue that fires an Eos cue." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if there isn't exactly one cue selected

	set theCue to item 1 of selectedCues
	if q type of theCue is not "Network" then
		display dialog "The selected cue isn't a Network cue. Please select a Network cue that fires an Eos cue." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if it isn't a Network cue

	--an Eos message is stored like {"cue", "no", "fire", "1700"} or {"cue", "no", "fireInList", "1", "1700"}:
	--the cue number is always the last part (and may be missing, after a patch type change)
	--(copied into a variable first: QLab can't hand the items over one at a time)
	set messageParts to parameter values of theCue
	set looksLikeEos to false
	if (count of messageParts) >= 4 then
		if (item 1 of messageParts) is "cue" then set looksLikeEos to true
	end if --if the message is long enough
	if not looksLikeEos then
		display dialog "This Network cue's message doesn't look like an Eos cue message, so there's nowhere to put a cue number." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if it isn't an Eos cue message

	-- ------------------------------------------------------------
	-- 2. Read the old number from the name, and ask for the new one
	-- ------------------------------------------------------------

	set oldName to q name of theCue
	set {oldNumber, numberStart} to my numberAfterPrefix(oldName, namePrefix)

	if oldNumber is "" then
		set promptText to "This cue's name has no " & namePrefix & " number, so only its message will change. Eos cue number to fire:"
	else
		set promptText to "Change " & namePrefix & oldNumber & " to:" & return & "(click OK without changing it to repair the message)"
	end if --if the name has a number
	set newNumber to text returned of (display dialog promptText default answer oldNumber with title "Change Eos Cue Number" with icon 1)

	--if the prefix was typed too ("LQ250"), take it off
	if newNumber starts with namePrefix then
		if (length of newNumber) > (length of namePrefix) then
			set newNumber to text ((length of namePrefix) + 1) thru -1 of newNumber
		else
			set newNumber to ""
		end if --if there's anything after the prefix
	end if --if the prefix was typed

	--take off spaces before and after
	--(a single space can't be shortened with "text 2 thru -1", so it just becomes "")
	repeat while newNumber starts with " "
		if (length of newNumber) is 1 then
			set newNumber to ""
		else
			set newNumber to text 2 thru -1 of newNumber
		end if --if it's just one space
	end repeat --while it starts with a space
	repeat while newNumber ends with " "
		set newNumber to text 1 thru -2 of newNumber
	end repeat --while it ends with a space

	--stop if nothing was typed
	if newNumber is "" then return

	--stop if it isn't a cue number: only digits, "." and "/" ("250", "250.5", "2/250")
	set hasDigit to false
	repeat with eachCharacter in (characters of newNumber)
		if (contents of eachCharacter) is in "0123456789" then
			set hasDigit to true
		else if (contents of eachCharacter) is not in "./" then
			set hasDigit to false
			exit repeat
		end if --what kind of character
	end repeat --each character typed
	if not hasDigit then
		display dialog ("\"" & newNumber & "\" isn't an Eos cue number. Type just the number, like 250 or 250.5.") with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if it isn't a number

	-- ------------------------------------------------------------
	-- 3. Put the new number in the message (always), and in the name (if it had a number)
	-- ------------------------------------------------------------

	set item -1 of messageParts to newNumber
	set parameter values of theCue to messageParts

	--read it back: if QLab didn't take it, stop before renaming, so name and message still match
	set checkParts to parameter values of theCue
	set numberStuck to false
	try
		if ((item -1 of checkParts) as text) is newNumber then set numberStuck to true
	end try --reading the message back
	if not numberStuck then
		display dialog ("QLab didn't take Eos cue " & newNumber & " into this cue's message, so nothing was renamed. Check that the cue is patched to an Eos patch.") with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the new number didn't stick

	--rename (if the name has no number, only the message changes: the prompt said so)
	if oldNumber is not "" and newNumber is not oldNumber then
		--rebuild the name: the part before the number, the new number, the part after
		set numberEnd to numberStart + (length of oldNumber) - 1
		set textBefore to ""
		if numberStart > 1 then set textBefore to text 1 thru (numberStart - 1) of oldName
		set textAfter to ""
		if numberEnd < (length of oldName) then set textAfter to text (numberEnd + 1) thru -1 of oldName
		set q name of theCue to (textBefore & newNumber & textAfter)
	end if --if the name has a number to change

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--finds the number right after the prefix in a cue name, up to the first character that isn't
--part of a number (a space, a dash...)
--  numberAfterPrefix("LQ1700 - Lyrics start", "LQ") -> {"1700", 3}   (3 = where "1700" starts)
--  numberAfterPrefix("LQ20.5 Fade", "LQ")           -> {"20.5", 3}
--returns {"", 0} if the prefix isn't in the name, or isn't followed by a number
on numberAfterPrefix(theName, thePrefix)
	set prefixAt to offset of thePrefix in theName
	if prefixAt is 0 then return {"", 0}

	--skip spaces between the prefix and the number ("LQ 250")
	set numberStart to prefixAt + (length of thePrefix)
	repeat while numberStart <= (length of theName)
		if character numberStart of theName is not " " then exit repeat
		set numberStart to numberStart + 1
	end repeat --each space after the prefix
	set theNumber to ""
	repeat with i from numberStart to (length of theName)
		set thisCharacter to character i of theName
		if thisCharacter is in "0123456789./" then
			set theNumber to theNumber & thisCharacter
		else
			exit repeat
		end if --if it's part of the number
	end repeat --each character after the prefix

	--a number has to have at least one digit in it
	set hasDigit to false
	repeat with eachCharacter in (characters of theNumber)
		if (contents of eachCharacter) is in "0123456789" then set hasDigit to true
	end repeat --each character of the number
	if not hasDigit then return {"", 0}

	return {theNumber, numberStart}
end numberAfterPrefix

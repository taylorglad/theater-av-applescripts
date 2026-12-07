-- Name:        Repair Eos Cues from Names
-- Description: Goes through the LQ cues ("LQ425 - Top of angels") and makes each one fire the Eos
--              cue in its name: patches it to the Eos patch if it isn't already, and writes the
--              number from the name into its message. For cues whose Eos cue number went missing
--              (for example after switching between "Eos family" and "Eos family legacy").
--              Can also shift every cue number by an offset (like 300 or -200), in both the name
--              and the message.
-- Works with:  QLab 5, with a Network patch for your Eos
-- How to use:  Select the cues or groups to repair (groups are searched all the way down), or
--              select nothing to repair the whole current cue list. Run the script. It says how many
--              cues need fixing and asks before changing anything. In the same box, type an offset
--              to shift every cue number (300 turns LQ425 into LQ725), or leave it at 0 to only repair.
-- Notes:       - Only Network cues whose name has namePrefix followed by a number are touched.
--                Cues that are already patched and already fire the right number are left alone.
--              - A "fire cue in cue list" message keeps its cue list; only the cue number changes.
--                Any other message is replaced with "fire cue <number> in cue list eosCueList".
--              - Only cues that are unpatched or already on the Eos patch are touched. LQ cues on
--                another patch (a custom OSC backup, say) are left alone and listed.
--              - "LQ 425" and "LQ-425" are read too.
--              - Selecting a group and cues inside it is fine: each cue is only done once.
--              - Every repaired cue is read back. Any that didn't take are flagged, so you can find
--                them, and listed at the end.
--              - With an offset, EVERY LQ cue in the selection is renumbered, not just broken ones.
--                Cues that would end up at 0 or below, or whose number has a "/" in it, are skipped
--                and listed at the end.
--              - Without an offset, names aren't changed. QLab numbers are never changed.
-- Author:      Taylor Glad, 12/6/2026 (fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the name of your Eos Network patch, spelled as it is in Workspace Settings > Network
--if more than one patch has this name, the first one (highest on the list) is used
set eosPatchName to "Eos"

--the Eos cue list that repaired cues fire in ("run cue in specific list"): usually "1"
--(cues that already fire in a cue list keep theirs)
set eosCueList to "1"

--the text in the cue name just before the Eos cue number: "LQ" for names like "LQ425 - Top of angels"
set namePrefix to "LQ"

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Make a list of the cues to look at
	--    (the selected cues and everything inside selected groups,
	--    or the whole current cue list if nothing is selected)
	-- ------------------------------------------------------------

	set selectedCues to (selected as list)
	set cuesToCheck to {}
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Repair the LQ cues in the whole current cue list?" with title "Repair Eos Cues from Names" buttons {"Cancel", "Whole Cue List"} default button "Whole Cue List" cancel button "Cancel"
		set cuesToCheck to my allCuesIn(current cue list)
	else
		repeat with eachCue in selectedCues
			set end of cuesToCheck to contents of eachCue
			if q type of eachCue is "Group" then set cuesToCheck to cuesToCheck & my allCuesIn(contents of eachCue)
		end repeat --each selected cue
	end if --if anything is selected

	--take out cues that are in the list twice (a group and cues inside it can both be selected),
	--so no cue is renumbered twice
	set seenIDs to {}
	set uniqueCues to {}
	repeat with eachCue in cuesToCheck
		set thisID to uniqueID of eachCue
		if thisID is not in seenIDs then
			set end of seenIDs to thisID
			set end of uniqueCues to contents of eachCue
		end if --if this cue hasn't been seen yet
	end repeat --each cue to check
	set cuesToCheck to uniqueCues

	-- ------------------------------------------------------------
	-- 2. Find the LQ cues, and which ones need fixing (nothing is changed yet)
	--    These lists line up: row 1 of each is about the same cue.
	--      lqCues     = the LQ cue
	--      lqNumbers  = the Eos cue number in its name
	--      lqStarts   = where that number starts in the name (for renaming)
	--      lqNeedsFix = true if it's unpatched or its message doesn't fire that number
	-- ------------------------------------------------------------
	
	set lqCues to {}
	set lqNumbers to {}
	set lqStarts to {}
	set lqNeedsFix to {}
	set fixCount to 0
	set needsPatchCount to 0
	set otherPatchLabels to {}
	
	repeat with thisCue in cuesToCheck
		if q type of thisCue is "Network" then
			set {nameNumber, numberStart} to my numberAfterPrefix(q name of thisCue, namePrefix)
			
			--LQ cues on some other patch are left alone (only unpatched cues get patched to Eos)
			set thisPatch to network patch name of thisCue
			if nameNumber is not "" and thisPatch is not eosPatchName and thisPatch is not "none" then
				set end of otherPatchLabels to (q name of thisCue) & " (on " & thisPatch & ")"
				set nameNumber to ""
			end if --if it's on another patch

			if nameNumber is not "" then
				--does it need patching? (only unpatched cues get here without the Eos patch)
				set needsPatch to (thisPatch is not eosPatchName)
				
				--does its message already end with the right number? (the number may be missing)
				set messageParts to parameter values of thisCue
				set messageNumber to ""
				try
					set messageNumber to (item -1 of messageParts) as text
				end try --reading the last part of the message
				
				set needsFix to (needsPatch or messageNumber is not nameNumber)
				if needsFix then set fixCount to fixCount + 1
				if needsPatch then set needsPatchCount to needsPatchCount + 1
				
				set end of lqCues to contents of thisCue
				set end of lqNumbers to nameNumber
				set end of lqStarts to numberStart
				set end of lqNeedsFix to needsFix
			end if --if the name has an LQ number
		end if --if it's a Network cue
	end repeat --each cue to check
	
	--stop if there are no LQ cues at all
	if (count of lqCues) is 0 then
		display dialog ("No " & namePrefix & " cues found. This script works on Network cues named like " & namePrefix & "425 - Top of angels.") with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if there are no LQ cues
	
	-- ------------------------------------------------------------
	-- 3. Say what was found, and ask for an offset (0 = just repair)
	-- ------------------------------------------------------------
	
	set promptText to "Found " & (count of lqCues) & " " & namePrefix & " cue(s). " & fixCount & " need repairing"
	if needsPatchCount > 0 then set promptText to promptText & " (" & needsPatchCount & " will be patched to " & eosPatchName & ")"
	if otherPatchLabels is not {} then set promptText to promptText & ". " & (count of otherPatchLabels) & " on other patches will be left alone"
	set promptText to promptText & "." & return & return & "To also shift EVERY cue number, type an offset (like 300 or -200)." & return & "Leave it at 0 to only repair."
	
	set offsetText to text returned of (display dialog promptText default answer "0" with title "Repair Eos Cues from Names" buttons {"Cancel", "Go"} default button "Go" cancel button "Cancel")
	
	--turn the offset into a number ("+300" works too)
	if offsetText starts with "+" then set offsetText to text 2 thru -1 of offsetText
	try
		set cueOffset to offsetText as real
	on error
		display dialog ("The offset has to be a number, like 300 or -200. Nothing was changed.") with icon 2 buttons {"OK"} default button "OK"
		return
	end try --reading the offset
	
	--stop if there's nothing to do
	if cueOffset is 0 and fixCount is 0 then
		display dialog ("All " & (count of lqCues) & " " & namePrefix & " cue(s) are patched to " & eosPatchName & " and fire the number in their name, so there's nothing to repair.") with title "Repair Eos Cues from Names" buttons {"OK"} default button "OK"
		return
	end if --if nothing needs doing
	
	-- ------------------------------------------------------------
	-- 4. Fix each cue (with an offset: renumber every cue), then read it back to check it took
	-- ------------------------------------------------------------
	
	set repairedCount to 0
	set failedLabels to {}
	set skippedLabels to {}
	
	repeat with i from 1 to (count of lqCues)
		set thisCue to item i of lqCues
		set oldNumber to item i of lqNumbers
		
		--work out the cue's new number, or skip it
		set skipReason to ""
		if cueOffset is 0 then
			--just repairing: only the broken cues, with the number they already have
			if not (item i of lqNeedsFix) then set skipReason to "fine already"
			set eosNumber to oldNumber
		else if oldNumber contains "/" then
			set skipReason to "has a / in its number"
		else
			set newValue to (oldNumber as real) + cueOffset
			if newValue <= 0 then
				set skipReason to "would be " & my numberAsText(newValue)
			else
				set eosNumber to my numberAsText(newValue)
			end if --if the new number is above 0
		end if --how this cue gets its number
		
		if skipReason is "fine already" then
			--nothing to do, and nothing to report
		else if skipReason is not "" then
			set end of skippedLabels to (q name of thisCue) & " (" & skipReason & ")"
		else
			
			--patch it, then read it back: if the patch doesn't exist, stop, since every cue would fail
			if (network patch name of thisCue) is not eosPatchName then
				set network patch name of thisCue to eosPatchName
				if (network patch name of thisCue) is not eosPatchName then
					display dialog ("There's no Network patch named " & eosPatchName & ". Check the patch name in the Settings at the top of the script." & return & return & repairedCount & " cue(s) were done before this.") with icon 2 buttons {"OK"} default button "OK"
					return
				end if --if the patch wasn't found
			end if --if it needs patching
			
			--write the number into the message
			--(read the message after patching, since patching can reset it)
			set messageParts to parameter values of thisCue
			set keepsCueList to false
			if (count of messageParts) >= 5 then
				if (item 3 of messageParts) is "fireInList" then set keepsCueList to true
			end if --if it fires a cue in a cue list
			
			if keepsCueList then
				--"fire cue in cue list": keep the cue list, change only the cue number (the last part)
				set item -1 of messageParts to eosNumber
				set parameter values of thisCue to messageParts
			else
				--anything else: make it "fire cue <number> in cue list eosCueList"
				--(the same form QLab reads back, and the Eos cue maker writes)
				set parameter values of thisCue to {"cue", "no", "fireInList", eosCueList, eosNumber}
			end if --what kind of message it has
			
			--read it back to check it took
			set checkNumber to ""
			try
				set checkParts to parameter values of thisCue
				set checkNumber to (item -1 of checkParts) as text
			end try --reading the message back

			--also check the address QLab will really send: "{cueNumber}" in it means the number is missing
			if checkNumber is eosNumber and (q default name of thisCue) does not contain "{" then
				set repairedCount to repairedCount + 1

				--with an offset, put the new number in the name too
				--(only once the message has taken, so the name and the message never disagree)
				if eosNumber is not oldNumber then
					set oldName to q name of thisCue
					set numberStart to item i of lqStarts
					set numberEnd to numberStart + (length of oldNumber) - 1
					set textBefore to ""
					if numberStart > 1 then set textBefore to text 1 thru (numberStart - 1) of oldName
					set textAfter to ""
					if numberEnd < (length of oldName) then set textAfter to text (numberEnd + 1) thru -1 of oldName
					set q name of thisCue to (textBefore & eosNumber & textAfter)
				end if --if the number changed
			else
				--flag it so it's easy to find, and remember it for the report (the name isn't changed)
				set flagged of thisCue to true
				set end of failedLabels to (q name of thisCue)
			end if --if it took
			
		end if --if this cue is skipped or fixed
	end repeat --each LQ cue
	
	-- ------------------------------------------------------------
	-- 5. Report what happened
	-- ------------------------------------------------------------

	if cueOffset is 0 then
		set reportText to "Repaired " & repairedCount & " cue(s)."
	else
		set reportText to "Renumbered " & repairedCount & " cue(s) by " & my numberAsText(cueOffset) & "."
	end if --repair or offset
	if failedLabels is not {} then
		set reportText to reportText & return & return & (count of failedLabels) & " didn't take, and have been flagged:" & return & my joinLabels(failedLabels, return)
	end if --if any failed
	if skippedLabels is not {} then
		set reportText to reportText & return & return & (count of skippedLabels) & " were skipped:" & return & my joinLabels(skippedLabels, return)
	end if --if any were skipped
	if otherPatchLabels is not {} then
		set reportText to reportText & return & return & (count of otherPatchLabels) & " are on another patch and were left alone:" & return & my joinLabels(otherPatchLabels, return)
	end if --if any are on another patch
	display dialog reportText with title "Repair Eos Cues from Names" buttons {"OK"} default button "OK"

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--returns every cue in a cue list or group, including cues inside groups inside groups
on allCuesIn(parentCue)
	set foundCues to {}
	tell application id "com.figure53.QLab.5" to tell front workspace
		set childCues to cues of parentCue
		repeat with eachCue in childCues
			set end of foundCues to contents of eachCue
			if q type of eachCue is "Group" then
				set foundCues to foundCues & my allCuesIn(contents of eachCue)
			end if --if it's a group
		end repeat --each cue in the list or group
	end tell --QLab
	return foundCues
end allCuesIn


--finds the number right after the prefix in a cue name, up to the first character that isn't
--part of a number (a space, a dash...)
--  numberAfterPrefix("LQ1700 - Lyrics start", "LQ") -> {"1700", 3}   (3 = where "1700" starts)
--  numberAfterPrefix("LQ 425 - Gloria", "LQ")        -> {"425", 4}
--returns {"", 0} if the prefix isn't in the name, or isn't followed by a number
on numberAfterPrefix(theName, thePrefix)
	set prefixAt to offset of thePrefix in theName
	if prefixAt is 0 then return {"", 0}

	--skip spaces and dashes between the prefix and the number ("LQ 425", "LQ-425")
	set numberStart to prefixAt + (length of thePrefix)
	repeat while numberStart <= (length of theName)
		if character numberStart of theName is not in {" ", "-"} then exit repeat
		set numberStart to numberStart + 1
	end repeat --each space or dash after the prefix

	set theNumber to ""
	repeat with i from numberStart to (length of theName)
		set thisCharacter to character i of theName
		if thisCharacter is in "0123456789./" then
			set theNumber to theNumber & thisCharacter
		else
			exit repeat
		end if --if it's part of the number
	end repeat --each character after the prefix

	--a "." or "/" at the end isn't part of the number ("LQ12. Top")
	repeat while (theNumber ends with "." or theNumber ends with "/") and (length of theNumber) > 1
		set theNumber to text 1 thru -2 of theNumber
	end repeat --while it ends with . or /

	--a number has to have at least one digit in it
	set hasDigit to false
	repeat with eachCharacter in (characters of theNumber)
		if (contents of eachCharacter) is in "0123456789" then set hasDigit to true
	end repeat --each character of the number
	if not hasDigit then return {"", 0}

	return {theNumber, numberStart}
end numberAfterPrefix


--joins a list of cue names into one piece of text for a dialog
--only shows the first 25, so a long list doesn't make the dialog taller than the screen
on joinLabels(labelList, joinWith)
	set extraText to ""
	if (count of labelList) > 25 then
		set extraText to joinWith & "...and " & ((count of labelList) - 25) & " more"
		set labelList to items 1 thru 25 of labelList
	end if --if the list is too long to show

	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to joinWith
	set joinedText to labelList as text
	set AppleScript's text item delimiters to oldDelimiters
	return joinedText & extraText
end joinLabels


--turns a number into text for a cue number: 725.0 -> "725", 20.5 -> "20.5", 10100.5 -> "10100.5"
--(built from the whole part and up to 3 decimal places: plain "as text" turns big decimals
--into scientific notation, like "1.01005E+4", which Eos can't use)
on numberAsText(theNumber)
	set signText to ""
	if theNumber < 0 then
		set signText to "-"
		set theNumber to -theNumber
	end if --if it's negative
	set thousandths to round (theNumber * 1000) rounding as taught in school
	set wholePart to thousandths div 1000
	set decimalPart to thousandths mod 1000
	if decimalPart is 0 then return signText & (wholePart as text)

	--3 digits with leading zeros (5 -> "005"), then drop zeros at the end ("500" -> "5")
	set decimalText to text -3 thru -1 of ("00" & (decimalPart as text))
	repeat while decimalText ends with "0"
		set decimalText to text 1 thru -2 of decimalText
	end repeat --while it ends with a zero
	return signText & (wholePart as text) & "." & decimalText
end numberAsText

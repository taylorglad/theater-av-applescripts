-- Name:        Make Eos Cues with Notes
-- Description: Makes Network cues that fire Eos lighting cues in a specific Eos cue list (list 1 by
--              default), named with a note so the cue list
--              says what each one does: "Lights 20 - Specials on". Keeps asking for the next cue
--              until you click End, so you can build a run of cues quickly.
-- Works with:  QLab 5, with a Network patch of type "ETC Eos family"
-- How to use:  Put this in a Script cue with a hotkey. Select where the new cues should go and run it.
--              Type the Eos cue number and a note, like:  20 Specials on
--              (the note is optional, and "Specials on 20" works too). Click Make.
--              Create Range makes a run of cues (for example 1 to 10 by 1), named without notes.
-- Notes:       - Each cue is numbered with numberPrefix + the Eos cue (L20). If that number is
--                already taken in QLab, the cue is made without a number and the next dialog says so.
--              - Every cue fires "run cue in specific list": cue 40 in eosCueList (see Settings).
--                Typing 2/40 fires cue 40 in Eos cue list 2 instead, just for that cue.
--              - Eos cue numbers can have decimals (20.5).
--              - Shows dialogs on purpose, so it's for programming, not for running the show.
-- Author:      Taylor Glad, 12/6/2026 (fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the name of your Network patch with type "ETC Eos family" (capital letters matter)
--if more than one patch has this name, the first one (highest on the list) is used
set networkPatchName to "Eos"

--the Eos cue list the cues fire in ("run cue in specific list"): usually "1"
set eosCueList to "1"

--the start of each cue's name: "Lights" makes "Lights 20 - Specials on"
set namePrefix to "Lights"

--the start of each cue's QLab number: "L" makes L20. Use "" to leave cues unnumbered.
set numberPrefix to "L"

-- ============================================================
-- SCRIPT
-- ============================================================

--a message to show at the top of the next dialog (for example, a number that was already taken)
set lastMessage to ""

tell application id "com.figure53.QLab.5" to tell front workspace
	repeat --keep asking until End is clicked

		-- ------------------------------------------------------------
		-- 1. Ask for the next cue
		-- ------------------------------------------------------------

		set promptText to lastMessage & "Eos cue number and a note, like:  20 Specials on"
		set lastMessage to ""
		set theResult to display dialog promptText default answer "" with title "Eos OSC Cue" with icon 1 buttons {"End", "Create Range", "Make"} default button "Make"
		set buttonReturned to button returned of theResult

		if buttonReturned is "Make" then

			-- ------------------------------------------------------------
			-- 2a. Make one cue, named with its note
			-- ------------------------------------------------------------

			set {eosCue, cueNote} to my splitNumberAndNote(text returned of theResult)

			if eosCue is "" then
				set lastMessage to "Couldn't find a cue number in that. Try again." & return & return
			else
				--the name: "Lights 20 - Specials on", or just "Lights 20" if there's no note
				set cueName to namePrefix & " " & eosCue
				if cueNote is not "" then set cueName to cueName & " - " & cueNote

				set lastMessage to my makeEosCue(eosCue, cueName, networkPatchName, numberPrefix, eosCueList)
				if lastMessage is "no patch" then return
			end if --if a cue number was found

		else if buttonReturned is "Create Range" then

			-- ------------------------------------------------------------
			-- 2b. Make a range of cues (no notes)
			--     The numbers are turned into real numbers before comparing. As text, "5" comes
			--     after "10", so a range like 5 to 10 would make nothing.
			-- ------------------------------------------------------------

			set rangeFrom to text returned of (display dialog "From:" default answer "" with title "Eos OSC Cue Create Range" with icon 1)
			set rangeTo to text returned of (display dialog "From " & rangeFrom & " to:" default answer "" with title "Eos OSC Cue Create Range" with icon 1)
			set rangeIncrement to text returned of (display dialog "From " & rangeFrom & " to " & rangeTo & " counting up by:" default answer "1" with title "Eos OSC Cue Create Range" with icon 1)

			try
				set rangeFrom to rangeFrom as real
				set rangeTo to rangeTo as real
				set rangeIncrement to rangeIncrement as real
			on error
				set rangeIncrement to 0
			end try --turning the range into numbers

			if rangeIncrement <= 0 then
				set lastMessage to "The range needs plain numbers, counting up by more than 0. Try again." & return & return
			else
				--count steps instead of adding the increment over and over: adding 0.1 ten times
				--gives 2.0000000000000004, not 2, so the last cue of a decimal range would be skipped
				--(the tiny 0.0001 allows for the same rounding)
				set stepNumber to 0
				set takenCount to 0
				repeat
					set eosNumber to rangeFrom + (stepNumber * rangeIncrement)
					if eosNumber > (rangeTo + 1.0E-4) then exit repeat
					set eosCue to my numberAsText(eosNumber)
					set cueMessage to my makeEosCue(eosCue, namePrefix & " " & eosCue, networkPatchName, numberPrefix, eosCueList)
					if cueMessage is "no patch" then return
					if cueMessage is not "" then set takenCount to takenCount + 1
					set stepNumber to stepNumber + 1
				end repeat --each cue in the range

				if takenCount > 0 then set lastMessage to (takenCount as text) & " of those numbers were already taken in QLab, so those cues have no number." & return & return
			end if --if the range makes sense

		else
			--End was clicked
			return
		end if --which button was clicked

	end repeat --keep asking until End is clicked
end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--makes one Network cue that runs an Eos cue in a specific Eos cue list, below the selected cue,
--and names and numbers it
--(eosCue can be "40", or "2/40" to fire cue 40 in list 2 instead of eosCueList)
--returns "" if all went well, a message for the next dialog if the number was taken,
--or "no patch" if the Eos patch doesn't exist (after telling the user)
on makeEosCue(eosCue, cueName, networkPatchName, numberPrefix, eosCueList)
	tell application id "com.figure53.QLab.5" to tell front workspace
		--QLab makes the new cue below the selected cue and selects it, so grab it from the selection
		make type "Network"
		set newCue to last item of (selected as list)

		--patch it, then read it back to check the patch exists
		--(if it doesn't, delete the new cue, so no stray unpatched cue is left in the show)
		set network patch name of newCue to networkPatchName
		set patchFound to true
		considering case
			if network patch name of newCue is not networkPatchName then set patchFound to false
		end considering --capital letters matter in the patch name
		if not patchFound then
			delete cue id (uniqueID of newCue) of parent of newCue
			display dialog ("Please create a Network patch of type ETC Eos family and name it: " & networkPatchName) with title "Eos OSC Cue" with icon 2 buttons {"OK"} default button "OK"
			return "no patch"
		end if --if the patch wasn't found

		--"run cue in specific list": {"cue", "no", "fireInList", <cue list>, <cue number>}
		--(the same form QLab reads back, and the repair script writes, so it's known to work)
		set cueListNumber to eosCueList
		set cueNumberOnly to eosCue
		if eosCue contains "/" then
			--"2/40" = cue 40 in list 2
			set slashAt to offset of "/" in eosCue
			if slashAt > 1 then set cueListNumber to text 1 thru (slashAt - 1) of eosCue
			if slashAt < (length of eosCue) then set cueNumberOnly to text (slashAt + 1) thru -1 of eosCue
		end if --if a cue list was typed with the number
		set parameter values of newCue to {"cue", "no", "fireInList", cueListNumber, cueNumberOnly}
		set q name of newCue to cueName

		--number it, then read it back: QLab won't give two cues the same number
		--(clear the number QLab gave it automatically, so "no number" really means no number)
		if numberPrefix is "" then
			set q number of newCue to ""
		else
			set q number of newCue to (numberPrefix & eosCue)
			if q number of newCue is not (numberPrefix & eosCue) then
				set q number of newCue to ""
				return numberPrefix & eosCue & " was already taken in QLab, so that cue has no number." & return & return
			end if --if the number was taken
		end if --if cues get numbers
	end tell --QLab
	return ""
end makeEosCue


--splits what was typed into the Eos cue number and the note
--  "20 Specials on" -> {"20", "Specials on"}
--  "Specials on 20" -> {"20", "Specials on"}
--  "20"             -> {"20", ""}
--returns {"", ""} if neither the first nor the last word is a cue number
on splitNumberAndNote(typedText)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to " "
	set typedWords to text items of typedText

	--take out empty words (from double spaces, or spaces at the start or end)
	set cleanWords to {}
	repeat with eachWord in typedWords
		if contents of eachWord is not "" then set end of cleanWords to contents of eachWord
	end repeat --each word

	set eosCue to ""
	set cueNote to ""
	if (count of cleanWords) > 0 then
		if my isCueNumber(item 1 of cleanWords) then
			--number first: "20 Specials on"
			set eosCue to item 1 of cleanWords
			if (count of cleanWords) > 1 then set cueNote to (items 2 thru -1 of cleanWords) as text
		else if my isCueNumber(item -1 of cleanWords) then
			--number last: "Specials on 20"
			set eosCue to item -1 of cleanWords
			if (count of cleanWords) > 1 then set cueNote to (items 1 thru -2 of cleanWords) as text
		end if --where the number is
	end if --if anything was typed

	set AppleScript's text item delimiters to oldDelimiters
	return {eosCue, cueNote}
end splitNumberAndNote


--true if a word looks like an Eos cue number: digits, with an optional decimal point
--and an optional cue list in front ("20", "20.5", "2/20")
on isCueNumber(theWord)
	if theWord is "" then return false
	--a "/" only counts between a cue list and a number: not first, not last, only one
	if theWord starts with "/" or theWord ends with "/" then return false
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to "/"
	set slashCount to (count of text items of theWord) - 1
	set AppleScript's text item delimiters to oldDelimiters
	if slashCount > 1 then return false
	set hasDigit to false
	repeat with eachCharacter in (characters of theWord)
		set thisCharacter to contents of eachCharacter
		if thisCharacter is in "0123456789" then
			set hasDigit to true
		else if thisCharacter is not in "./" then
			return false
		end if --what kind of character
	end repeat --each character
	return hasDigit
end isCueNumber


--turns a number into text for the cue name: 725.0 -> "725", 20.5 -> "20.5", 10100.5 -> "10100.5"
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

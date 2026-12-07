-- Name:        Find and Replace in OSC Messages
-- Description: Replaces text in the custom OSC message of the selected Network cues:
--              "/cue/12/start" becomes "/cue/14/start" when you replace "/12/" with "/14/".
-- Works with:  QLab 5
-- How to use:  Select the Network cues to change (tip: Command-F in QLab, search for the text,
--              then "Select Found"). Run the script, type the text to find, then the new text.
-- Notes:       - Capital letters matter, because OSC addresses care about them: "/Cue" won't
--                match "/cue" (see matchCase below).
--              - Only changes cues whose custom message contains the text. Network cues that use a
--                patch's built-in messages (an Eos "fire cue", a QLab "go"...) have no custom
--                message, so they're left alone and counted at the end.
--              - Replaces every place the text appears in a message, not just the first.
-- Author:      Taylor Glad (tidied 12/6/2026, fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--true = capital letters must match ("/Cue" doesn't match "/cue"). Best for OSC.
--false = ignore capital letters when finding
set matchCase to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Check the selection, and ask for the text to find and the new text
	-- ------------------------------------------------------------

	set selectedCues to (selected as list)
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Select the Network cues to change (Command-F, then Select Found) and run the script again." with title "OSC Find & Replace" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if nothing is selected

	set findText to text returned of (display dialog "Text to find in the OSC messages:" default answer "" with title "OSC Find & Replace" with icon 1)

	--stop if nothing was typed: replacing "" would put the new text between every character
	if findText is "" then
		display dialog "Nothing to find was typed, so nothing was changed." with title "OSC Find & Replace" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the find text is empty

	set replaceText to text returned of (display dialog "Replace \"" & findText & "\" with:" default answer "" with title "OSC Find & Replace" with icon 1)

	-- ------------------------------------------------------------
	-- 2. Change each cue whose custom message has the text in it
	-- ------------------------------------------------------------

	set changedCount to 0
	set noCustomCount to 0
	repeat with eachCue in selectedCues
		if q type of eachCue is "Network" then
			set oldMessage to custom string of eachCue

			--a cue using a patch's built-in message (Eos, QLab...) reads back as "status:error"
			if oldMessage is missing value then
				set noCustomCount to noCustomCount + 1
			else if oldMessage is "status:error" or oldMessage is "" then
				set noCustomCount to noCustomCount + 1
			else
				set newMessage to my replaceAll(oldMessage, findText, replaceText, matchCase)
				--only write it back if something really changed
				considering case
					if newMessage is not oldMessage then
						set custom string of eachCue to newMessage
						set changedCount to changedCount + 1
					end if --if the message changed
				end considering --capital letters count when comparing
			end if --if the cue has a custom message
		end if --if it's a Network cue
	end repeat --each selected cue

	-- ------------------------------------------------------------
	-- 3. Report what happened
	-- ------------------------------------------------------------

	set reportText to (changedCount as text) & " cue(s) changed."
	if noCustomCount > 0 then set reportText to reportText & return & return & (noCustomCount as text) & " Network cue(s) have no custom message (it's empty, or the cue uses a patch's built-in message like an Eos cue), so they were left alone."
	display dialog reportText with title "OSC Find & Replace" with icon 1 buttons {"OK"} default button "OK"

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--replaces every copy of findText in theText with replaceText
--(text item delimiters ignore capital letters unless they're inside "considering case")
on replaceAll(theText, findText, replaceText, matchCase)
	set oldDelimiters to AppleScript's text item delimiters
	if matchCase then
		considering case
			set AppleScript's text item delimiters to findText
			set textPieces to text items of theText
		end considering --capital letters count when finding
	else
		set AppleScript's text item delimiters to findText
		set textPieces to text items of theText
	end if --whether capital letters matter
	set AppleScript's text item delimiters to replaceText
	set newText to textPieces as text
	set AppleScript's text item delimiters to oldDelimiters
	return newText
end replaceAll

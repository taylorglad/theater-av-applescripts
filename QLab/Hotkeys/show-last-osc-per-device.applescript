-- Name:        Show Last OSC Message per Device
-- Description: For each network patch (each device QLab talks to), shows the last message the
--              current cue list sends it before the playhead. Handy after jumping around in tech:
--              it tells you what state each device should be in at this point in the show.
-- Works with:  QLab 5
-- How to use:  Put the playhead on a cue and run (a Script cue with a hotkey works well). A dialog
--              lists each device and its last message, with the cue it comes from.
-- Notes:       - Goes by the order of the cue list, not by what really fired. QLab doesn't keep a
--                log of sent messages, so this is "what the show would have sent by now".
--              - The playhead cue itself isn't counted, since it hasn't been GO'd yet.
--                If there's no playhead, the whole cue list is checked.
--              - Looks inside groups. Cues in a Timeline or "fire all" group are taken in list
--                order, which may not be the order they really fire in.
--              - Skips cues that aren't armed (or are inside a group that isn't armed), and
--                Network cues with no patch.
--              - If the playhead is on a cue inside an unarmed group, the whole list is checked
--                (that group is skipped, so the playhead cue is never reached).
--              - Only shows a dialog; it doesn't change cues, the selection or the playhead.
-- Author:      Taylor Glad, 12/5/2026 (tidied 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--network patches to leave out of the list, by name, e.g. {"Local"} to hide messages QLab sends to itself
--{} = show every patch
set patchesToHide to {}

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Find where to stop: the playhead cue
	-- ------------------------------------------------------------

	set theCueList to current cue list
	set stopAtID to ""
	try
		set stopAtID to uniqueID of (playhead of theCueList)
	end try --if there's no playhead, check the whole list

	-- ------------------------------------------------------------
	-- 2. Go through the cue list in order, remembering the last Network cue for each patch
	--    These two lists line up: row 1 of each is about the same patch.
	--      patchNames   = the patch name
	--      patchLastCue = the last Network cue found for it so far
	-- ------------------------------------------------------------

	set patchNames to {}
	set patchLastCue to {}

	set cuesBefore to item 1 of my armedCuesAndStop(theCueList, stopAtID)
	repeat with thisCue in cuesBefore
		if q type of thisCue is "Network" then
			set patchName to network patch name of thisCue

			if patchName is not "none" and patchName is not in patchesToHide then
				--find this patch's row, or add a row if it's the first message for this patch
				set rowNumber to 0
				repeat with i from 1 to (count of patchNames)
					if item i of patchNames is patchName then
						set rowNumber to i
						exit repeat
					end if --if this is the patch's row
				end repeat --each patch found so far

				if rowNumber is 0 then
					set end of patchNames to patchName
					set end of patchLastCue to contents of thisCue
				else
					set item rowNumber of patchLastCue to contents of thisCue
				end if --new patch or one already found
			end if --if the cue is patched and the patch isn't hidden
		end if --if it's a Network cue
	end repeat --each armed cue before the playhead

	-- ------------------------------------------------------------
	-- 3. Show the results
	-- ------------------------------------------------------------

	if (count of patchNames) is 0 then
		display dialog "No Network cues send anything before the playhead in this cue list." with title "Last OSC Message per Device" buttons {"OK"} default button "OK"
		return
	end if --if nothing was found

	set reportText to ""
	repeat with i from 1 to (count of patchNames)
		set patchName to item i of patchNames
		set thisCue to item i of patchLastCue

		--the message: QLab's default name is "<patch number> · <patch name> - <message>",
		--so take off the part before the message when it's there
		--(character id 183 is that middle dot, written this way so the script stays plain text that pastes safely)
		set messageText to q default name of thisCue
		set namePrefix to ((network patch number of thisCue) as text) & " " & (character id 183) & " " & patchName & " - "
		if messageText starts with namePrefix and (length of messageText) > (length of namePrefix) then
			set messageText to text ((length of namePrefix) + 1) thru -1 of messageText
		end if --if the default name starts with the patch

		--where it comes from: the cue's number, or its name if it has no number
		set cueLabel to q number of thisCue
		if cueLabel is "" then set cueLabel to q display name of thisCue

		set reportText to reportText & patchName & ":" & return & "    " & messageText & return & "    (from cue " & cueLabel & ")" & return & return
	end repeat --each patch

	display dialog reportText with title "Last OSC Message per Device" buttons {"OK"} default button "OK"

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--returns the armed cues in a cue list or group, in order, including cues inside groups,
--stopping when it reaches the cue whose uniqueID is stopAtID ("" = don't stop)
--a group that isn't armed is skipped along with everything inside it
--returns two things: the list of cues, and true if it reached the stop cue (so the group it's in stops too)
on armedCuesAndStop(parentCue, stopAtID)
	set foundCues to {}
	tell application id "com.figure53.QLab.5" to tell front workspace
		repeat with eachCue in (cues of parentCue)
			if uniqueID of eachCue is stopAtID then return {foundCues, true}

			if armed of eachCue then
				set end of foundCues to contents of eachCue
				if q type of eachCue is "Group" then
					set {groupCues, reachedStop} to my armedCuesAndStop(contents of eachCue, stopAtID)
					set foundCues to foundCues & groupCues
					if reachedStop then return {foundCues, true}
				end if --if it's a group
			end if --if the cue is armed
		end repeat --each cue in the list or group
	end tell --QLab
	return {foundCues, false}
end armedCuesAndStop

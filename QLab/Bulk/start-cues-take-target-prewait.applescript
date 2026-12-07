-- Name:        Start Cues Take Their Target's Pre-Wait
-- Description: Goes through a group of Start cues and sets each Start cue's pre-wait to the
--              pre-wait of the cue it targets.
-- Works with:  QLab 5
-- How to use:  Select one or more groups (or Start cues), then run the script.
--              Every Start cue directly inside a selected group gets the pre-wait of its target.
--              Selected Start cues get it too.
-- Notes:       - Only looks at cues directly inside each group, not inside groups within it.
--              - Start cues with no target are skipped and listed at the end.
--              - Only the Start cue's pre-wait changes. The target cue isn't touched.
-- Author:      Taylor Glad, 12/6/2026

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--true = show a short report at the end (how many changed, any skipped)
--false = only show a message if something was skipped
set showReport to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Make a list of the Start cues to change
	--    (Start cues inside each selected group, plus any selected Start cues)
	-- ------------------------------------------------------------

	set startCues to {}
	set selectedCues to (selected as list)
	repeat with eachCue in selectedCues
		if q type of eachCue is "Group" then
			--a group: take the Start cues directly inside it
			set groupChildren to cues of eachCue
			repeat with eachChild in groupChildren
				if q type of eachChild is "Start" then set end of startCues to contents of eachChild
			end repeat --each cue in the group
		else if q type of eachCue is "Start" then
			--a Start cue: take it as it is
			set end of startCues to contents of eachCue
		end if --what type of cue is selected
	end repeat --each selected cue

	--stop if there are no Start cues to change
	if (count of startCues) is 0 then
		display dialog "No Start cues found. Select a group of Start cues (or the Start cues themselves) and run the script again." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if there are no Start cues

	-- ------------------------------------------------------------
	-- 2. Give each Start cue its target's pre-wait
	-- ------------------------------------------------------------

	set changedCount to 0
	set noTargetLabels to {}

	repeat with eachStart in startCues
		set targetCue to cue target of eachStart

		if targetCue is missing value then
			--no target: skip it, and remember it for the report
			set cueLabel to q number of eachStart
			if cueLabel is "" then set cueLabel to q display name of eachStart
			set end of noTargetLabels to cueLabel
		else
			set pre wait of eachStart to (pre wait of targetCue)
			set changedCount to changedCount + 1
		end if --if the Start cue has a target
	end repeat --each Start cue

	-- ------------------------------------------------------------
	-- 3. Report what happened
	-- ------------------------------------------------------------

	set reportText to "Set the pre-wait of " & changedCount & " Start cue(s) to match their targets."
	if noTargetLabels is not {} then
		set oldDelimiters to AppleScript's text item delimiters
		set AppleScript's text item delimiters to ", "
		set reportText to reportText & return & return & (count of noTargetLabels) & " Start cue(s) have no target and were skipped:" & return & (noTargetLabels as text)
		set AppleScript's text item delimiters to oldDelimiters
	end if --if any were skipped

	if showReport or noTargetLabels is not {} then
		display dialog reportText with title "Start Cues Take Their Target's Pre-Wait" buttons {"OK"} default button "OK"
	end if --if there's something to report

end tell --QLab

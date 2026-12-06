-- Name:        Fire Cue and Record Its Time
-- Description: While a Timeline group is playing, fires the selected cue and sets its pre-wait to the
--              group's elapsed time, so it lands at that moment in timeline view. Like QLab's "Record
--              Cue Sequence", but it times the cues you already have instead of making Start cues.
-- Works with:  QLab 5
-- How to use:  Put this in a Script cue with a hotkey (or in Workspace Settings > Scripts).
--              Make a Timeline group with your audio/video track(s) and the cues to time (Start,
--              Network, etc.). Start the group, select the first cue to time, and press the hotkey
--              at the moment it should happen. The selection moves to the next cue in the group,
--              so you can keep pressing the hotkey through the song.
-- Notes:       - If the selected cue isn't in the playing Timeline group, it gets moved into it
--                (see moveIntoGroup below).
--              - The cue fires straight away, whatever its old pre-wait was.
--              - The time is the group's elapsed time, so it's right if the group plays at rate 1.
--              - This is a programming tool, not a show hotkey: it moves the selection on purpose.
-- Author:      Taylor Glad, 12/5/2026

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--true = after firing, select the next cue in the group, ready for the next press
--false = leave the selection where it is
set selectNextCue to true

--true = if the selected cue isn't in the playing Timeline group, move it to the end of that group
--false = only time cues that are already in the playing Timeline group (anything else shows an error)
set moveIntoGroup to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Check the selection
	-- ------------------------------------------------------------

	--stop if nothing is selected
	set selectedCues to (selected as list)
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Select the cue you want to fire and time." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if nothing is selected

	set theCue to last item of selectedCues

	-- ------------------------------------------------------------
	-- 2. Find the playing Timeline group, and grab its time right away
	--    (so the time is the moment the hotkey was pressed, not after the script's other work)
	--    If the selected cue is inside a playing Timeline group, use that one.
	--    Otherwise use the first playing Timeline group (active cues also lists
	--    the cues playing inside groups, and this Script cue itself, so check each one).
	-- ------------------------------------------------------------

	set groupCue to missing value
	set theParent to parent of theCue
	if q type of theParent is "Group" then
		if mode of theParent is timeline and running of theParent then set groupCue to theParent
	end if --if the selected cue is inside a group

	if groupCue is missing value then
		repeat with eachCue in (active cues as list)
			if q type of eachCue is "Group" and mode of eachCue is timeline then
				set groupCue to contents of eachCue
				exit repeat
			end if --if it's a Timeline group
		end repeat --each playing cue
	end if --if the selected cue's own group isn't playing

	--stop if no Timeline group is playing
	if groupCue is missing value then
		display dialog "No Timeline group is playing. Start one, then run this script to fire and time the selected cue." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if no Timeline group is playing

	set elapsedTime to action elapsed of groupCue

	--stop if the selected cue is the group itself
	if uniqueID of theCue is uniqueID of groupCue then
		display dialog "The selected cue is the playing group itself. Select a cue inside it." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the group itself is selected

	-- ------------------------------------------------------------
	-- 3. Work out which cue to select next: the first cue after this one that isn't an
	--    audio/video track (those are the song, not the cues being timed)
	--    Done now, before the cue might get moved out of its spot.
	-- ------------------------------------------------------------
	
	set nextCue to missing value
	set passedThisCue to false
	repeat with eachCue in (cues of (parent of theCue))
		if passedThisCue and q type of eachCue is not in {"Audio", "Video"} then
			set nextCue to contents of eachCue
			exit repeat
		end if --if this is the next cue to time
		if uniqueID of eachCue is uniqueID of theCue then set passedThisCue to true
	end repeat --each cue next to the selected one
	
	-- ------------------------------------------------------------
	-- 4. If the cue isn't in the group yet, move it in
	--    (moving has to go through the cue's parent, not the workspace)
	-- ------------------------------------------------------------

	if uniqueID of (parent of theCue) is not uniqueID of groupCue then
		if moveIntoGroup then
			move cue id (uniqueID of theCue) of parent of theCue to end of groupCue
		else
			display dialog "The selected cue isn't in the playing Timeline group. Move it into the group first, or set moveIntoGroup to true." with icon 2 buttons {"OK"} default button "OK"
			return
		end if --if the cue can be moved into the group
	end if --if the cue isn't in the group

	-- ------------------------------------------------------------
	-- 5. Fire the cue, then give it its new time
	--    - The playing group has already started this cue on its old pre-wait, so stop it first,
	--      or the group would fire it again when the old pre-wait runs out.
	--    - Set the pre-wait to 0 before starting, so it fires now instead of waiting.
	--    - Set the real pre-wait after it has fired, so it doesn't change how this run plays.
	-- ------------------------------------------------------------

	stop theCue
	set pre wait of theCue to 0
	start theCue
	set pre wait of theCue to elapsedTime

	-- ------------------------------------------------------------
	-- 6. Select the next cue, ready for the next press
	-- ------------------------------------------------------------
	
	if selectNextCue and nextCue is not missing value then
		set selected to {nextCue}
	end if --if there's a next cue to select
	
end tell --QLab

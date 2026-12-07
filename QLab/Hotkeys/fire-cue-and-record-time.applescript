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
--                (see moveIntoGroup in Settings).
--              - A cue inside a plain (non-Timeline) group within the playing group isn't moved:
--                the script stops with a message, so it never pulls cues out of your groups.
--              - The cue fires straight away, whatever its old pre-wait was.
--              - Paused groups don't count as playing.
--              - Only one parent Timeline group should be playing. A cue already inside it, or inside
--                one of its playing subgroups, stays there and is timed against its own group.
--                A cue from anywhere else is moved into the parent group (the one playing longest).
--              - The time is grabbed before anything else, so it's the moment the hotkey ran.
--              - The time is the group's elapsed time, so it's right if the group plays at rate 1.
--              - This is a programming tool, not a show hotkey: it moves the selection (and with it
--                the playhead) on purpose.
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
	-- 1. Find the playing Timeline group and grab its time FIRST, before anything else
	--    The media keeps playing while the script works, so every check done before reading
	--    the time would make the recorded time late.
	--    Only one parent group should be playing. Its own subgroups also count as playing
	--    Timeline groups, so the parent is the one that has been playing longest (it started first).
	--    Every playing Timeline group's time is remembered too, because a cue inside a subgroup
	--    is timed against that subgroup. (Active cues also lists the cues playing inside the
	--    group, and this Script cue itself, so each one is checked.)
	--    These two lists line up: row 1 of each is about the same group.
	--      playingGroupIDs   = the uniqueID of each playing Timeline group
	--      playingGroupTimes = its elapsed time, read the moment it was found
	-- ------------------------------------------------------------
	
	set groupCue to missing value
	set groupTime to -1
	set playingGroupIDs to {}
	set playingGroupTimes to {}
	set playingCues to (active cues as list)
	repeat with eachCue in playingCues
		if q type of eachCue is "Group" then
			if mode of eachCue is timeline and running of eachCue then
				set thisElapsed to action elapsed of eachCue
				set end of playingGroupIDs to uniqueID of eachCue
				set end of playingGroupTimes to thisElapsed
				if thisElapsed > groupTime then
					set groupTime to thisElapsed
					set groupCue to contents of eachCue
				end if --if it has been playing longest so far
			end if --if it's a playing Timeline group (paused ones are skipped)
		end if --if it's a group
	end repeat --each playing cue
	
	--stop if no Timeline group is playing
	if groupCue is missing value then
		display dialog "No Timeline group is playing. Start one, then run this script to fire and time the selected cue." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if no Timeline group is playing
	
	-- ------------------------------------------------------------
	-- 2. Check the selection
	-- ------------------------------------------------------------
	
	--stop if nothing is selected
	set selectedCues to (selected as list)
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Select the cue you want to fire and time." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if nothing is selected
	
	set theCue to last item of selectedCues
	
	--if the cue is already inside a playing Timeline group (the parent or one of its subgroups),
	--time it against that group and leave it where it is
	--otherwise it gets moved into the parent group in step 4, and timed against that
	set parentID to uniqueID of (parent of theCue)
	set elapsedTime to groupTime
	set alreadyInPlayingGroup to false
	repeat with i from 1 to (count of playingGroupIDs)
		if item i of playingGroupIDs is parentID then
			set elapsedTime to item i of playingGroupTimes
			set alreadyInPlayingGroup to true
		end if --if this is the cue's own group
	end repeat --each playing Timeline group
	
	--stop if the selected cue is the group itself
	if uniqueID of theCue is uniqueID of groupCue then
		display dialog "The selected cue is the playing group itself. Select a cue inside it." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the group itself is selected

	--stop if the cue is deeper inside the playing group, in a plain (non-Timeline) group:
	--moving it would pull it out of that group and change the show's structure
	if not alreadyInPlayingGroup then
		set ancestorCue to parent of theCue
		--(check q type, not class: QLab says every group's class is "cue list")
		repeat while q type of ancestorCue is not "Cue List"
			if uniqueID of ancestorCue is uniqueID of groupCue then
				display dialog "The selected cue is inside a group within the playing group. Move it up into the Timeline group first, so this script doesn't pull it out of its group." with icon 2 buttons {"OK"} default button "OK"
				return
			end if --if the playing group is above this cue
			set ancestorCue to parent of ancestorCue
		end repeat --each group above the cue
	end if --if the cue isn't directly in a playing group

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

	if not alreadyInPlayingGroup then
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

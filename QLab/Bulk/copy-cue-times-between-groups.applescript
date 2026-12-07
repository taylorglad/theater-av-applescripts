-- Name:        Copy Cue Times Between Groups
-- Description: Copies the times (pre-waits) of the Start cues in one group onto the Start cues
--              in another group, in order: the 1st Start cue gets the 1st time, the 2nd gets the
--              2nd, and so on. For when two groups should hit at the same moments.
-- Works with:  QLab 5
-- How to use:  Select the two groups (they can be collapsed), then run the script. It asks which
--              group to copy FROM before changing anything. Click "Swap" if it has them the
--              wrong way round.
-- Notes:       - Only looks at cues directly inside each group, not inside groups within it.
--              - Matches cues by order, not by name. If one group has more Start cues than the
--                other, the extra ones are left alone and the script tells you.
--              - Only the pre-wait changes. Targets, names and everything else stay.
--              - Unarmed cues count too, so the order stays the same as what you see.
-- Author:      Taylor Glad, 12/6/2026 (fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the type of cue whose times get copied
--use the type name the way QLab shows it, e.g. "Start", "Network", "MIDI", "Light", "Memo"
set cueTypeToCopy to "Start"

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Check that two groups are selected
	-- ------------------------------------------------------------

	set selectedGroups to {}
	set selectedCues to (selected as list)
	repeat with eachCue in selectedCues
		if q type of eachCue is "Group" then set end of selectedGroups to contents of eachCue
	end repeat --each selected cue

	if (count of selectedGroups) is not 2 then
		display dialog ("Please select exactly two groups. (" & (count of selectedGroups) & " groups are selected.)") with title "Copy Cue Times Between Groups" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if there aren't exactly two groups selected

	set fromGroup to item 1 of selectedGroups
	set toGroup to item 2 of selectedGroups

	-- ------------------------------------------------------------
	-- 2. Check which way round to copy
	-- ------------------------------------------------------------

	set fromCues to my cuesOfType(fromGroup, cueTypeToCopy)
	set toCues to my cuesOfType(toGroup, cueTypeToCopy)

	set confirmText to "Copy the times of the " & cueTypeToCopy & " cues" & return & return
	set confirmText to confirmText & "FROM:  " & (q display name of fromGroup) & "  (" & (count of fromCues) & " cues)" & return
	set confirmText to confirmText & "TO:      " & (q display name of toGroup) & "  (" & (count of toCues) & " cues)"
	set buttonClicked to button returned of (display dialog confirmText with title "Copy Cue Times Between Groups" buttons {"Cancel", "Swap", "Copy"} default button "Copy" cancel button "Cancel")

	--swap the two groups if they were the wrong way round
	if buttonClicked is "Swap" then
		set {fromGroup, toGroup} to {toGroup, fromGroup}
		set {fromCues, toCues} to {toCues, fromCues}
	end if --if Swap was clicked

	--stop if there's nothing to copy from, or nothing to copy to
	if (count of fromCues) is 0 or (count of toCues) is 0 then
		display dialog ("One of the groups has no " & cueTypeToCopy & " cues directly inside it, so there's nothing to copy.") with title "Copy Cue Times Between Groups" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if either group has no cues of this type

	-- ------------------------------------------------------------
	-- 3. Copy the times, in order
	--    (only as far as the shorter list, so we don't run out of cues)
	-- ------------------------------------------------------------

	if (count of fromCues) < (count of toCues) then
		set copyLimit to count of fromCues
	else
		set copyLimit to count of toCues
	end if --which list is shorter

	repeat with i from 1 to copyLimit
		set pre wait of (item i of toCues) to (pre wait of (item i of fromCues))
	end repeat --each pair of cues

	-- ------------------------------------------------------------
	-- 4. Report what happened (including any cues left over)
	-- ------------------------------------------------------------

	set leftoverCount to (count of fromCues) - (count of toCues)
	if leftoverCount > 0 then
		display dialog ("Copied " & copyLimit & " times. The FROM group had " & leftoverCount & " more " & cueTypeToCopy & " cue(s), so the last time(s) weren't used.") with title "Copy Cue Times Between Groups" with icon 1 buttons {"OK"} default button "OK"
	else if leftoverCount < 0 then
		display dialog ("Copied " & copyLimit & " times. The TO group has " & -leftoverCount & " more " & cueTypeToCopy & " cue(s) at the end that weren't changed.") with title "Copy Cue Times Between Groups" with icon 1 buttons {"OK"} default button "OK"
	else
		--say so even when it all matched, so a silent stop in a Script cue can't look like success
		display dialog ("Copied " & copyLimit & " times.") with title "Copy Cue Times Between Groups" with icon 1 buttons {"OK"} default button "OK"
	end if --if either group had extra cues

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--returns the cues of one type directly inside a group, top to bottom
on cuesOfType(groupCue, typeName)
	set foundCues to {}
	tell application id "com.figure53.QLab.5" to tell front workspace
		set groupChildren to cues of groupCue
		repeat with eachCue in groupChildren
			if q type of eachCue is typeName then set end of foundCues to contents of eachCue
		end repeat --each cue in the group
	end tell --QLab
	return foundCues
end cuesOfType

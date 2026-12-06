--shows how to drop a memo into a playing group at the group's current time
--  "active cues" = everything running or paused right now
--  "action elapsed" = how far into its action a cue is (for a group, how far into the group)
--  the memo's pre-wait is set to that time, so in a Timeline group it lands at that moment
--Taking the first active cue is a shortcut: it may not be the group (it could be a cue inside it, or
--this Script cue). The full version, QLab/Hotkeys/drop-memo-in-running-timeline.applescript, looks
--for a Timeline group and puts the selection and playhead back afterwards.

set theMemo to "Your text here"
tell application id "com.figure53.QLab.5" to tell front workspace
	set activeCues to active cues
	set groupCue to the first item of activeCues
	set elapsedTime to the action elapsed of groupCue
	
	--making a cue selects it, so grab the new cue from the selection
	make type "Memo"
	set theCue to last item of (selected as list)
	set the pre wait of theCue to elapsedTime
	set the q name of theCue to theMemo
	
	--move it into the group (referenced through its parent, like delete)
	set newQID to uniqueID of theCue
	move cue id newQID of parent of theCue to end of groupCue
end tell --QLab

-- Name:        Drop Memo in Running Timeline
-- Description: While a Timeline group is playing, adds a Memo cue inside it at the exact
--              moment you run the script. Handy for marking spots on the fly (camera
--              shots, cues to build later) while you listen through a track.
-- Works with:  QLab 5
-- How to use:  Put this in a Script cue with a hotkey (or in Workspace Settings > Scripts).
--              Start a Timeline group, and press the hotkey wherever you want a marker.
-- Notes:       - The memo's pre-wait is set to the group's elapsed time, so it shows up
--                at that spot in timeline view.
--              - If more than one Timeline group is playing (a group and its subgroups), it uses
--                the one that has been playing longest: the parent. Paused groups don't count.
--              - Looks in every open workspace for the playing group, so it works whichever
--                QLab window is in front.
--              - Your selection and playhead are put back afterward, so the next GO is
--                still the cue you expect.
--              - If something goes wrong it shows the error, instead of failing silently.
-- Author:      Taylor Glad (fixes 12/7/2026, 12/10/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the name given to each new memo cue
set memoName to "IMAG"

-- ============================================================
-- SCRIPT
-- ============================================================

--everything is inside a "try", so an error shows a message instead of failing silently
--(a Script cue that hits an error just stops, with no message)
try
	tell application id "com.figure53.QLab.5"

		-- ------------------------------------------------------------
		-- 1. Find the playing Timeline group and grab its time
		--    (look through everything that's playing in every open workspace, since the
		--    front window isn't always the show, and the list also includes the cues
		--    inside the group, and this script itself)
		--    - Paused groups are skipped: active cues lists them too, but "running" is false.
		--    - A group's subgroups are playing Timeline groups too, so the one playing longest
		--      (the parent, which started first) wins.
		--    - Each group's time is read the moment it's found, so the memo lands where the
		--      hotkey was pressed.
		-- ------------------------------------------------------------

		set groupCue to missing value
		set showWorkspace to missing value
		set elapsedTime to -1
		set openWorkspaces to (workspaces as list)
		repeat with eachWorkspace in openWorkspaces
			tell (contents of eachWorkspace)
				set playingCues to (active cues as list)
				repeat with eachCue in playingCues
					if q type of eachCue is "Group" then
						if mode of eachCue is timeline and running of eachCue then
							set thisElapsed to action elapsed of eachCue
							if thisElapsed > elapsedTime then
								set elapsedTime to thisElapsed
								set groupCue to contents of eachCue
								set showWorkspace to contents of eachWorkspace
							end if --if it has been playing longest so far
						end if --if it's a playing Timeline group
					end if --if it's a group
				end repeat --each playing cue
			end tell --this workspace
		end repeat --each open workspace

		--stop if no Timeline group is playing
		if groupCue is missing value then
			display dialog "No Timeline group is playing. Start one, then run this script to drop a memo into it." with title "Drop Memo" with icon 2 buttons {"OK"} default button "OK"
			return
		end if --if no Timeline group is playing

		--the rest happens in the workspace where the group is playing
		tell showWorkspace

			-- ------------------------------------------------------------
			-- 2. Remember the selection and playhead
			--    (making a new cue selects it, which can move the playhead mid-show)
			-- ------------------------------------------------------------

			--(the playhead is read in a "try": if there isn't one, there's nothing to put back)
			set theCueList to current cue list
			set savedSelection to (selected as list)
			set savedPlayhead to missing value
			try
				set savedPlayhead to playhead of theCueList
			end try --reading the playhead

			-- ------------------------------------------------------------
			-- 3. Make the memo and move it into the group
			-- ------------------------------------------------------------

			--QLab makes the new cue below the selected cue and selects it, so grab it from the selection
			make type "Memo"
			set newCue to last item of (selected as list)
			set q name of newCue to memoName
			--no cue number, so memos don't use up real cue numbers
			set q number of newCue to ""
			set pre wait of newCue to elapsedTime

			--move it to the end of the running group
			move cue id (uniqueID of newCue) of parent of newCue to end of groupCue

			-- ------------------------------------------------------------
			-- 4. Put the selection and playhead back
			--    (each in its own "try": if putting the selection back fails, the playhead
			--    still gets put back, so the next GO is still the cue you expect)
			-- ------------------------------------------------------------

			try
				set selected to savedSelection
			end try --putting the selection back
			if savedPlayhead is not missing value then
				try
					set playhead of theCueList to savedPlayhead
				end try --putting the playhead back
			end if --if there was a playhead

		end tell --the show's workspace
	end tell --QLab

on error errorMessage number errorNumber
	--show what went wrong, so a failed memo doesn't go unnoticed
	tell application id "com.figure53.QLab.5"
		display dialog "Drop Memo couldn't add the memo:" & return & return & errorMessage & " (" & errorNumber & ")" with title "Drop Memo" with icon 2 buttons {"OK"} default button "OK"
	end tell --QLab
end try --everything

-- Name:        Omega 13: Panic Recent Cues
-- Description: Panics every cue that started in the last few seconds (13 by default), and leaves
--              everything that's been running longer alone. For undoing a wrong GO without
--              killing the whole show. Named after the Omega 13 in Galaxy Quest.
-- Works with:  QLab 5
-- How to use:  Put this in a Script cue with a hotkey (or in Workspace Settings > Scripts), and
--              press it right after a GO you want to take back.
-- Notes:       - "Started" means when the cue's action began. A cue still counting down its pre-wait
--                counts from when it was triggered. So a cue you just GO'd is panicked even if its
--                pre-wait hasn't run out, but a cue waiting in a Timeline group that has been
--                playing for a while is left alone.
--              - Paused cues are left alone (you can't tell how long ago a paused cue started).
--              - A cue that a long Timeline group fired in the last few seconds counts as recent too,
--                so it's panicked while the group itself keeps playing.
--              - Panic fades cues out over the workspace's panic duration (Workspace Settings >
--                General), so it isn't a hard cut.
--              - Script cues are never panicked, so this script doesn't stop itself halfway.
--              - The selection and playhead don't move, so you can GO again straight away.
-- Author:      Taylor Glad, 12/5/2026

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--cues that started less than this many seconds ago get panicked (any number, decimals are fine)
set secondsBack to 13

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Make a list of the cues that started less than secondsBack ago
	--    (all checked first, then panicked together, so panicking one cue
	--    can't change the times of the others while we're still checking)
	-- ------------------------------------------------------------

	set cuesToPanic to {}
	set playingCues to (active cues as list)
	repeat with eachCue in playingCues
		--skip Script cues, and paused cues (active cues lists those too)
		if q type of eachCue is not "Script" and running of eachCue then

			--how long ago this cue started:
			--still in its pre-wait = time since it was triggered, otherwise = time since its action began
			--(action elapsed stays 0 until the pre-wait is over. Don't compare pre wait elapsed with
			--pre wait: pre wait elapsed goes back to 0 once the pre-wait is done, so a cue that had a
			--pre-wait would look brand new and get panicked however long it had been playing)
			if (action elapsed of eachCue) is 0 then
				set secondsSinceStart to pre wait elapsed of eachCue
			else
				set secondsSinceStart to action elapsed of eachCue
			end if --if the cue is still in its pre-wait

			if secondsSinceStart < secondsBack then
				set end of cuesToPanic to contents of eachCue
			end if --if it started recently

		end if --if it's a playing cue that isn't a Script cue
	end repeat --each running or paused cue

	-- ------------------------------------------------------------
	-- 2. Panic them
	-- ------------------------------------------------------------

	repeat with eachCue in cuesToPanic
		panic (contents of eachCue)
	end repeat --each cue to panic

end tell --QLab

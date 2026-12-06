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
	repeat with eachCue in (active cues as list)
		if q type of eachCue is not "Script" then

			--how long ago this cue started:
			--still in its pre-wait = time since it was triggered, otherwise = time since its action began
			if (pre wait elapsed of eachCue) < (pre wait of eachCue) then
				set secondsSinceStart to pre wait elapsed of eachCue
			else
				set secondsSinceStart to action elapsed of eachCue
			end if --if the cue is still in its pre-wait

			if secondsSinceStart < secondsBack then
				set end of cuesToPanic to contents of eachCue
			end if --if it started recently

		end if --if it isn't a Script cue
	end repeat --each running or paused cue

	-- ------------------------------------------------------------
	-- 2. Panic them
	-- ------------------------------------------------------------

	repeat with eachCue in cuesToPanic
		panic eachCue
	end repeat --each cue to panic

end tell --QLab

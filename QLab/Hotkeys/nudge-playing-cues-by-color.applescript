-- Name:        Nudge Playing Cues by Color
-- Description: Turns the main level of every playing Audio, Video and Mic cue of one color up or down
--              by a set amount, for riding levels live from a hotkey.
-- Works with:  QLab 5
-- How to use:  Color the cues you want this hotkey to control (for example, all the music red).
--              Put this in a Script cue with a hotkey, and set cueColor and increment below.
--              Make one copy per color and direction: Red up (increment 1), Red down (increment -1),
--              Blue up, and so on.
-- Notes:       - Only changes cues that are actually playing. Cues still counting down their
--                pre-wait, and paused cues, are left alone.
--              - Changes the cue's main level (the top-left of its level matrix). It stays changed
--                for the next time the cue plays, so reset it after the show if you need to.
--              - A Fade cue that is fading the same cue will take over from the nudge.
--              - Uses the cue's first color (not the second color it can change to while playing).
-- Author:      Taylor Glad (tidied 12/6/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the color of the cues this hotkey changes, as QLab names it: "red", "orange", "green", "blue",
--"purple", "yellow"... (capital letters don't matter)
set cueColor to "red"

--how many dB to change the level by each press: 1 turns it up 1 dB, -1 turns it down 1 dB
set increment to 1

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Nudge each playing cue of the right type and color
	--    (active cues also lists cues that are paused or still in their pre-wait,
	--    so each one is checked before changing it)
	-- ------------------------------------------------------------

	set playingCues to (active cues as list)
	repeat with eachCue in playingCues
		if q type of eachCue is in {"Audio", "Video", "Mic"} then
			if q color of eachCue is cueColor then

				--only cues that are really playing: running, and past their pre-wait
				--(action elapsed is 0 until the pre-wait is done and the cue's audio starts)
				if running of eachCue and (action elapsed of eachCue) > 0 then
					set currentLevel to getLevel eachCue row 0 column 0
					setLevel eachCue row 0 column 0 db (currentLevel + increment)
				end if --if it's really playing

			end if --if it's the right color
		end if --if it's an Audio, Video or Mic cue
	end repeat --each playing cue

end tell --QLab

-- Name:        Route Audio by File Name
-- Description: Sets the level matrix of the selected Audio/Video cues from their file names, so
--              "Song_base.wav" goes to the Track outputs, "Song_clk.wav" to the Click output, and so on.
-- Works with:  QLab 5
-- How to use:  Fill in the routing matrix in Settings below (which text in a file name goes to which
--              output). Select the Audio/Video cues to route, then run the script.
-- Notes:       - Works on mono and stereo files. Cues with more than 2 channels, or with no audio
--                (missing file), are skipped and flagged.
--              - Uses the FILE name (QLab's default name), so renaming a cue doesn't change its routing.
--              - Matching ignores capital letters: "_BASE" matches "song_base.wav".
--              - A file can match more than one row: "_base" in rows 1 and 2 sends it to both.
--              - Files that match nothing get the default routing (see Settings) and are flagged.
--              - Every crosspoint up to outputsToClear is turned off first, then the matches are set.
-- Author:      Taylor Glad, 10/7/2022 (tidied 12/6/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--L, R and M are just shortcuts so the matrix below needs fewer quotation marks
set L to "L"
set R to "R"
set M to "M"

--THE ROUTING MATRIX: one row per output, like this:
--  set the end of theAudioMatrix to {output number, {"text 1", "text 2"}, L, R or M} --label
--  - output number: the QLab output (column in the cue's level matrix)
--  - the texts: if the file name contains ANY of these, it goes to this output (capitals don't matter)
--  - L = left of a stereo pair, R = right of a stereo pair, M = a mono output
--    (a mono file goes to every L/R/M output it matches. A stereo file sends left to L,
--    right to R, and both at -6 dB to M)
--  - the label after the -- is just for you
--Choose texts carefully: if a song is called "Sweet Caroline", use "_swt" for sweetener, not "sweet".
--If you get an error, check for a missing quotation mark or comma in these lines.
set theAudioMatrix to {}
set the end of theAudioMatrix to {1, {"_base"}, L} --Track L
set the end of theAudioMatrix to {2, {"_base"}, R} --Track R
set the end of theAudioMatrix to {3, {"Sing", "_SWT"}, L} --Sweetener L
set the end of theAudioMatrix to {4, {"Sing", "_SWT"}, R} --Sweetener R
set the end of theAudioMatrix to {5, {"_clk"}, M} --Click

(* 16 output example (copy these lines above in place of the ones there)
set the end of theAudioMatrix to {1, {"_CLK", "Click"}, M} --Click
set the end of theAudioMatrix to {2, {"_Cues"}, M} --Cues
set the end of theAudioMatrix to {3, {"_ACGTR"}, L} --Acoustic Guitar L
set the end of theAudioMatrix to {4, {"_ACGTR"}, R} --Acoustic Guitar R
set the end of theAudioMatrix to {5, {"_BGV"}, L} --Background Vocals L
set the end of theAudioMatrix to {6, {"_BGV"}, R} --Background Vocals R
set the end of theAudioMatrix to {7, {"_BSS", "Bass"}, L} --Bass L
set the end of theAudioMatrix to {8, {"_BSS", "Bass"}, R} --Bass R
set the end of theAudioMatrix to {9, {"_DRMS", "Drums"}, L} --Drums L
set the end of theAudioMatrix to {10, {"_DRMS", "Drums"}, R} --Drums R
set the end of theAudioMatrix to {11, {"_ELGTR"}, L} --Electric Guitar L
set the end of theAudioMatrix to {12, {"_ELGTR"}, R} --Electric Guitar R
set the end of theAudioMatrix to {13, {"_KYS", "Keys"}, L} --Keys L
set the end of theAudioMatrix to {14, {"_KYS", "Keys"}, R} --Keys R
set the end of theAudioMatrix to {15, {"_PRC", "Perc"}, L} --Percussion L
set the end of theAudioMatrix to {16, {"_PRC", "Perc"}, R} --Percussion R
*)

--how many outputs to turn off before routing (a number, like 16)
--set it to at least the highest output your cues use, or old routing past it is left on
set outputsToClear to 16

--where files that match nothing go (output numbers)
--a stereo file sends left to defaultLeftOutput and right to defaultRightOutput
--a mono file goes to both
set defaultLeftOutput to 1
set defaultRightOutput to 2

-- ============================================================
-- SCRIPT
-- ============================================================

set unmatchedCount to 0 --cues that matched nothing and got the default routing
set skippedCount to 0 --cues with more than 2 channels or no audio, left alone

tell application id "com.figure53.QLab.5" to tell front workspace

	set selectedCues to (selected as list)
	repeat with eachCue in selectedCues
		if q type of eachCue is in {"Audio", "Video"} then

			-- ------------------------------------------------------------
			-- 1. Check the cue has a mono or stereo file
			--    0 channels usually means the file is missing or not loaded yet
			-- ------------------------------------------------------------

			set channelCount to audio input channels of eachCue
			set fileName to q default name of eachCue

			if channelCount < 1 or channelCount > 2 or fileName is "" then
				set flagged of eachCue to true
				set skippedCount to skippedCount + 1
			else

				-- ------------------------------------------------------------
				-- 2. Turn off every crosspoint, so no old routing is left behind
				--    (row 1 = left/mono channel of the file, row 2 = right channel)
				-- ------------------------------------------------------------

				repeat with outputNumber from 1 to outputsToClear
					setLevel eachCue row 1 column outputNumber db -100
					setLevel eachCue row 2 column outputNumber db -100
				end repeat --each output

				-- ------------------------------------------------------------
				-- 3. Route the file to every output whose texts are in its name
				--    (contains ignores capital letters, so "_BASE" matches "song_base.wav")
				-- ------------------------------------------------------------

				set matchFound to false
				repeat with eachRow in theAudioMatrix
					set outputNumber to item 1 of eachRow
					set rowSide to item 3 of eachRow

					repeat with eachText in (item 2 of eachRow)
						if fileName contains (contents of eachText) then
							if channelCount is 1 then
								--mono file: its one channel goes straight to this output
								setLevel eachCue row 1 column outputNumber db 0
							else if rowSide is "L" then
								--stereo file, left output: send the left channel
								setLevel eachCue row 1 column outputNumber db 0
							else if rowSide is "R" then
								--stereo file, right output: send the right channel
								setLevel eachCue row 2 column outputNumber db 0
							else
								--stereo file, mono output: send both channels, 6 dB down so it isn't louder
								setLevel eachCue row 1 column outputNumber db -6
								setLevel eachCue row 2 column outputNumber db -6
							end if --mono file, or which side of a stereo file

							set matchFound to true
							--this row is done, but keep checking the other rows (a file can go to several outputs)
							exit repeat
						end if --if the file name has this text in it
					end repeat --each text in this row
				end repeat --each row of the matrix

				-- ------------------------------------------------------------
				-- 4. Nothing matched: use the default routing and flag the cue
				-- ------------------------------------------------------------

				if not matchFound then
					set flagged of eachCue to true
					set unmatchedCount to unmatchedCount + 1
					if channelCount is 1 then
						setLevel eachCue row 1 column defaultLeftOutput db 0
						setLevel eachCue row 1 column defaultRightOutput db 0
					else
						setLevel eachCue row 1 column defaultLeftOutput db 0
						setLevel eachCue row 2 column defaultRightOutput db 0
					end if --mono or stereo file
				end if --if nothing matched

			end if --if the cue has a mono or stereo file
		end if --if it's an Audio or Video cue
	end repeat --each selected cue

	-- ------------------------------------------------------------
	-- 5. Report any cues that need a look (they're flagged)
	-- ------------------------------------------------------------

	if unmatchedCount > 0 or skippedCount > 0 then
		set reportText to "Some cues are flagged for a look:" & return
		if unmatchedCount > 0 then set reportText to reportText & return & unmatchedCount & " matched nothing in the routing matrix, so they got the default routing."
		if skippedCount > 0 then set reportText to reportText & return & skippedCount & " were skipped: more than 2 channels, or no audio (missing file?)."
		display dialog reportText with title "Route Audio by File Name" with icon 2 buttons {"OK"} default button "OK"
	end if --if anything needs a look

end tell --QLab

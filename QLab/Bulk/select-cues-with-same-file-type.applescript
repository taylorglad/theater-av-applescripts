-- Name:        Select Cues with Same File Type
-- Description: Selects every cue in the current cue list whose target file has the same file type as
--              the last selected cue (all the WAVs, all the movies…), so they can be edited together.
--              For movies it also checks the codec, so ProRes and H.264 .mov files aren't mixed up.
-- Works with:  QLab 5
-- How to use:  Select one audio or video cue and run. The selection becomes every cue in the current
--              list whose target has a matching file type (and codec, for movies).
-- Notes:       - Looks inside groups too, not just at the top level of the cue list.
--              - Cues with no file target, or whose file is missing, are skipped.
--              - It changes the selection on purpose, so it isn't a mid-run hotkey.
-- Author:      Taylor Glad, written 2023–2024 (filed here 2026-11-03, codec check added 12/5/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--true = movies only match if their video codec is the same too (ProRes 422 only selects ProRes 422)
--false = only check the file type, so every .mov gets selected together, whatever its codec
set matchVideoCodec to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Work out the file type (and codec) of the selected cue
	-- ------------------------------------------------------------

	--stop if nothing is selected
	set selectedCues to (selected as list)
	if (count of selectedCues) is 0 then
		display dialog "Nothing is selected. Please select an audio or video cue." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if nothing is selected

	set selectedCue to last item of selectedCues
	--the file type alone, and with the codec (if codecs are checked)
	set targetType to my getFileKind(selectedCue, false)
	set targetKind to targetType
	if matchVideoCodec and targetType is not "" then set targetKind to my getFileKind(selectedCue, true)

	--stop if the selected cue has no file, or its file can't be found
	if targetKind is "" then
		display dialog "The selected cue doesn't have a file target, or its file is missing. Please select an audio or video cue with a working file." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the selected cue has no usable file

	-- ------------------------------------------------------------
	-- 2. Find every cue in the current cue list with the same kind of file
	--    (including cues inside groups)
	-- ------------------------------------------------------------

	--compare the file type first, and only read the codec for files of the same type
	--(reading a codec is slow, so this skips it for every WAV, AIFF, etc.)
	set matchingCues to {}
	set cuesToCheck to my allCuesIn(current cue list)
	repeat with thisCue in cuesToCheck
		if my getFileKind(thisCue, false) is targetType then
			if not matchVideoCodec then
				set end of matchingCues to contents of thisCue
			else if my getFileKind(thisCue, true) is targetKind then
				set end of matchingCues to contents of thisCue
			end if --if codecs are checked, and match
		end if --if its file is the same type
	end repeat --each cue in the cue list

	-- ------------------------------------------------------------
	-- 3. Select them
	-- ------------------------------------------------------------

	set selected to matchingCues

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--returns every cue in a cue list or group, including cues inside groups inside groups
on allCuesIn(parentCue)
	set foundCues to {}
	tell application id "com.figure53.QLab.5" to tell front workspace
		repeat with eachCue in (cues of parentCue)
			set end of foundCues to contents of eachCue
			if q type of eachCue is "Group" then
				set foundCues to foundCues & my allCuesIn(contents of eachCue)
			end if --if it's a group
		end repeat --each cue in the list or group
	end tell --QLab
	return foundCues
end allCuesIn


--returns text describing what kind of file a cue targets, so two cues can be compared, e.g.
--  "public.mp3"
--  "com.apple.quicktime-movie Apple ProRes 422 'apcn'"
--returns "" if the cue has no file target, or its file is missing
--checkCodec = true adds the video codec to the end, for movies
on getFileKind(aCue, checkCodec)
	tell application id "com.figure53.QLab.5" to tell front workspace
		set targetFile to file target of aCue
	end tell --QLab
	if targetFile is missing value then return ""

	--the file type, the way macOS names it (needs the file to exist, so a missing file gives "")
	try
		tell application "System Events" to set fileKind to (type identifier of (targetFile as alias) as text)
	on error
		return ""
	end try --reading the file type

	--add the video codec, if there is a video track
	--(ProRes, H.264 and HEVC movies are all the same file type, so the type alone can't tell them apart)
	if checkCodec then
		set fileKind to fileKind & " " & my videoCodecOf(POSIX path of targetFile)
	end if --if the codec should be checked

	return fileKind
end getFileKind


--returns the codec of the first video track in a file, like "Apple ProRes 422 'apcn'"
--returns "" for files with no video (audio files), or if the file can't be read
--(avmediainfo is a tool that comes with macOS. It lists each track, and the line saying
--"Format:" under the first "Video" track is the video codec.)
on videoCodecOf(fullPath)
	try
		set codecLine to do shell script "/usr/bin/avmediainfo " & quoted form of fullPath & " | awk '/^Track [0-9]+: Video/ {inVideo=1} inVideo && /Format:/ {sub(/.*Format: /, \"\"); print; exit}'"
	on error
		return ""
	end try --reading the file
	return codecLine
end videoCodecOf

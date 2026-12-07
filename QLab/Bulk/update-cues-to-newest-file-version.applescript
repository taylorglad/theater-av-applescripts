-- Name:        Update Cues to Newest File Version
-- Description: Re-points Audio and Video cues at the newest version of their file in the same folder:
--              "Song_v3.wav" becomes "Song_v4.wav", and "Song 2026-12-05-14-30.wav" becomes
--              "Song 2026-12-06-09-15.wav". Adds a line to the cue's notes saying what changed.
-- Works with:  QLab 5
-- How to use:  Run it and choose Selected (just the selected cues) or All (every Audio and Video cue
--              in the workspace, in every cue list). Or set it up as a watch folder (see below).
-- Notes:       VERSION NUMBERS: "_v", the number, and an optional lowercase letter (v3, v3b, v003),
--              anywhere in the name, followed by "_", a space, or the end of the name.
--                v3b is newer than v3a, which is newer than v3. Leading zeros are fine (v009 < v010).
--              DATES: 12 digits for year, month, day, hour, minute (YYYY MM DD HH MM), anywhere in the
--                name, with 0 to 2 of any character between digits ("2026-12-06_14.30" or
--                "202612061430"). Numbers that can't be a date (month 13, minute 75) are ignored.
--                Feb 31st still counts. Names with a "_v" version are never checked for a date.
--              - A newer file only counts if the rest of its name and its extension are the same
--                ("Song_v4.wav" for "Song_v3.wav", but not "Song_v4.aif" or "Song_v4.wav.asd").
--              - Cues whose notes contain any phrase in skipPhrases are left alone.
--              - Cues with a missing file are skipped.
--              - The cue's name only changes if it's still QLab's default (the file name).
--              WATCH FOLDER (update cues as soon as new files land in a folder):
--                It updates the FRONT workspace, so keep the show's workspace in front.
--                1. Set runAsFolderAction to true.
--                2. Put these two lines at the very top, above the Settings:
--                     on adding folder items to theAttachedFolder after receiving theNewItems
--                     if application id "com.figure53.QLab.5" is running then
--                3. Put these two lines just above the HANDLERS section (not at the very end):
--                     end if
--                     end adding folder items to
--                4. Save it in ~/Library/Scripts/Folder Action Scripts/ (as a script, .scpt).
--                5. In Finder, right-click the media folder > Services > Folder Actions Setup...
--                   and attach the script. Guide: search "Mac Automation Scripting Guide watch folders".
-- Author:      Taylor Glad, 10/11/2022 (tidied 12/6/2026, fixes 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--false = ask "Selected or All?" when the script runs (normal use)
--true = don't ask: check every Audio and Video cue, and say "Folder Action" in the notes
--       (for using it as a watch folder, see Notes above)
set runAsFolderAction to false

--cues whose notes contain any of these are never updated (capital letters don't matter)
set skipPhrases to {"do not update", "don't update", "no update"}
--also catch "don't" typed with a curly apostrophe (character id 8217), which Mac apps often put in
set end of skipPhrases to "don" & (character id 8217) & "t update"

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 1. Choose which cues to check
	-- ------------------------------------------------------------

	if runAsFolderAction then
		set whichCues to "All"
		set scriptLabel to "Folder Action"
	else
		set whichCues to button returned of (display dialog "Update the selected cues, or every Audio and Video cue in the workspace?" with title "Update Cues to Newest File Version" with icon 1 buttons {"Cancel", "Selected", "All"} default button "All")
		set scriptLabel to "Update-" & whichCues
	end if --if this is running as a folder action

	if whichCues is "Selected" then
		set theCues to (selected as list)
	else
		--every Audio and Video cue in every cue list, including inside groups
		set audioCues to (cues whose q type is "Audio")
		set videoCues to (cues whose q type is "Video")
		set theCues to audioCues & videoCues
	end if --which cues to check

	-- ------------------------------------------------------------
	-- 2. Check each cue for a newer file
	-- ------------------------------------------------------------

	set filesUpdated to 0
	repeat with eachCue in theCues
		if q type of eachCue is in {"Audio", "Video"} then

			--skip cues whose notes say not to update them
			set cueNotes to notes of eachCue
			set skipThisCue to false
			repeat with eachPhrase in skipPhrases
				if cueNotes contains (contents of eachPhrase) then set skipThisCue to true
			end repeat --each skip phrase

			--find the cue's current file (missing files come back as missing value, so they're skipped)
			set currentPath to ""
			if not skipThisCue then
				set currentFile to file target of eachCue
				--(in a "try": a file deleted from disk can error here instead of reading as missing)
				if currentFile is not missing value then
					try
						set currentPath to POSIX path of (currentFile as alias)
					end try --reading the file's path
				end if --if the cue has a file
			end if --if the cue isn't marked to skip

			if currentPath is not "" then
				set {folderPath, currentName} to my splitPath(currentPath)
				set newestName to my newestVersionInFolder(folderPath, currentName)

				-- ------------------------------------------------------------
				-- 3. If there's a newer file, re-point the cue and note it
				-- ------------------------------------------------------------

				if newestName is not "" then
					set file target of eachCue to POSIX file (folderPath & newestName)
				end if --if there's a newer file

				--read it back: QLab's default name is the file name, so it shows whether the new file took
				if newestName is not "" and (q default name of eachCue) is newestName then
					set filesUpdated to filesUpdated + 1

					set updateLine to "Updated from " & currentName & " to " & newestName & " by QLab " & scriptLabel & " script on " & ((current date) as text)
					if cueNotes is "" then
						set notes of eachCue to updateLine
					else
						set notes of eachCue to cueNotes & linefeed & updateLine
					end if --if the notes were empty
				end if --if there's a newer file
			end if --if the cue has a file to check

		end if --if it's an Audio or Video cue
	end repeat --each cue

	-- ------------------------------------------------------------
	-- 4. Say how many were updated
	-- ------------------------------------------------------------

	if filesUpdated is 1 then
		display notification "1 file updated" with title "Update Cues to Newest File Version"
	else
		display notification (filesUpdated as text) & " files updated" with title "Update Cues to Newest File Version"
	end if --one or many

end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--looks in the folder for a newer version of the file, by "_v" version or by date
--returns the newer file's name, or "" if there's nothing newer
on newestVersionInFolder(folderPath, currentName)
	set {currentStem, theExtension} to my splitExtension(currentName)

	--work out which kind of name this is: "_v" version first, then date
	set currentVersion to my findVersion(currentStem)
	set currentDate to {}
	if currentVersion is {} then set currentDate to my findDate(currentStem)
	if currentVersion is {} and currentDate is {} then return ""

	--the parts of the name that must match: the text before and after the version/date
	if currentVersion is not {} then
		set {textBefore, textAfter} to {item 1 of currentVersion, item 2 of currentVersion}
	else
		set {textBefore, textAfter} to {item 1 of currentDate, item 2 of currentDate}
	end if --version or date

	--every visible file in the same folder
	tell application "System Events" to set folderFiles to name of every file of folder folderPath whose visible is true

	--the newest so far starts as the current file, so only something newer can win
	set newestName to ""
	if currentVersion is not {} then
		set bestNumber to item 3 of currentVersion
		set bestLetter to item 4 of currentVersion
	else
		set bestDate to item 3 of currentDate
	end if --version or date

	repeat with eachName in folderFiles
		set candidateName to contents of eachName

		--quick check first: same start, same end and extension (skips most files fast)
		if candidateName starts with textBefore and candidateName ends with (textAfter & theExtension) then
			set {candidateStem, candidateExtension} to my splitExtension(candidateName)

			if currentVersion is not {} then
				--version: higher number wins, then a later letter (v3b beats v3a beats v3)
				set candidateVersion to my findVersion(candidateStem)
				if candidateVersion is not {} then
					if item 1 of candidateVersion is textBefore and item 2 of candidateVersion is textAfter then
						set candidateNumber to item 3 of candidateVersion
						set candidateLetter to item 4 of candidateVersion
						if candidateNumber > bestNumber or (candidateNumber = bestNumber and candidateLetter > bestLetter) then
							set bestNumber to candidateNumber
							set bestLetter to candidateLetter
							set newestName to candidateName
						end if --if it's newer
					end if --if the rest of the name matches
				end if --if it has a version

			else
				--date: the 12 digits compared as text work like numbers, since they're all the same length
				set candidateDate to my findDate(candidateStem)
				if candidateDate is not {} then
					if item 1 of candidateDate is textBefore and item 2 of candidateDate is textAfter then
						if item 3 of candidateDate > bestDate then
							set bestDate to item 3 of candidateDate
							set newestName to candidateName
						end if --if it's newer
					end if --if the rest of the name matches
				end if --if it has a date
			end if --version or date

		end if --if the name could match
	end repeat --each file in the folder

	return newestName
end newestVersionInFolder


--finds the last "_v" version in a name (without its extension)
--  findVersion("Song_v3b_mix") -> {"Song", "_mix", 3, 2}   (text before, text after, number, letter: a=1, b=2...)
--  findVersion("Song_v003")    -> {"Song", "", 3, 0}       (0 = no letter)
--returns {} if there's no version
on findVersion(theStem)
	set found to {}
	set stemLength to length of theStem
	repeat with i from 1 to (stemLength - 2)
		if text i thru (i + 1) of theStem is "_v" then

			--read the digits after "_v"
			set j to i + 2
			set numberText to ""
			repeat while j <= stemLength
				if character j of theStem is not in "0123456789" then exit repeat
				set numberText to numberText & character j of theStem
				set j to j + 1
			end repeat --each digit

			if numberText is not "" then
				--an optional single lowercase letter (a to z are character ids 97 to 122)
				set letterValue to 0
				if j <= stemLength then
					set characterID to id of character j of theStem
					if characterID >= 97 and characterID <= 122 then
						set letterValue to characterID - 96
						set j to j + 1
					end if --if it's a lowercase letter
				end if --if there's anything after the digits

				--it has to be the end of the name, or be followed by "_" or a space
				set isVersion to false
				if j > stemLength then
					set isVersion to true
				else if character j of theStem is in {"_", " "} then
					set isVersion to true
				end if --what comes after the version

				if isVersion then
					set textBefore to ""
					if i > 1 then set textBefore to text 1 thru (i - 1) of theStem
					set textAfter to ""
					if j <= stemLength then set textAfter to text j thru -1 of theStem
					set found to {textBefore, textAfter, numberText as integer, letterValue}
				end if --if it's a real version
			end if --if there were digits after "_v"

		end if --if this is a "_v"
	end repeat --each position in the name
	return found
end findVersion


--finds the first 12-digit date and time (YYYY MM DD HH MM) in a name (without its extension)
--up to 2 of any other character can sit between the digits; 3 or more starts the search over
--if 12 digits are found but can't be a date (a number just before the date got pulled in, like
--the 3 in "Mix 3 2026-12-05-1430"), the search starts again one digit later
--  findDate("Song 2026-12-06-14-30") -> {"Song ", "", "202612061430"}   (text before, text after, digits)
--  findDate("Mix 3 2026-12-05-1430") -> {"Mix 3 ", "", "202612051430"}
--returns {} if there's no date
on findDate(theStem)
	set dateDigits to ""
	set runStart to 0
	set gapCount to 0
	set i to 1
	repeat while i <= (length of theStem)
		set thisCharacter to character i of theStem
		if thisCharacter is in "0123456789" then
			if dateDigits is "" then set runStart to i
			set dateDigits to dateDigits & thisCharacter
			set gapCount to 0

			if (length of dateDigits) is 12 then
				--check the numbers can be a date and time
				set theMonth to (text 5 thru 6 of dateDigits) as integer
				set theDay to (text 7 thru 8 of dateDigits) as integer
				set theHour to (text 9 thru 10 of dateDigits) as integer
				set theMinute to (text 11 thru 12 of dateDigits) as integer
				if theMonth < 1 or theMonth > 12 or theDay < 1 or theDay > 31 or theHour > 23 or theMinute > 59 then
					--not a real date: start again from the character after this run's first digit
					set i to runStart
					set dateDigits to ""
					set gapCount to 0
				else
					set textBefore to ""
					if runStart > 1 then set textBefore to text 1 thru (runStart - 1) of theStem
					set textAfter to ""
					if i < (length of theStem) then set textAfter to text (i + 1) thru -1 of theStem
					return {textBefore, textAfter, dateDigits}
				end if --if it can be a date
			end if --if all 12 digits are found
		else if dateDigits is not "" then
			--a gap between digits: more than 2 characters means this isn't a date, so start over
			set gapCount to gapCount + 1
			if gapCount > 2 then
				set dateDigits to ""
				set gapCount to 0
			end if --if the gap is too long
		end if --digit or not
		set i to i + 1
	end repeat --each character
	return {}
end findDate


--splits a file name into its name and its extension
--  splitExtension("Song_v3.wav") -> {"Song_v3", ".wav"}
on splitExtension(fileName)
	repeat with i from (length of fileName) to 2 by -1
		if character i of fileName is "." then return {text 1 thru (i - 1) of fileName, text i thru -1 of fileName}
	end repeat --each character from the end
	return {fileName, ""}
end splitExtension


--splits a POSIX path into its folder (ending in "/") and the file name
--  splitPath("/Media/Song_v3.wav") -> {"/Media/", "Song_v3.wav"}
on splitPath(posixPath)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to "/"
	set pathParts to text items of posixPath
	set fileName to last item of pathParts
	set folderPath to ((items 1 thru -2 of pathParts) as text) & "/"
	set AppleScript's text item delimiters to oldDelimiters
	return {folderPath, fileName}
end splitPath

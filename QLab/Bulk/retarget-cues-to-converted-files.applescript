-- Name:        Retarget Cues to Converted Files
-- Description: After you convert media files to another format, this re-points audio and video cues
--              at the converted files, so you don't have to change each file target by hand. For each
--              cue it looks for a file with the same name but a different extension (Song.wav ->
--              Song.aiff), or the same name with text added to it (Clip.mov -> Clip ProRes.mov).
--              Set up for QLab's favourite formats: AIFF for audio and ProRes for video.
-- Works with:  QLab 5
-- How to use:  Put the converted files in the same folder as the originals (or set convertedFolder
--              below), then run the script. Type the extension(s) you converted to. You get a list
--              of every change the script wants to make. Untick any you don't want, then click
--              Retarget. Nothing changes until you click Retarget.
-- Notes:       - Rows marked "(added text)" in the list are a best guess from the file name, so
--                look those over before clicking Retarget.
--              - If more than one file could be the match for a cue, the script leaves that cue
--                alone and tells you at the end.
--              - ProRes and H.264 movies are both ".mov", so for video the script also reads
--                each movie's codec (see videoCodecWanted below). A cue that's already on a
--                ProRes file is left alone, and only ProRes files are offered as replacements.
--              - Cues with no file target, or whose file is missing, are skipped.
--              - Only the file target changes. Names, levels, start/end times and slices stay.
--              - Capital letters don't matter (Song.WAV matches song.mp3).
-- Author:      Taylor Glad, started 2023-2024, finished 12/5/2026

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--which cues to check: "all" = every audio and video cue in the workspace,
--"selected" = only the audio and video cues that are selected
set cuesToCheck to "all"

--the extensions that show up already typed in the two dialogs, most wanted first, separated by commas
--the script uses the first extension it finds a file for
--(".aif" and ".aiff" are the same kind of file, so both are listed)
set defaultAudioExtensions to "aiff, aif"
set defaultVideoExtensions to "mov"

--the codec the converted VIDEO files must be in. The script reads each movie's codec name and checks
--that it has this text in it, so "ProRes" matches "Apple ProRes 422", "Apple ProRes 4444", and so on
--other examples: "ProRes 422 Proxy", "HAP", "H.264"
--"" = don't check the codec, just go by the file name and extension
set videoCodecWanted to "ProRes"

--where to look for the converted files
--"" = in the same folder as each cue's current file
--or a full folder path if the converted files are all in one other folder, e.g. "/Users/me/Show/Converted/"
set convertedFolder to ""

--true = also match files with text added before or after the original name (Song_converted.mp3, HAP Song.mov)
--false = only match files with exactly the same name and a different extension
set allowAddedText to true

-- ============================================================
-- SCRIPT
-- ============================================================

tell application id "com.figure53.QLab.5" to tell front workspace
	
	-- ------------------------------------------------------------
	-- 1. Make a list of the audio cues and a list of the video cues to check
	-- ------------------------------------------------------------
	
	if cuesToCheck is "selected" then
		--sort the selected cues into audio and video, and ignore everything else
		set audioCues to {}
		set videoCues to {}
		repeat with eachCue in (selected as list)
			if q type of eachCue is "Audio" then
				set end of audioCues to contents of eachCue
			else if q type of eachCue is "Video" then
				set end of videoCues to contents of eachCue
			end if --if the selected cue is audio or video
		end repeat --each selected cue
	else
		set audioCues to (cues whose q type is "Audio")
		set videoCues to (cues whose q type is "Video")
	end if --all cues or only the selected cues
	
	set audioCount to count of audioCues
	set mediaCues to audioCues & videoCues
	
	--stop if there's nothing to check
	if (count of mediaCues) is 0 then
		display dialog "There are no audio or video cues to check." with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if there are no audio or video cues
	
	--if a folder for the converted files is set, make sure it ends with "/" and that it exists
	if convertedFolder is not "" then
		if convertedFolder does not end with "/" then set convertedFolder to convertedFolder & "/"
		tell application "System Events" to set folderExists to (exists folder convertedFolder)
		if not folderExists then
			display dialog ("The convertedFolder setting points to a folder that doesn't exist:" & return & return & convertedFolder) with icon 2 buttons {"OK"} default button "OK"
			return
		end if --if the folder doesn't exist
	end if --if a folder for the converted files is set
	
	-- ------------------------------------------------------------
	-- 2. Ask which extensions to look for
	--    (only asks about audio if there are audio cues, and the same for video)
	--    Leaving a dialog blank skips that type of cue.
	-- ------------------------------------------------------------
	
	set audioExtensions to {}
	set videoExtensions to {}
	
	if audioCount > 0 then
		set typedText to text returned of (display dialog "Extension(s) to switch AUDIO cues to, most wanted first:" & return & "(leave blank to skip audio cues)" default answer defaultAudioExtensions with title "Retarget Cues to Converted Files")
		set audioExtensions to my cleanExtensionList(typedText)
	end if --if there are audio cues
	
	if (count of videoCues) > 0 then
		set typedText to text returned of (display dialog "Extension(s) to switch VIDEO cues to, most wanted first:" & return & "(leave blank to skip video cues)" default answer defaultVideoExtensions with title "Retarget Cues to Converted Files")
		set videoExtensions to my cleanExtensionList(typedText)
	end if --if there are video cues
	
	--stop if both were left blank
	if audioExtensions is {} and videoExtensions is {} then return
	
	-- ------------------------------------------------------------
	-- 3. Look for a converted file for each cue (nothing is changed yet)
	--    These three lists line up: row 1 of each is about the same cue.
	--      planCues  = the cue to change
	--      planPaths = the full path of the file it would change to
	--      planRows  = the line of text shown for it in the list in step 4
	-- ------------------------------------------------------------
	
	set planCues to {}
	set planPaths to {}
	set planRows to {}
	
	--cues the script couldn't do anything with, to report at the end
	set noMatchLabels to {} --no converted file found
	set severalMatchLabels to {} --more than one file could be the match
	set alreadyCount to 0 --cues already using a file with the wanted extension (and codec, for video)
	set noTargetCount to 0 --cues with no file target
	
	--the folder whose file names are in folderFileNames right now
	--(most cues share a folder, so this saves reading the same folder over and over)
	set listedFolder to ""
	set folderFileNames to {}
	
	repeat with i from 1 to (count of mediaCues)
		set thisCue to item i of mediaCues
		
		--the audio cues come first in mediaCues, so the cue's place in the list says which extensions to use
		--(the codec is only checked for video cues)
		if i <= audioCount then
			set extensionList to audioExtensions
			set codecWanted to ""
		else
			set extensionList to videoExtensions
			set codecWanted to videoCodecWanted
		end if --if this is an audio cue or a video cue
		
		set oldFile to file target of thisCue
		
		if extensionList is {} then
			--this type of cue was skipped in step 2
			
		else if oldFile is missing value then
			set noTargetCount to noTargetCount + 1
			
		else
			--what to call this cue in the dialogs: its number, or its name if it has no number
			set cueLabel to q number of thisCue
			if cueLabel is "" then set cueLabel to q display name of thisCue
			
			--split the current file's path into folder, name, and extension
			set oldPath to POSIX path of oldFile
			set {oldFolder, oldBaseName, oldExtension} to my splitPath(oldPath)
			
			if codecWanted is not "" and (my formatsOf(oldPath)) contains codecWanted then
				--the cue's movie is already in the wanted codec, so there's nothing to look for
				set {matchKind, matchName} to {"already", ""}
				
			else
				--decide which folder to look in
				if convertedFolder is "" then
					set searchFolder to oldFolder
				else
					set searchFolder to convertedFolder
				end if --same folder as the current file, or the folder from the settings
			
				--read the file names in that folder, unless we already have them
				if searchFolder is not listedFolder then
					set folderFileNames to my fileNamesIn(searchFolder)
					set listedFolder to searchFolder
				end if --if this is a different folder from the last cue's
			
				--look for the converted file
				set {matchKind, matchName} to my findMatch(oldBaseName, oldExtension, (searchFolder is oldFolder), extensionList, folderFileNames, allowAddedText, searchFolder, codecWanted)
			end if --if the cue's file is already in the wanted codec
			
			if matchKind is in {"exact", "added text"} then
				--found one: add it to the plan
				set end of planCues to thisCue
				set end of planPaths to (searchFolder & matchName)
				set rowText to ((count of planCues) as text) & ")   " & cueLabel & ":   " & oldBaseName & "." & oldExtension & "  ->  " & matchName
				if matchKind is "added text" then set rowText to rowText & "   (added text)"
				set end of planRows to rowText
			else if matchKind is "several" then
				set end of severalMatchLabels to cueLabel
			else if matchKind is "already" then
				set alreadyCount to alreadyCount + 1
			else
				set end of noMatchLabels to cueLabel
			end if --what the search found
		end if --if the cue is skipped, has no file target, or can be checked
	end repeat --each audio and video cue
	
	-- ------------------------------------------------------------
	-- 4. Show the planned changes and let the user untick any they don't want
	-- ------------------------------------------------------------
	
	set chosenRows to {}
	if (count of planRows) > 0 then
		set chosenRows to choose from list planRows with title "Retarget Cues to Converted Files" with prompt ("Found " & (count of planRows) & " cue(s) to retarget. Command-click to untick any you don't want changed.") default items planRows OK button name "Retarget" with multiple selections allowed
		
		--stop without changing anything if Cancel was pressed
		if chosenRows is false then return
	end if --if there's anything to retarget
	
	-- ------------------------------------------------------------
	-- 5. Retarget the cues that are still ticked
	-- ------------------------------------------------------------
	
	set retargetedCount to 0
	set failedLabels to {}
	
	repeat with i from 1 to (count of planRows)
		if (item i of planRows) is in chosenRows then
			set thisCue to item i of planCues
			set newPath to item i of planPaths
			
			--change the target, then read it back to check that QLab took it
			set retargetWorked to false
			try
				set file target of thisCue to my fileFromPath(newPath)
				--compare the end of the path (the file name), since macOS can report the same folder
				--two ways, like /tmp and /private/tmp
				set retargetWorked to ((POSIX path of (file target of thisCue)) ends with ("/" & my fileNameOf(newPath)))
			end try --changing the file target
			
			if retargetWorked then
				set retargetedCount to retargetedCount + 1
			else
				set end of failedLabels to (item i of planRows)
			end if --if QLab took the new file
		end if --if this row is still ticked
	end repeat --each planned change
	
	-- ------------------------------------------------------------
	-- 6. Report what happened
	-- ------------------------------------------------------------
	
	set reportText to "Retargeted " & retargetedCount & " cue(s)."
	
	if failedLabels is not {} then
		set reportText to reportText & return & return & "QLab wouldn't take the new file for:" & return & my joinLabels(failedLabels, return)
	end if --if any cues failed
	if noMatchLabels is not {} then
		set reportText to reportText & return & return & "No converted file found for " & (count of noMatchLabels) & " cue(s):" & return & my joinLabels(noMatchLabels, ", ")
	end if --if any cues had no match
	if severalMatchLabels is not {} then
		set reportText to reportText & return & return & "More than one possible file for " & (count of severalMatchLabels) & " cue(s), so they were left alone:" & return & my joinLabels(severalMatchLabels, ", ")
	end if --if any cues had several matches
	if alreadyCount > 0 then
		set reportText to reportText & return & return & alreadyCount & " cue(s) already use the wanted kind of file."
	end if --if any cues were already converted
	if noTargetCount > 0 then
		set reportText to reportText & return & return & noTargetCount & " cue(s) have no file target, or their file is missing, and were skipped."
	end if --if any cues had no file target
	
	display dialog reportText with title "Retarget Cues to Converted Files" buttons {"OK"} default button "OK"
	
end tell --QLab


-- ============================================================
-- HANDLERS (small jobs the script above calls with "my")
-- ============================================================

--turns typed text like "mp3, .M4A ,wav" into a clean list: {"mp3", "M4A", "wav"}
on cleanExtensionList(typedText)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to ","
	set typedPieces to text items of typedText
	set AppleScript's text item delimiters to oldDelimiters
	
	set cleanList to {}
	repeat with eachPiece in typedPieces
		set thisPiece to contents of eachPiece
		
		--take off spaces and dots from the front, and spaces from the back
		repeat while thisPiece starts with " " or thisPiece starts with "."
			if (length of thisPiece) is 1 then
				set thisPiece to ""
			else
				set thisPiece to text 2 thru -1 of thisPiece
			end if --if that was the only character left
		end repeat --while it starts with a space or a dot
		repeat while thisPiece ends with " "
			set thisPiece to text 1 thru -2 of thisPiece
		end repeat --while it ends with a space
		
		if thisPiece is not "" then set end of cleanList to thisPiece
	end repeat --each piece between the commas
	return cleanList
end cleanExtensionList


--splits "/Users/me/Media/My Song.wav" into {"/Users/me/Media/", "My Song", "wav"}
--a file with no extension gets "" as its extension
on splitPath(fullPath)
	set oldDelimiters to AppleScript's text item delimiters
	
	--everything after the last "/" is the file name, everything before it is the folder
	set AppleScript's text item delimiters to "/"
	set fileName to last text item of fullPath
	set folderPath to text 1 thru -((length of fileName) + 1) of fullPath
	
	--everything after the last "." in the file name is the extension
	set AppleScript's text item delimiters to "."
	set namePieces to text items of fileName
	if (count of namePieces) > 1 and (item 1 of namePieces) is not "" then
		set fileExtension to last item of namePieces
		set baseName to (items 1 thru -2 of namePieces) as text
	else
		set fileExtension to ""
		set baseName to fileName
	end if --if the file name has an extension
	
	set AppleScript's text item delimiters to oldDelimiters
	return {folderPath, baseName, fileExtension}
end splitPath


--returns the names of all the files in a folder (an empty list if the folder can't be read)
on fileNamesIn(folderPath)
	try
		--visible files only: drives formatted exFAT/FAT hold hidden "._" copies of every file,
		--which would otherwise look like extra matches
		tell application "System Events" to return name of every file of folder folderPath whose visible is true
	on error
		return {}
	end try --reading the folder
end fileNamesIn


--looks through a folder's file names for the converted version of one file
--  baseName          = the current file's name without its extension
--  currentExtension  = the current file's extension
--  isSameFolder      = true if the folder being searched is the one the current file is in
--  extensionList     = the wanted extensions, most wanted first
--  fileNames         = the names of the files in the folder being searched
--  allowAddedText    = the setting from the top of the script
--  searchFolder      = the path of the folder being searched
--  codecWanted       = the codec the file must be in ("" = any codec)
--returns two things: what it found, and the file's name ("" if there isn't one)
--  "exact"      = a file with the same name and a wanted extension
--  "added text" = a file whose name starts or ends with the same name, with a wanted extension
--  "several"    = more than one "added text" file, so there's no telling which is right
--  "already"    = nothing better was found, and the current file already has a wanted extension
--                 (only when no codec is being checked, since then the extension isn't enough to tell)
--  "none"       = nothing found
on findMatch(baseName, currentExtension, isSameFolder, extensionList, fileNames, allowAddedText, searchFolder, codecWanted)
	if baseName is "" then return {"none", ""}
	
	--if the cue's file already has a wanted extension (and no codec is being checked), it's already
	--converted: only an exact-name file with a MORE wanted extension should replace it, never a
	--file that just has the name in it (Song.aiff shouldn't become "Song 2.aiff")
	set alreadyWanted to (codecWanted is "" and currentExtension is in extensionList)
	
	--try the most wanted extension first, and only move on to the next one if nothing is found
	repeat with eachExtension in extensionList
		set thisExtension to contents of eachExtension
		set exactMatch to ""
		set addedTextMatches to {}
		
		repeat with eachName in fileNames
			set thisName to contents of eachName
			
			--only look at files with this extension
			if thisName ends with ("." & thisExtension) and (length of thisName) > ((length of thisExtension) + 1) then
				--the file's name without its extension
				set thisStem to text 1 thru -((length of thisExtension) + 2) of thisName
				
				--work out what kind of match the name is
				set nameKind to "no match"
				if thisStem is baseName then
					--same name: it's a match, unless it's the very file the cue is already using
					if not (isSameFolder and thisExtension is currentExtension) then set nameKind to "exact"
				else if allowAddedText and (thisStem starts with baseName or thisStem ends with baseName) then
					set nameKind to "added text"
				end if --if the name is the same, or the same with added text
				
				--if a codec is wanted, a file with the right name only counts if it's in that codec
				if nameKind is not "no match" and codecWanted is not "" then
					if formatsOf(searchFolder & thisName) does not contain codecWanted then set nameKind to "no match"
				end if --if the codec needs checking
				
				if nameKind is "exact" then
					set exactMatch to thisName
				else if nameKind is "added text" then
					set end of addedTextMatches to thisName
				end if --what kind of match it turned out to be
			end if --if the file has this extension
		end repeat --each file name in the folder
		
		--an exact name always wins over a name with added text
		if exactMatch is not "" then return {"exact", exactMatch}
		if not alreadyWanted then
			if (count of addedTextMatches) is 1 then return {"added text", item 1 of addedTextMatches}
			if (count of addedTextMatches) > 1 then return {"several", ""}
		end if --if the cue isn't already on a wanted extension
		
		--if the cue's file already has this extension, stop here
		--(otherwise a cue that's already on an mp3 would get switched back to a less wanted wav)
		--(skipped when a codec is being checked: the script already knows the cue's file isn't in that codec)
		if thisExtension is currentExtension and codecWanted is "" then return {"already", ""}
	end repeat --each wanted extension
	
	return {"none", ""}
end findMatch


--returns the format (codec) names of the tracks in a movie or sound file, as text like:
--  "Format: Linear PCM 'lpcm'" and "Format: Apple ProRes 422 'apcn'"
--returns "" if the file can't be read
--(avmediainfo is a tool that comes with macOS. Files of the same type identifier, like two .mov files,
--can still be in different codecs, and this is how to tell them apart.)
on formatsOf(fullPath)
	try
		return do shell script "/usr/bin/avmediainfo " & quoted form of fullPath & " | grep 'Format:'"
	on error
		return ""
	end try --reading the file's formats
end formatsOf


--turns a path like "/Users/me/Media/Song.mp3" into a file that QLab can use as a file target
--(kept as a handler so "POSIX file" runs outside the QLab tell block)
on fileFromPath(fullPath)
	return POSIX file fullPath
end fileFromPath


--the file name at the end of a path: "/Users/me/Media/Song.aiff" -> "Song.aiff"
on fileNameOf(fullPath)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to "/"
	set theName to last text item of fullPath
	set AppleScript's text item delimiters to oldDelimiters
	return theName
end fileNameOf


--joins a list of cue labels into one piece of text for a dialog
--only shows the first 25, so a long list doesn't make the dialog taller than the screen
on joinLabels(labelList, joinWith)
	set extraText to ""
	if (count of labelList) > 25 then
		set extraText to joinWith & "...and " & ((count of labelList) - 25) & " more"
		set labelList to items 1 thru 25 of labelList
	end if --if the list is too long to show
	
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to joinWith
	set joinedText to labelList as text
	set AppleScript's text item delimiters to oldDelimiters
	return joinedText & extraText
end joinLabels

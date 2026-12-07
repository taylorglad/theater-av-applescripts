-- Name:        Rivage Cues from I/O Sheet
-- Description: Reads a TSV exported from a show's I/O sheet and builds a collapsed group of Network cues
--              that program a Yamaha Rivage (channel / mix / matrix names, colours, icons and DCA
--              assignments) through QLab's "Yamaha Rivage" network patch, then starts the group.
-- Works with:  QLab 5 (Network cue with a patch of type "Yamaha Rivage")
-- How to use:  Make a Network patch of type "Yamaha Rivage" and name it as in Settings. Export the I/O
--              sheet as TSV: inputs have "Source" in column 2 of the header row (with Rivage Channel,
--              DCA, Chan Color, Icon columns), mixes have "Mix Name" (with a Mix column), matrices have
--              "Matrix Name" (with a Matrix column). Run the script and pick the file.
-- Notes:       - Names are cut to 8 characters.
--              - A row whose Icon cell is blank (or with no Icon column) gets an icon guessed from its
--                name: an exact Rivage icon name ("Snare", "Wedge") or a nickname from the Settings
--                ("HH" → Hi-Hat, "BGV" → Choir, "Podium" → Speech Mic…).
--              - A DCA assignment sends all 24 DCAs off, then the one on (25 cues per channel).
--                A DCA of "0" just turns them all off.
--              - Skips rows with a blank name. Skips, and lists at the end, rows whose channel/mix/
--                matrix number isn't a number (blank, "ST1"…) and rows with fewer cells than the header.
--              - Checks the patch before making anything, so a missing patch leaves no cues behind.
--              - Reads the file as UTF-8 (falls back to a plain read), so accented names come through.
--              - Written before the Console Programming Assistant app did this job directly over the
--                Rivage's network protocol; kept as the reference for that workflow.
-- Author:      Taylor Glad, written 2023–2024 (filed here 2026-11-03, tidied 12/7/2026)

-- ============================================================
-- SETTINGS (change these to fit your show)
-- ============================================================

--the name (case sensitive) of your Network patch whose type is "Yamaha Rivage"
--if several patches have this name, QLab uses the first (highest on the list)
set networkPatchName to "Rivage"

--the name of the group that holds the new cues
set groupName to "Rivage Cues"

--names longer than this many characters are cut short (the Rivage shows 8)
set maxNameLength to 8

--every icon the Rivage knows. A row named exactly like one of these (capitals don't matter)
--gets that icon when its Icon cell is blank
set rivageIconNames to {"Kick", "Snare", "Hi-Hat", "Tom Tom", "Floor Tom", "Cymbal", "Drum Kit", "Percussion", "Mallets"}
set rivageIconNames to rivageIconNames & {"E. Bass", "A. Guitar", "E. Guitar", "Bass Amp", "Guitar Amp", "A. Bass", "Direct Box"}
set rivageIconNames to rivageIconNames & {"Strings", "Trumpet", "Trombone", "Saxophone", "Flute", "Piano", "Organ", "Keyboard"}
set rivageIconNames to rivageIconNames & {"Male", "Female", "Choir", "Dynamic Mic", "Condenser Mic", "Instrument Mic", "Wireless Mic", "Headset", "Speech Mic"}
set rivageIconNames to rivageIconNames & {"FOH", "Speaker", "Subwoofer", "Wedge", "Video", "In-Ear", "Monitor", "Effector", "Media 1", "Media 2", "Media 3", "Mixer", "PC", "Processor"}
set rivageIconNames to rivageIconNames & {"Audience", "Arrow Left", "Arrow Right", "Exclamation", "Smile", "Money", "Star 1", "Star 2", "Blank"}

--nicknames: each line is {the Rivage icon, {names on the I/O sheet that get it}}
--add a line, or a name to a line, for the names your sheets use (capitals don't matter)
set iconNicknames to {}
set end of iconNicknames to {"Kick", {"Kick In", "Kick Out", "Kik", "BD"}}
set end of iconNicknames to {"Snare", {"Snare Top", "Snare Btm", "Snare Bottom", "Snr", "Snr Top", "Snr Btm", "SD"}}
set end of iconNicknames to {"Hi-Hat", {"HiHat", "HH"}}
set end of iconNicknames to {"Tom Tom", {"Tom", "Tom1", "Tom 1", "Tom2", "Tom 2", "Rack Tom", "Rack"}}
set end of iconNicknames to {"Floor Tom", {"Floor", "Tom3", "Tom 3"}}
set end of iconNicknames to {"Cymbal", {"Crash", "Ride"}}
set end of iconNicknames to {"Drum Kit", {"OH", "OH L", "OH R"}}
set end of iconNicknames to {"E. Bass", {"Bass", "Bass DI"}}
set end of iconNicknames to {"A. Guitar", {"Acoustic", "Ac Gtr"}}
set end of iconNicknames to {"E. Guitar", {"Electric", "Gtr", "Guitar"}}
set end of iconNicknames to {"Strings", {"Violin", "Fiddle", "Viola", "Cello", "Mandolin"}}
set end of iconNicknames to {"Trumpet", {"Trump", "Tpt"}}
set end of iconNicknames to {"Trombone", {"Bone", "Tbn"}}
set end of iconNicknames to {"Saxophone", {"Sax", "Alto Sax", "Tenor Sax", "Bari Sax", "Bari"}}
set end of iconNicknames to {"Flute", {"Piccolo", "Clarinet", "Oboe", "Bassoon", "Woodwind"}}
set end of iconNicknames to {"Piano", {"Piano L", "Piano H", "Pno"}}
set end of iconNicknames to {"Keyboard", {"Keys", "KeysL", "Keys L", "KeysR", "Keys R", "Synth"}}
set end of iconNicknames to {"Male", {"Men"}}
set end of iconNicknames to {"Female", {"Women"}}
set end of iconNicknames to {"Choir", {"BGV"}}
set end of iconNicknames to {"Headset", {"DPA Headset"}}
set end of iconNicknames to {"Speech Mic", {"Podium", "Podium BU"}}
set end of iconNicknames to {"PC", {"QLab", "ClickFX"}}
set end of iconNicknames to {"Audience", {"Crowd", "CrowdL", "Crowd L", "CrowdR", "Crowd R"}}
set end of iconNicknames to {"Star 1", {"Solo", "Solo1", "Solo 1", "Solo2", "Solo 2", "Solo3", "Solo 3", "Solo4", "Solo 4"}}

--Rivage colour names, for the Chan Color column:
--"Blue","Orange","Yellow","Purple","Sky blue","Pink","Green","Light green","White","Off"

-- ============================================================
-- SCRIPT
-- ============================================================

-- ------------------------------------------------------------
-- 1. Read the TSV file and split it into rows of cells
-- ------------------------------------------------------------

set theFile to choose file of type "tsv" with prompt "Please select your exported TSV I/O sheet"

--read as UTF-8 so accented names come through; a file that isn't UTF-8 gets a plain read
set utf8Type to run script ((character id 171) & "class utf8" & (character id 187))
try
	set fileText to read theFile as utf8Type
on error
	set fileText to read theFile
end try --reading the file

--drop the invisible "byte order mark" some spreadsheet apps put at the very start
if (count of fileText) > 1 then
	if (id of character 1 of fileText) is 65279 then set fileText to text 2 thru -1 of fileText
end if --if the file has text

--each row becomes a list of its cells (the delimiters are put back inside the handler)
set allRows to my splitIntoRows(fileText)
set headerRow to item 1 of allRows

-- ------------------------------------------------------------
-- 2. Work out what kind of sheet this is, and find its columns
-- ------------------------------------------------------------

--column 2 of the header row says whether this is inputs, mixes or matrices
set sheetType to ""
if (count of headerRow) >= 2 then set sheetType to item 2 of headerRow
if sheetType is "Source" then
	set nameHeader to "Source"
	set numberHeader to "Rivage Channel"
	set channelType to "Input Channel"
else if sheetType is "Mix Name" then
	set nameHeader to "Mix Name"
	set numberHeader to "Mix"
	set channelType to "Mix Bus"
else if sheetType is "Matrix Name" then
	set nameHeader to "Matrix Name"
	set numberHeader to "Matrix"
	set channelType to "Matrix Bus"
else
	display dialog "This doesn't look like an I/O sheet: column 2 of the first row should say \"Source\", \"Mix Name\" or \"Matrix Name\"." with title "Rivage Cues" with icon 2 buttons {"OK"} default button "OK"
	return
end if --what kind of sheet this is

--find which column holds each kind of information (0 = the sheet doesn't have it)
set nameColumn to 0
set numberColumn to 0
set dcaColumn to 0
set colorColumn to 0
set iconColumn to 0
repeat with eachColumn from 1 to (count of headerRow)
	set headerText to item eachColumn of headerRow
	if headerText is nameHeader then
		set nameColumn to eachColumn
	else if headerText is numberHeader then
		set numberColumn to eachColumn
	else if headerText is "DCA" then
		set dcaColumn to eachColumn
	else if headerText is "Chan Color" then
		set colorColumn to eachColumn
	else if headerText is "Icon" then
		set iconColumn to eachColumn
	end if --which header this is
end repeat --each column in the header row

--without channel numbers there's nothing to program
if numberColumn is 0 then
	display dialog "This sheet has no \"" & numberHeader & "\" column, so there's nothing to program." with title "Rivage Cues" with icon 2 buttons {"OK"} default button "OK"
	return
end if --if there's no number column

tell application id "com.figure53.QLab.5" to tell front workspace

	-- ------------------------------------------------------------
	-- 3. Check the network patch before making anything
	-- ------------------------------------------------------------

	--QLab gives no error for a patch that doesn't exist; the name just doesn't stick.
	--so try it on a test cue, then delete the test cue either way
	make type "network"
	set testCue to last item of (selected as list)
	set network patch name of testCue to networkPatchName
	set patchNow to network patch name of testCue
	delete cue id (uniqueID of testCue) of parent of testCue
	if patchNow is not networkPatchName then
		display dialog "Please create a Network patch of type \"Yamaha Rivage\" and name it: " & networkPatchName with title "Rivage Cues" with icon 2 buttons {"OK"} default button "OK"
		return
	end if --if the patch wasn't found

	-- ------------------------------------------------------------
	-- 4. Make the group that holds the new cues
	-- ------------------------------------------------------------

	make type "group"
	set groupCue to last item of (selected as list)
	set mode of groupCue to start_first_and_enter
	set q name of groupCue to groupName
	set q number of groupCue to ""
	collapse groupCue

	-- ------------------------------------------------------------
	-- 5. Make the cues for each row: name, DCAs, colour, icon
	-- ------------------------------------------------------------

	set madeCount to 0
	set skippedRows to {}
	repeat with rowNumber from 2 to (count of allRows)
		set rowCells to item rowNumber of allRows

		if (count of rowCells) is 0 then
			--an empty line (it splits into no cells at all): skip it quietly

		else if (count of rowCells) < (count of headerRow) then
			--a row with its last cells missing would error when we read them
			set end of skippedRows to "Row " & rowNumber & ": fewer cells than the header row"

		else if item nameColumn of rowCells is not "" then
			set sourceName to item nameColumn of rowCells

			--read the channel number once; a blank or "ST1" can't be sent, so skip the row
			set channelNumber to ""
			try
				set channelValue to (item numberColumn of rowCells) as integer
				if channelValue > 0 then set channelNumber to channelValue as text
			end try --reading the channel number

			if channelNumber is "" then
				set end of skippedRows to "Row " & rowNumber & " (" & sourceName & "): the " & numberHeader & " cell isn't a number"
			else
				--name, cut to the length the Rivage shows, in quotes
				set shortName to sourceName
				if (count of sourceName) > maxNameLength then set shortName to text 1 thru maxNameLength of sourceName
				my addRivageCue(groupCue, networkPatchName, {channelType, channelNumber, "Label", "Name", "\"" & shortName & "\""})

				--DCA: turn all 24 off, then the sheet's one on ("0" means no DCA)
				if dcaColumn > 0 then
					set dcaCell to item dcaColumn of rowCells
					if dcaCell is not "" then
						repeat with eachDCA from 1 to 24
							my addRivageCue(groupCue, networkPatchName, {channelType, channelNumber, "DCA Assign", (eachDCA as text), "Off"})
						end repeat --each DCA
						if dcaCell is not "0" then
							my addRivageCue(groupCue, networkPatchName, {channelType, channelNumber, "DCA Assign", dcaCell, "On"})
						end if --if the DCA isn't "0"
					end if --if the DCA cell has something in it
				end if --if the sheet has a DCA column

				--colour, straight from the sheet
				if colorColumn > 0 then
					set colorCell to item colorColumn of rowCells
					if colorCell is not "" then
						my addRivageCue(groupCue, networkPatchName, {channelType, channelNumber, "Label", "Color", colorCell})
					end if --if the colour cell has something in it
				end if --if the sheet has a colour column

				--icon: from the sheet, or guessed from the name if the cell is blank
				set iconName to ""
				if iconColumn > 0 then set iconName to item iconColumn of rowCells
				if iconName is "" then set iconName to my iconForName(sourceName, rivageIconNames, iconNicknames)
				if iconName is not "" then
					my addRivageCue(groupCue, networkPatchName, {channelType, channelNumber, "Label", "Icon", iconName})
				end if --if there's an icon

				set madeCount to madeCount + 1
			end if --if the channel number is a number
		end if --what kind of row this is
	end repeat --each row of the sheet

	-- ------------------------------------------------------------
	-- 6. Clean up or start the group, and report skipped rows
	-- ------------------------------------------------------------

	--if no row made any cues, don't leave an empty group behind
	if madeCount is 0 then
		delete cue id (uniqueID of groupCue) of parent of groupCue
	else
		start groupCue
	end if --if any cues were made

end tell --QLab

--list the rows that were skipped (the first 20, so the dialog fits on screen)
if (count of skippedRows) > 0 or madeCount is 0 then
	set reportText to "Made cues for " & madeCount & " rows."
	if (count of skippedRows) > 0 then set reportText to reportText & return & return & "Skipped " & (count of skippedRows) & " rows:"
	repeat with i from 1 to (count of skippedRows)
		if i > 20 then
			set reportText to reportText & return & "...and " & ((count of skippedRows) - 20) & " more"
			exit repeat
		end if --if the list is getting long
		set reportText to reportText & return & item i of skippedRows
	end repeat --each skipped row
	display dialog reportText with title "Rivage Cues" with icon 2 buttons {"OK"} default button "OK"
end if --if anything was skipped


-- ============================================================
-- HANDLERS
-- ============================================================

--splits the file into a list of rows, each a list of its cells (split at tabs)
on splitIntoRows(fileText)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to tab
	set allRows to {}
	repeat with eachLine in (paragraphs of fileText)
		set end of allRows to text items of (contents of eachLine)
	end repeat --each line of the file
	set AppleScript's text item delimiters to oldDelimiters
	return allRows
end splitIntoRows

--makes one Network cue on the Rivage patch with these values and moves it to the end of the group
on addRivageCue(groupCue, patchName, valueList)
	tell application id "com.figure53.QLab.5" to tell front workspace
		make type "network"
		set newCue to last item of (selected as list)
		set network patch name of newCue to patchName
		set parameter values of newCue to valueList
		set pre wait of newCue to 0.01
		set continue mode of newCue to auto_follow
		set q number of newCue to ""
		move cue id (uniqueID of newCue) of parent of newCue to end of groupCue
	end tell --QLab
end addRivageCue

--gives the Rivage icon for a name: an exact icon name first, then the nicknames; "" if none match
on iconForName(sourceName, rivageIconNames, iconNicknames)
	repeat with eachIcon in rivageIconNames
		if (contents of eachIcon) is sourceName then return (contents of eachIcon)
	end repeat --each Rivage icon name
	repeat with eachPair in iconNicknames
		if (item 2 of eachPair) contains sourceName then return (item 1 of eachPair)
	end repeat --each nickname line
	return ""
end iconForName

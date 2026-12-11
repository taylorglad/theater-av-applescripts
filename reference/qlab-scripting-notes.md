# QLab scripting notes

Working knowledge for writing new scripts in this repo: patterns that are known to work,
and traps that have broken scripts before. Read this before writing a new script.

Each note says where it comes from, so it can be checked:
- **(tested)**: run against QLab 5 and confirmed.
- **(script name)**: used in a working script in this repo.
- **(snippet name)**: from an example in [`snippets/`](snippets/).

When something here turns out to be wrong, fix or delete the note. Don't leave it.

---

## Finding cues

- **`cues of current cue list` is top level only.** It skips everything inside groups. (tested:
  76 top-level cues in a list that really has 141.) To get every cue in a list, walk into groups:
  ```applescript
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
  ```
  (select-cues-with-same-file-type)
- **`cues whose q type is "Audio"` on the workspace finds every audio cue in every cue list**,
  groups included. (tested, retarget-cues-to-converted-files)
- **`q type` names:** `"Audio"`, `"Video"`, `"Group"`, `"Memo"`, `"Network"`, `"Start"`, `"Fade"`,
  `"Light"`, `"MIDI"`: the type name as QLab shows it. (snap-cues-to-slice-markers)
- **`active cues`** is every cue running *or paused*. That includes the cues playing inside a
  group, and the Script cue running the script, so don't assume the first one is the group you
  want: check `q type` and `mode`. (memo-at-group-time, drop-memo-in-running-timeline)
- **Selection:** `(selected as list)` gives the selected cues; `{}` when nothing is selected.
  `set selected to someList` selects them. (select-cues-with-same-file-type)
- **Find a cue by number:** `cue "12"` errors if there isn't one, so wrap it in `try`.
  (batch-cue-generator)
- **A cue list by name:** `last cue list whose q name is "Name"`. (batch-cue-generator)
- **Labelling a cue in a dialog:** use `q number`, and fall back to `q display name` when the
  number is `""`. (retarget-cues-to-converted-files)
- **Keep a cue in a list with `contents of eachCue`**, not `eachCue`. Inside
  `repeat with eachCue in ...`, `eachCue` is only a pointer into the list being looped over.
  (snap-cues-to-slice-markers)

## Making and moving cues

- **`make type "Memo"` puts the new cue below the selection and selects it.** It doesn't return
  the cue. Grab it with `set newCue to last item of (selected as list)`.
  (batch-cue-generator, drop-memo-in-running-timeline)
- **Making a cue moves the selection and can move the playhead.** In a hotkey script, save
  `selected as list` and `playhead of current cue list` first and put them back afterwards. Put
  the playhead back inside `try`. (drop-memo-in-running-timeline)
- **`front workspace` isn't always the show.** With a scratch workspace or a collaborator window
  open, the front one can be the wrong workspace. A hotkey script that acts on something playing
  can search instead: `repeat with eachWorkspace in (workspaces as list)` / `tell (contents of
  eachWorkspace)` / check `active cues`, and remember the workspace where it found the cue. Tested
  with the show in front and the group playing in another workspace. (drop-memo-in-running-timeline,
  2026-12-10)
- **Wrap a hotkey script in `try ... on error errorMessage number errorNumber` and show the error.**
  A Script cue that errors just stops: it flashes in Active Cues and nothing happens, so the user
  can't tell what went wrong. (drop-memo-in-running-timeline, 2026-12-10)
- **A Script cue's hotkey still reaches the part of QLab that has focus.** With an audio cue's
  Time & Loops tab open, a Control-M hotkey ran the script AND added a slice marker, so
  snap-cues-to-slice-markers ended up with one marker too many. Pick hotkeys that QLab doesn't
  also use. (reported by the author, 2026-12-07; other keys not checked yet)
- **Delete, move and insert go through the cue's parent.** QLab won't move, insert or remove a
  cue referenced straight from the workspace (`cue "4"` of `front workspace`). Address it through
  its group or cue list:
  ```applescript
  tell parent of cue "4"
  	delete cue "4"
  end tell --the cue's group or cue list
  ```
  (delete-cue)
- **Moving a cue into a group:**
  `move cue id (uniqueID of theCue) of parent of theCue to end of groupCue`.
  (drop-memo-in-running-timeline, batch-cue-generator)
- **A new group:** `make type "group"`, then set its `mode`, for example `start_first_and_enter`
  or `timeline`. Use `collapse groupCue` to fold it. To make a second group *after* the first
  one rather than inside it, select the first group before making the second.
  (batch-cue-generator)
- **A new cue list:** `make type "cue list"`, then
  `set current cue list to (last cue list whose q name is ...)`. (batch-cue-generator)
- **Blank out the auto number** with `set q number of theCue to ""`, so a header or helper cue
  doesn't take a number meant for a real cue. (batch-cue-generator)

## Files and file targets

- **`file target`, not `target`.** `file target of aCue` gives a file reference, or
  `missing value` if the cue has no file. Always check for `missing value` first. (tested)
- **File target to path:** `POSIX path of (file target of aCue)` gives
  `/Users/.../Song.wav`. (tested)
- **Path to file target:** `set file target of aCue to POSIX file "/full/path/Song.mp3"`.
  To check that QLab took it, read it back and compare the POSIX path, or compare
  `q default name` with the file name. (retarget-cues-to-converted-files, batch-cue-generator)
- **`broken of aCue`** says whether a cue is broken, for example because its file is missing. It
  is read-only. (QLab dictionary)
- **Does a file or folder exist?**
  `tell application "System Events" to exists file "/full/path"` (or `folder`). (batch-cue-generator)
- **File names in a folder:**
  `tell application "System Events" to name of every file of folder "/path/"`. Read each folder
  once and reuse the list rather than checking file by file. (retarget-cues-to-converted-files)
- **Splitting a path into folder, name and extension:** use text item delimiters `"/"` then
  `"."`. Names can contain dots (`my.song.v2.wav`), so take the *last* dot. See `splitPath` in
  retarget-cues-to-converted-files. (tested)

## File types and codecs

- **File type (UTI):**
  `tell application "System Events" to type identifier of (fileRef as alias)`. This fails if the
  file is missing, so wrap it in `try`. Examples (tested):
  `com.microsoft.waveform-audio` (WAV), `public.mp3`, `com.apple.quicktime-movie` (.mov).
  `.aif` and `.aiff` share a type.
- **The type can't tell codecs apart.** A ProRes `.mov` and an H.264 or HEVC `.mov` are both
  `com.apple.quicktime-movie`. (tested)
- **Use `avmediainfo` to read the codec.** It comes with macOS and lists each track's
  `Format:`, for example `Apple ProRes 422 'apcn'`, `HEVC 'hvc1'`, `Linear PCM 'lpcm'` or
  `MPEG Layer 3 '.mp3'`. It takes about 0.05 s per file. (tested) The codec of the first video
  track:
  ```applescript
  do shell script "/usr/bin/avmediainfo " & quoted form of fullPath & " | awk '/^Track [0-9]+: Video/ {inVideo=1} inVideo && /Format:/ {sub(/.*Format: /, \"\"); print; exit}'"
  ```
  This gives `""` for audio-only files. (select-cues-with-same-file-type)
- **Spotlight's codec field (`kMDItemCodecs`) was empty** for every file tried, so don't rely on
  it. (tested)
- **`avconvert` (built in) can make test media**, for example a ProRes file:
  `avconvert --preset PresetAppleProRes422LPCM --source in.mov --output out.mov`. (tested)

## Cue properties that need care

- **Slice markers** are a list of records `{time:..., playCount:...}`, where a `playCount` of
  `-1` means loop forever. Build the records **inside** the QLab `tell`, or QLab won't recognise
  `time` and `playCount`. (batch-cue-generator)
- **When a script records "now", read the clock first.** Media keeps playing while the script
  checks the selection and searches for cues, so every call before reading `action elapsed` makes
  the recorded time late. Read it in the first lines (in a `try`), and do the checks afterwards.
  (fire-cue-and-record-time, 2026-12-06)
- **Timing:** `pre wait`, `start time`, `end time`, `rate`, and `action elapsed`. Use
  `action elapsed` for how far into a playing group you are. A slice at file time X appears on a
  Timeline at `preWait + (X - startTime) / rate`. (snap-cues-to-slice-markers,
  drop-memo-in-running-timeline)
- **Group mode:** `mode of groupCue is timeline`. Comparing it like this also catches a cue whose
  "parent" is the cue list rather than a group. (snap-cues-to-slice-markers)
- **Patches:** set `network patch name`, `midi patch name` or `audio output patch name` (or
  `... number`), then read it back. If the patch doesn't exist the value just doesn't stick;
  there's no error. Compare numbers `as text`. (batch-cue-generator, rivage-cues-from-io-sheet)
- **Network cue values:** `set parameter values of theCue to {...}`. `continue mode` takes
  `auto_follow`, `auto_continue` or `do_not_continue`. (rivage-cues-from-io-sheet)
- **Eos (ETC Eos family patch), fire a cue:**
  `set parameter values of theCue to {"Cues", "No", "Run cue", "20"}`. The cue number is text and
  can be `"20.5"` or `"2/20"`. (make-eos-cues-with-notes, from the author's working Eos script)
- **Eos, fire a cue in a specific cue list** (what the author's LQ cues use):
  `set parameter values of theCue to {"cue", "no", "fireInList", "1", "40"}` fires cue 40 in list 1.
  The address is then `/eos/cue/1/40/fire`. Proven on 27 cues in the author's show
  (repair-eos-cues-from-names, 2026-12-06). make-eos-cues-with-notes uses it too.
- **Reading an Eos cue back:** QLab reports that message as `{"cue", "no", "fire", "20"}`, and
  a fire-in-a-cue-list cue as `{"cue", "no", "fireInList", "1", "1700"}` (list 1, cue 1700). The
  Eos cue number is always the **last** item.
- **`q default name` shows the address a Network cue will really send**, for example
  `2 · Eos - /eos/cue/1/430/fire`. A missing number shows up as `{cueNumber}`, so it's a quick
  way to check a cue from Terminal. (tested on LQ430 and LQ435, 2026-12-06)
- **Don't trust the Eos cue number in the message.** Switching a patch between "Eos family" and
  "Eos family legacy" left 31 of 33 LQ cues in the author's show with that last item empty
  (`missing value`), and some cues are unpatched (`network patch name` is `"none"`). The cue
  name ("LQ1700 - Lyrics start") is the reliable source. Read the number after "LQ", write it into
  the last item of the list, and set the whole list back. (change-eos-cue-number, tested read-only
  on the author's show 2026-12-06)
- **`custom string` reads `"status:error"` on Network cues that don't use a custom message**
  (Eos, OSCulator and QLab patch messages). Only custom-OSC cues hold their message there. Check for
  that before changing or writing it back. (read-only tested on 2342 + 263 Network cues, 2026-12-06,
  find-replace-in-osc-messages)
- **`flagged`** can be read and set, and is handy for marking cues a script couldn't handle.
  (batch-cue-generator)
- **Level matrix:** `setLevel theCue row r column c db x` and `getLevel theCue row r column c`.
  Row 0 is the cue's main/output levels. Row 1 is the file's first (left or mono) channel and
  row 2 its second (right). Column 0 is the main level, and columns 1 and up are the outputs.
  A crosspoint that's off reads back as the workspace's minimum level (`-60.0` in the author's
  workspaces), so anything at or below that counts as off. (route-audio-by-file-name, read-only
  tested 2026-12-06)
- **`audio input channels` is 0 when the file is missing or not loaded.** Several cues with real
  file names in the author's workspaces read 0. Check for `< 1` before treating a cue as mono or
  stereo. (route-audio-by-file-name, tested 2026-12-06)
- **Telling a playing cue from one that's waiting or paused** (tested on playing cues in a test
  workspace, 2026-12-06, nudge-playing-cues-by-color):
  - `active cues` includes cues counting down their pre-wait and paused cues.
  - `running` is true during the pre-wait and false while paused.
  - `action elapsed` stays 0 during the pre-wait, so `> 0` means the cue's media has started.
  - `percent pre wait elapsed` is a fraction (0.08 = 8%), not a percent. It goes back to 0 once the
    pre-wait is done, so "running and percent pre wait elapsed is 0" also works.
  - **`pre wait elapsed` goes back to 0 too.** So `pre wait elapsed < pre wait` is NOT a test for
    "still waiting": a cue that had a pre-wait looks brand new forever. This made Omega 13 panic a
    song that had been playing 20 s. Use `action elapsed is 0` instead. (tested 2026-12-07)
  - A paused cue keeps its `action elapsed` (where it paused), so check `running` before using it.
- **`q color` comes back in lowercase** ("red", "skyBlue", "seafoamGreen"), and `is` ignores
  capitals, so `q color of c is "Red"` still matches. (tested 2026-12-06)
- **A Start cue's pre-wait and its target's pre-wait add up.** Starting a Start cue (pre-wait 2)
  that targets a cue with pre-wait 2 played the target at 4 s. (tested 2026-12-07,
  start-cues-take-target-prewait)
- **`start`, `stop` and `pause` take one cue, not a list.** `stop testCues` fails with -1700, so
  loop and stop each one. (tested 2026-12-06)
- **`file target` is `missing value` when the file is missing**, so check
  `if currentFile is not missing value` before `POSIX path of (currentFile as alias)`. Two lists
  from `cues whose` can be joined with `&`. (update-cues-to-newest-file-version, read-only tested
  2026-12-06)
- **QLab follows a file that's moved while the workspace is open.** A test file was moved to
  another folder and the cue's `file target` read back from the new folder, not as missing. So
  "missing file" tests need a cue that never had a file, or a file that's really gone.
  (tested 2026-12-06)
- **Listing a folder:** `tell application "System Events" to set names to name of every file of
  folder "/posix/path/" whose visible is true`. It takes a POSIX path and skips hidden files.
  (tested 2026-12-06)
- **`q default name` of an Audio/Video cue is its file name** ("Song_base.wav"), even after the cue
  has been renamed, so it's the right thing to match file-name patterns against.
  (route-audio-by-file-name)

## AppleScript traps

- **Every group's `class` is "cue list"**, groups and real cue lists alike. To walk up through
  `parent of` until the cue list, check `q type of x is not "Cue List"` ("Group" for groups).
  (tested 2026-12-07, fire-cue-and-record-time)
- **Group modes** are `timeline`, `playlist`, `start_first`, `start_first_and_enter` (and
  `cue_list`). There's no `start_and_enter`. (installed dictionary, 2026-12-07)
- **Adding a decimal step over and over drifts:** 1 + 0.1 ten times is 2.0000000000000004, so a
  `repeat while n <= 2` range loses its last step. Count steps (`from + step * increment`) and
  compare with a tiny allowance. (make-eos-cues-with-notes, tested 2026-12-07)
- **`as text` writes big decimals in scientific notation:** 10100.5 becomes "1.01005E+4". Build
  cue-number text from the whole part and the decimal part (see `numberAsText` in
  repair-eos-cues-from-names). (tested 2026-12-07)
- **A plain OSC patch keeps only the first item of `parameter values`.** Writing an Eos-style list
  to a cue on an OSC patch reads back as `{"cue"}`, so Eos message tests need a real Eos patch.
  (tested 2026-12-07)
- **Copy list properties into a variable before looping over them.** `slice markers` (and other
  properties that give a list of records, like `parameter values`) can't be looped over directly.
  `repeat with eachSlice in (slice markers of sliceCue)` fails with "Can't make item 1 of slice
  markers ... into type specifier". Use `set allSlices to slice markers of sliceCue`, then
  `repeat with eachSlice in allSlices`. Elements like `cues of groupCue` loop fine. (tested
  2026-12-06; this broke snap-cues-to-slice-markers)
- **Give a variable a starting value before an `if / else if` chain that sets it.** If no branch
  matches, the variable is either undefined (the script stops silently) or still holds the last
  row's value (wrong data). Set it to `""` first, then check `if theIcon is not ""` before using it.
  (rivage-cues-from-io-sheet, 2026-12-06)
- **Put the text item delimiters back on every way out,** including each early `return` and
  each error handler, not just at the end. Otherwise every later script in that QLab session
  splits text wrongly. (rivage-cues-from-io-sheet)
- **Splitting with text item delimiters ignores capital letters.** Find-and-replacing `NAME` also
  hits `name`. Wrap the split in `considering case ... end considering` when case matters.
  (companion-pages-from-spreadsheet, tested 2026-12-06)
- **Inside a QLab tell, `length of (notes of c)` is sent to QLab and fails** (-1700). Read the
  property into a variable first (`set cueNotes to notes of c`), then use `length of cueNotes`.
  (tested 2026-12-06)
- **`before` and `after` are AppleScript words** (as in `make ... at after cue`), so don't use them
  as variable names. Use `textBefore` and `textAfter`.
- **`contains`, `is` and `starts with` ignore capital letters too.** `"Song_BASE.wav" contains "_base"`
  is true, so there's no need to lowercase text before comparing it. (route-audio-by-file-name,
  tested 2026-12-06)
- **Some QLab property names compile to the wrong code.** `text`, `type` and `smpte format`
  clash with AppleScript's own words or appear in several QLab classes. `text of` a Text cue was
  tested and works (2026-12-06). `type` and `smpte format` on Timecode cues are not yet tested.
  To check one, read the property from a real cue: if QLab answers, it understands it.
  (batch-cue-generator)
- **Errors inside a QLab Script cue are silent.** The script just stops, with no message. If a
  script "starts but nothing happens", suspect an error. Run its steps with `osascript` from
  Terminal to see the actual message. (snap-cues-to-slice-markers, 2026-12-06)
- **Save a `whose` search in a variable before looping over it.**
  `repeat with g in (cues whose q type is "Group")` makes QLab redo the whole search on every
  pass, which took minutes in a big workspace. Use `set groupList to (cues whose q type is "Group")`,
  then `repeat with g in groupList`. A `first cue whose q display name is ...` across a big
  workspace was also too slow; look cues up by `uniqueID` (`cue id "..."`) when you can. (tested 2026-12-06)
- **Non-ASCII characters in code can break the paste into QLab.** Pasting Snap Cues to Slice
  Markers into a Script cue gave "Expected end of line but found unknown token": the `¬`
  line continuations came through garbled. The file itself compiled fine. Use the ASCII forms
  listed in CLAUDE.md. A garbled `¬` gives exactly that error. (tested with osacompile, 2026-12-06)
  `tools/check-scripts.sh` finds any of these in the code.
- **Reading and writing UTF-8 without typing `«class utf8»`:**
  ```applescript
  set utf8Type to run script ((character id 171) & "class utf8" & (character id 187))
  set fileContents to read theFile as utf8Type
  write newText to openFile as utf8Type
  ```
  This gives the same bytes as `«class utf8»`. A file that isn't UTF-8 still errors the same way,
  so a `try` with a plain `read` fallback still works. (tested, batch-cue-generator,
  companion-pages-from-spreadsheet)
- **`note` can't be a variable name**, even outside any `tell`: it compiles but never gets set.
  Use `cueNote`. (tested 2026-12-06)
- **Variable names that are QLab terms break inside `tell` QLab:** `playCount`, `time`,
  `selected`, `target` and so on. Use `slicePlayCount`, `sliceTime`, `selectedCues`.
  (batch-cue-generator)
- **Call your own handlers with `my`** inside a `tell` block. (all scripts)
- **Text item delimiters stay changed** for every later script in the same QLab session. Save and
  restore them in handlers:
  `set oldDelimiters to AppleScript's text item delimiters` … `set AppleScript's text item delimiters to oldDelimiters`.
- **`choose from list` returns `false` on Cancel**, and otherwise a list even for a single pick.
  Use `item 1 of`. Useful options: `default items`, `with multiple selections allowed`,
  `OK button name "Retarget"`. (snap-cues-to-slice-markers, retarget-cues-to-converted-files)
- **Stopping the script cleanly:** use `return` from the main body, and `error number -128` from
  inside a handler (the same as pressing Cancel). (batch-cue-generator)
- **Reading text files:** read as UTF-8 (see the `utf8Type` note above) so accented letters
  come through, with a plain `read` as the fallback for files that aren't UTF-8. (batch-cue-generator)
- **Error dialogs:** `display dialog "..." with icon 2 buttons {"OK"} default button "OK"`.
  Giving only an OK button stops Cancel from looking like an option. (all scripts)

## Testing without touching the show

- **Check it compiles and is safe to paste:** `tools/check-scripts.sh` (or one file:
  `tools/check-scripts.sh path/to/file.applescript`).
- **Name the workspace when testing from Terminal.** The author often has more than one workspace
  open (for example the ScriptCues5 workspace holding the scripts, and the show). `front workspace`
  is whichever one is in front at that moment, so tests should use
  `tell workspace "Show Name"`. In dry runs, swap `display dialog` for `return` so nothing pops
  up on the author's screen. (2026-12-06)
- **Dry run:** copy the script's search steps plus its handlers into a temporary script that
  `return`s what it found instead of changing cues, and run it with `osascript`. This is safe
  against a real workspace.
- **Test the file handling** against dummy files (`touch "Song.wav" "Song.mp3"`) in a temporary
  folder before going near real media.

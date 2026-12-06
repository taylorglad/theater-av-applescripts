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
- **`flagged`** can be read and set, and is handy for marking cues a script couldn't handle.
  (batch-cue-generator)

## AppleScript traps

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
- **Reading text files:** `read theFile as «class utf8»` keeps accented letters, with a plain
  `read` as the fallback for files that aren't UTF-8. (batch-cue-generator)
- **Error dialogs:** `display dialog "..." with icon 2 buttons {"OK"} default button "OK"`.
  Giving only an OK button stops Cancel from looking like an option. (all scripts)

## Testing without touching the show

- **Check it compiles:** `osacompile -o "$TMPDIR/t.scpt" file.applescript`.
- **Dry run:** copy the script's search steps plus its handlers into a temporary script that
  `return`s what it found instead of changing cues, and run it with `osascript`. This is safe
  against a real workspace.
- **Test the file handling** against dummy files (`touch "Song.wav" "Song.mp3"`) in a temporary
  folder before going near real media.

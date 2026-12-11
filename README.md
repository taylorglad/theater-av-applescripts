# Theater & AV AppleScripts

A collection of AppleScripts for theater and live AV production. Most are for
[QLab](https://qlab.app), and the rest are general production utilities.

## What's here

| Folder | What's in it |
| --- | --- |
| [`QLab/Bulk/`](QLab/Bulk/) | Bigger tools that change many cues at once |
| [`QLab/Hotkeys/`](QLab/Hotkeys/) | Small quick fixes, made to run from a hotkey |
| [`QLab/Show-Specific/`](QLab/Show-Specific/) | Scripts written for one production, kept as examples to adapt |
| [`Companion/`](Companion/) | Scripts for Bitfocus Companion |
| [`reference/`](reference/) | Notes and small example snippets on how to script QLab, for building new scripts |
| [`tools/`](tools/) | Helpers for maintaining this repo |

### Script index

**QLab: Bulk**

| Script | What it does |
| --- | --- |
| [QLab Batch Cue Generator](QLab/Bulk/batch-cue-generator.applescript) | Builds cues in bulk (text, network, MIDI, timecode, start, load, memo, slices, relinking) from the [Batch Cue Generator sheet](https://www.taylorglad.com/post/qlab-5-batch-cue-generator-tsv-csv) |
| [Snap Cues to Slice Markers](QLab/Bulk/snap-cues-to-slice-markers.applescript) | Sets pre-waits in a Timeline group so cues line up with an audio/video cue's slice markers |
| [Copy Cue Times Between Groups](QLab/Bulk/copy-cue-times-between-groups.applescript) | Copies the pre-waits of the Start cues in one group onto the Start cues in another, in order, so two groups hit at the same moments |
| [Shift Pre-Waits](QLab/Bulk/shift-prewaits.applescript) | Adds or takes away the same number of seconds from the pre-wait of every selected cue (type -3.5 to make them 3.5 s earlier, or paste a time like 1:05.25). Handy after trimming the start of a file |
| [Start Cues Take Their Target's Pre-Wait](QLab/Bulk/start-cues-take-target-prewait.applescript) | Sets each Start cue in the selected group(s) to the pre-wait of the cue it targets |
| [Repair Eos Cues from Names](QLab/Bulk/repair-eos-cues-from-names.applescript) | Makes every LQ cue in the selection (or cue list) fire the Eos cue in its name ("LQ425 - ..." fires 425), patching it to Eos if needed. Fixes cues whose number went missing, and can shift every cue number by an offset (LQ425 + 300 = LQ725) in both the name and the message |
| [Select Cues with Same File Type](QLab/Bulk/select-cues-with-same-file-type.applescript) | Selects every cue in the current list (including inside groups) whose target file is the same type as the selected cue (all WAVs, all ProRes movies…) |
| [Route Audio by File Name](QLab/Bulk/route-audio-by-file-name.applescript) | Sets the level matrix of the selected Audio/Video cues from text in their file names ("_base" goes to Track L/R, "_clk" goes to Click…). Flags any cue it couldn't route |
| [Update Cues to Newest File Version](QLab/Bulk/update-cues-to-newest-file-version.applescript) | Re-points Audio/Video cues at the newest version of their file in the same folder, by "_v" number (Song_v3 to Song_v4) or by date in the name (YYYY-MM-DD-HH-MM). Notes each change in the cue. Can run as a watch folder |
| [Find and Replace in OSC Messages](QLab/Bulk/find-replace-in-osc-messages.applescript) | Replaces text in the custom OSC messages of the selected Network cues ("/cue/12/" to "/cue/14/"), matching capital letters. Leaves cues that use a patch's built-in message alone |
| [Rivage Cues from I/O Sheet](QLab/Bulk/rivage-cues-from-io-sheet.applescript) | Builds a group of Network cues that name, colour, icon and DCA-assign Yamaha Rivage channels/mixes/matrices from a TSV I/O sheet |
| [Retarget Cues to Converted Files](QLab/Bulk/retarget-cues-to-converted-files.applescript) | After converting media to another format, re-points audio/video cues at the converted files: same name with a new extension (WAV → AIFF) or with added text (Clip.mov → Clip ProRes.mov). Checks video codecs so only ProRes files are offered, and shows a list to approve before changing anything |

**QLab: Hotkeys**

| Script | What it does |
| --- | --- |
| [Drop Memo in Running Timeline](QLab/Hotkeys/drop-memo-in-running-timeline.applescript) | Adds a named Memo to a playing Timeline group at the current moment, for marking spots on the fly |
| [Fire Cue and Record Its Time](QLab/Hotkeys/fire-cue-and-record-time.applescript) | While a Timeline group plays, fires the selected cue and sets its pre-wait to that moment, then selects the next cue. Like Record Cue Sequence, without making Start cues |
| [Omega 13: Panic Recent Cues](QLab/Hotkeys/panic-recent-cues.applescript) | Panics every cue that started in the last 13 seconds (adjustable), leaving longer-running cues playing, for taking back a wrong GO |
| [Show Last OSC Message per Device](QLab/Hotkeys/show-last-osc-per-device.applescript) | Lists, for each network patch, the last message the cue list sends it before the playhead: what state each device should be in at this point in the show |
| [Nudge Playing Cues by Color](QLab/Hotkeys/nudge-playing-cues-by-color.applescript) | Turns every playing Audio/Video/Mic cue of one color up or down by a set number of dB. Keep one copy per color and direction for riding levels live |
| [Make Eos Cues with Notes](QLab/Hotkeys/make-eos-cues-with-notes.applescript) | Keeps asking for an Eos cue number and a note, and makes a Network cue for each, named like "Lights 20 - Specials on". Can also make a numbered range |
| [Change Eos Cue Number](QLab/Hotkeys/change-eos-cue-number.applescript) | Changes which Eos cue the selected Network cue fires, and updates the number in its name to match ("LQ1700 - Lyrics start" to "LQ250 - Lyrics start") |

**QLab: Show-Specific**

| Script | Show | What it does |
| --- | --- | --- |
| _None yet_ | | |

**Companion**

| Script | What it does |
| --- | --- |
| [Companion Pages from Spreadsheet](Companion/companion-pages-from-spreadsheet.applescript) | Makes a batch of Companion pages from one template page and a CSV/TSV, one page per row |

## Using a script

**In QLab:** open the `.applescript` file, copy everything, and paste it into a
Script cue (or into Workspace Settings → Scripts for a hotkey). Read the header
at the top of each script for the QLab version it was written for and any
settings to change.

**On its own:** double-click the `.applescript` file to open it in Script
Editor and press Run, or run it from Terminal:

```sh
osascript QLab/some-script.applescript
```

The first time a script controls another app, macOS will ask for Automation
permission. Allow it in System Settings → Privacy & Security → Automation.

## Adding a script

1. Save it as plain text (`.applescript`), not compiled `.scpt`. GitHub can
   show plain text and track every change; compiled scripts are opaque binaries.
   To convert existing `.scpt` files:
   ```sh
   tools/convert-scpt.sh path/to/script.scpt   # or a whole folder
   ```
2. Keep it self-contained: each script does one complete job and works when
   copied on its own, with no dependencies on other files in this repo.
3. Start it with the header from [`tools/template.applescript`](tools/template.applescript).
4. Put it in the right folder and add it to the script index above.
5. Run `tools/check-scripts.sh`. It checks that every script compiles and has no special
   characters (like `¬` or `≤`) in its code, since those can get garbled when pasted into QLab
   and cause "Expected end of line but found unknown token".

## License

[MIT](LICENSE). Use and adapt these freely for your own shows.

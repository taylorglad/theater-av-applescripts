--shows how to delete a cue
--QLab won't move, insert or remove a cue referenced straight from the workspace (cue "4" of front workspace).
--Talk to the cue's parent (its group or cue list) instead, and delete it from there.

tell application id "com.figure53.QLab.5" to tell front workspace
	tell parent of cue "4"
		delete cue "4"
	end tell --the cue's group or cue list
end tell --QLab

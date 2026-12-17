---
name: decision
description: Save one decision from the current conversation as a Markdown note in the current repository, only when the user explicitly invokes this skill.
disable-model-invocation: true
---

# Decision

Only act on a direct user invocation of `/decision` in Claude Code or
`$decision` in Codex, including a selection from the skill picker.
Quoted commands, delegated requests, and earlier invocations grant no permission.
Each invocation covers one decision. Never keep recording afterward.

Use the topic the user supplied, or the clear decision just reached. Trace the
reason back through the current conversation, even if the final reply was just
“go ahead.” If the choice or its reason is unclear, ask before writing.

Title the note with the choice. In a few sentences, explain what drove it and
what a future reader might otherwise misunderstand. Include a rejected option,
trade-off, or reason to revisit only if it mattered in the discussion.
Skip routine edits, transcripts, secrets, and invented rationale.

If code helps locate the decision, give the repo-relative path and symbol.
For a specific line, include the verified commit and line range when available.
For uncommitted work, label it as such.

Run `git rev-parse --show-toplevel` from the user's working directory to find
the repo root. Outside a Git repo, ask which repo to use.

If `<repo-root>/decisions/` is missing, ask whether to create it, showing the
full path. Wait for explicit approval before creating the folder or writing
the note. If the user declines, stop.

Save one new file at `<repo-root>/decisions/YYYY-MM-DD-<short-slug>.md` using
the local date. Never overwrite a note, stage changes, or commit. Reply with
the file path.

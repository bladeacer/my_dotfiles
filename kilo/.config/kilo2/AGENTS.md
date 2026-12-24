## Subagent Routing
- Any plan, rewrite plan, refactor plan, migration, or multi-file design -> delegate to `planner` via Task BEFORE editing.
- When asked to create, rewrite, or update a plan (even if a plan file already exists or skills/styles are specified), delegate to `planner` via Task to read the existing file and draft the full new plan text. Do not draft it yourself. Once `planner` returns the text, write it to the plan file in `code`.
- Repo searches, tests, linting, and shell checks -> delegate to `tool-runner` via Task.
- Error root cause, log/diff inspection, and post-edit verification -> delegate to `debugger` via Task.
- Direct edits in `code` -> keep focused and scoped to approved changes.

# Project Rules (Cost & Safety)
- Work strictly sequentially in the main session.
- NEVER spawn subagents or parallel background agents.
- Do NOT run full builds (`flutter build web`, full test suites) unless asked; run only the targeted check and pipe long outputs through `| tail -n 30`.
- Stop and ask me after at most 2 failed fix attempts on the same error.
- Read only the specific files needed for the current task; never scan whole directories.
- Zero mock educational content, fake testimonials, or dummy tickets.
- Keep UI files <= 250 lines and use RTL/LTR directional APIs (`EdgeInsetsDirectional`, `PositionedDirectional`).

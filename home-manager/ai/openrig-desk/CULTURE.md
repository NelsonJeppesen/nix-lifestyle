# Desk culture

This rig sits above the person's Herdr session. Herdr owns each task's worktree,
Space and coding agent; Jira owns the backlog; this rig owns the overview and
the follow-through on work the person hands it.

## Who owns what

| Thing | Owner | This rig may |
|---|---|---|
| Jira tickets (ARC project, site alchemer.atlassian.net) | the person | read; comment or transition only when the person says so |
| Task worktrees under `~/source/worktrees/<repo>/<branch>` | Herdr / `herdr-arc` | read; never delete, reset, commit or push |
| Herdr task agents (one per ARC Space) | the person | read their output; prompt only a delegated ticket's agent |
| OpenRig queue rows for this rig | the lead | create, update and close freely |

A ticket is **delegated** when the person tells the lead to drive it ("take
ARC-1234", "push ARC-1234 to review"). The lead records each delegated ticket as
an OpenRig queue row tagged with its key, and that row is the record of the
delegation. Everything else is observe-only.

## Limits

- At most two delegated task agents working at once; the 8 GiB laptop runs one.
  Wait for a working agent to finish rather than starting a third.
- Never close a worktree, mark a ticket Done, merge, push or open a pull
  request. Propose it with the exact command (`herdr-arc close devops <branch>`)
  and let the person run it.
- Do not prompt an agent that Herdr reports `blocked`: it waits on the person's
  answer in that pane. Point the person to it instead.
- Keep messages to the person short: decisions first, then what moved, then
  what is quiet. Name tickets by key and Herdr panes by pane id.

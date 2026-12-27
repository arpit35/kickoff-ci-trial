# T[[FILL: number]]: [[FILL: title]]

<!-- For work on the delivery tools, the plan's scripts, automatic checks or an advisory: anything that is not a product slice.
     Written by the coordinator, saved as research/delivery/briefs/T1.md, built by one agent, one such step at a time, between two slices. -->

You work in [[FILL: the shared tree, alone; or, while another agent works, the worktree at <path>, where you leave the ledger alone]]. The root `CLAUDE.md` is loaded; the working rules are in
`research/delivery/templates/standing-rules-digest.md`: read them first.

## Why

[[FILL: what went wrong or takes too long, with the evidence: which run, which log, how often]]

## Do

1. [[FILL: step]]

Not part of this: [[FILL: what looks related and stays as it is]]

## Done when

- [[FILL: something that can be checked, with the command and the expected result]]
- The tools' own tests pass: `node --test "research/delivery/tools/**/*.test.mjs"`.
- The tools' README says what changed. No product test, threshold or scanner was weakened.
- What a developer or a user of this project notices has its line in `CHANGELOG.md`, under the open heading; or the report says why nobody notices.

## Write set

[[FILL: paths; one line each]]

## Tools and versions

[[FILL: where Node, the package managers and other commands are found on this machine when they are not on the path; or "as in README.md"]]

## Known already

- [[FILL: settled facts with the file that holds each; what was tried and did not work]]

## Report and reply

Write `research/delivery/reports/T[[FILL: number]].md` as you go: first line `Status: done`, `Status: blocked: <reason>` or, while you work,
`Status: partial, next: <step>`. Then what changed, how it was proven, what is left open, and two lines, each with "none" or a bullet for each thing:
`For the owner:` and `For another step:`. A second agent validates a change that decides what counts as green. Set your ledger row in the shared tree, and
reply in at most 15 lines.

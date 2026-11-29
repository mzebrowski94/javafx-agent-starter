Type: task
Status: open
Blocked by: 08

# Agent docs

## Question

Write the agent docs from "Agent context docs" and the `CLAUDE.md` budget check.

- `CLAUDE.md` at the root from [the draft](../assets/05-claude-md-draft.md), and `docs/workflow.md` from [the draft](../assets/05-workflow-md-draft.md), copied as they are.
- `GLOSSARY.md` at the root: a heading, one sentence on the context, and an empty `## Language` section (domain-modeling format).
- The budget check as a JUnit test in `architecture`: `CLAUDE.md` at most 6000 characters, with the message from "Agent context docs".
- Remove the commit format block from the map's Notes and point at `CLAUDE.md` instead.
- Done when `./mvnw verify` passes, and fails with the budget message when `CLAUDE.md` is padded past 6000 characters.

# javafx-agent-starter

![Java 25](https://img.shields.io/badge/Java-25-ED8B00?logo=openjdk&logoColor=white)
![JavaFX 27](https://img.shields.io/badge/JavaFX-27-1E88E5)
![Maven 3.10.2](https://img.shields.io/badge/Maven-3.10.2-C71A36?logo=apachemaven&logoColor=white)
![Claude Code](https://img.shields.io/badge/Claude_Code-harness-D97757?logo=claude&logoColor=white)
![License MIT](https://img.shields.io/badge/License-MIT-green)

My latest practice run at setting up a Java project for AI coding agents, built on earlier attempts. It's a GitHub template: an empty JavaFX desktop app in a harness that defines "done" and fails the build when it isn't.

> ### 📖 [`docs/harness.md`](docs/harness.md): the harness, practice by practice
>
> The heart of this repo. 44 practices for working with coding agents, each with the reason it exists and the file that carries it. 15 hold through the build, 8 through tests, and 21 are still written guidance. A test fails `verify` when one of its pointers goes stale, so the table can't quietly drift away from the repo.

## What you get

- **A small, layered skeleton.** Maven modules `core` (plain Java, no JavaFX), `viewmodel` (`javafx-base` only), `ui` (views and the composition root) and a test-only `architecture` module. The UI is built in code with AtlantaFX; there is no FXML.
- **One definition of done.** `./mvnw verify` runs every gate: javac with `-Werror`, Error Prone with 74 curated checks, NullAway, Checkstyle, Spotless, Maven Enforcer, ArchUnit and the tests. It never goes online.
- **A harness for Claude Code** in `.claude/`. Agents verify through a script that prints only what to fix, and a Stop hook won't let a session end on a red tree. Changing `CLAUDE.md`, the gate configs or the hooks needs a human's OK, through an edit tool or a plain shell write. `git push` is denied, and version bumps happen only in a human-started `/upgrade-deps` session.
- **Commits as the project's memory.** A `commit-msg` hook enforces a format with a Why paragraph and `Decision:` trailers, so the next agent can read why something exists before undoing it.

## 🔧 Still to do

- [x] Full AFK mode: agents work a queue of prepared tickets unattended, one commit per ticket on their own branch, and block a ticket instead of waiting for an answer.
- [ ] CI: the gates run only locally.
- [ ] A one-command app start: `exec:exec@run` still needs a fresh `install` of the modules first.

## Getting started

You need JDK 25 and Git; on Windows, use Git Bash, since the hooks are shell scripts. Maven comes with the wrapper. Claude Code is optional: the build works without it.

Tested on Windows 11 and Ubuntu 24.04 (WSL2); macOS untested. On Linux, install `unzip` before the first `./mvnw`.

1. Create a repository from this template and clone it.
2. Run `./mvnw verify`. The first run also installs the `commit-msg` hook.
3. Replace the `projectf` placeholders (the `dev.projectf` packages, the Maven coordinates, the `CLAUDE.md` heading) with your project's name, and fill in the product pillars in `CLAUDE.md`.

## Commands

| Command | What it does |
|---|---|
| `./mvnw verify` | Runs every gate. Green means done. |
| `bash .claude/scripts/verify.sh` | What agents run: formats the code, then runs `verify` and prints only the errors. |
| `./mvnw -q install -DskipTests && ./mvnw -q -pl ui exec:exec@run` | Starts the app with JavaFX on the module path. |
| "Work tickets 03-05 of afk in AFK mode" (inside Claude Code) | The `/afk` skill checks the tickets with you, then works them unattended on branch `afk/<effort>`. |
| `/upgrade-deps` (inside Claude Code) | Lists available updates, bumps the ones you pick, verifies and commits. |

## License

MIT, see [LICENSE](LICENSE).

# Workflow

## When `verify` or a test fails

1. Read the actual error: the first one in the output, not the build summary.
2. Look for its symptom in the table below. A matching row's cause beats the message's suggestion.
3. State the cause in one sentence before you edit.
4. Test one hypothesis per attempt.
5. After two failed fixes, stop. In your final message report the error, each hypothesis and what it showed.

When a row matched, set its `Last hit` to the current month.

## Known failures

Rows come from failures actually hit. `Last hit` is `YYYY-MM`. Rows older than six months are deleted in the `/upgrade-deps` session.

| Symptom | Cause | Action | Last hit |
|---|---|---|---|
| `./mvnw` on Linux: "Failed to validate Maven distribution SHA-256, your Maven distribution might be compromised" | `unzip` is not installed, so `mvnw` downloads the `.tar.gz` and checks it against the `.zip` checksum in `.mvn/wrapper/maven-wrapper.properties` (MWRAPPER-97). | Install `unzip` and run again. Do not change `distributionSha256Sum`. | 2026-11 |

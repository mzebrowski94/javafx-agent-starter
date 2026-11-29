# Configuration binds one `.properties` file to one record, with a hand-rolled binder

A value becomes configuration only when it varies between installations or the human says they will tune it without a code change. When the first such key exists, it is bound this way: each configuration record has one `.properties` file whose keys are the record's component names, and a binder of about 60 lines with no library reads the record's `RecordComponent`s and fills them from `java.util.Properties` (`String`, `int`, `long`, `double`, `boolean`, `Duration`, `Path` and enums). None of it is built before that key: the binder, the two-way check and the `commit-msg` `Config-Key:` rule arrive together with the first key a human names, because a ready binder invites agents to promote values to configuration, and a check with nothing to check proves nothing.

## The mechanism

- Defaults live in the owning module's resources. An override file per installation lives outside the jar, since configuration by definition varies between installations. Its location is decided with the first key.
- The check runs both ways, in two layers. At runtime the binder fails fast on a missing key and on an unknown key. At build time one generic test binds every registered record against its default file. No key gets a test of its own.
- `.githooks/commit-msg` requires a `Config-Key:` trailer when a commit adds or changes a key in `src/main/resources/**/*.properties`.

## Considered options

- SmallRye Config, Typesafe Config and avaje-config: rejected, a dependency and a line in every `/upgrade-deps` list for a handful of keys.
- Shipping the binder and the check in the skeleton, before any key: rejected for the reasons above.

## Consequences

- The task that adds the first key also builds the binder, the generic test and the `Config-Key:` rule, and decides where the override file lives.
- Until then the "Config as data" row in `docs/harness.md` is `prose` and points here. Once the generic test exists, the row points at it with Kind `test`.

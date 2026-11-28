Type: task
Status: open
Blocked by: 08

# ArchUnit rules

## Question

Write every ArchUnit rule in `architecture` (`archunit-junit6` 1.5.1), one test class per module, each rule with an instruction in `.because(...)`.

- The fences and UI rules from "Module and package architecture".
- The anti-slop rules from "Gate set": `final` concrete classes, banned name suffixes, `static` fields `final`, `Optional` only as a return type, no `Thread.sleep`.
- The test rules from "Gate set": AssertJ only, sentence-shaped test names and no `@DisplayName`, no `@Disabled` or `Assumptions`, float tolerance (every `isEqualTo` overload on `AbstractDoubleAssert` and `AbstractFloatAssert`), no Mockito, the TestFX allowlist, black-box ViewModel tests. Test classes are imported through the modules' `test-jar`s.
- `failOnEmptyShould` stays `true`, so every rule must match a real class in the skeleton.
- Done when `./mvnw verify` passes and each rule has been seen failing once on a deliberate violation, with its message.

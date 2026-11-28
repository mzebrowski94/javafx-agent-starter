Type: grilling
Status: resolved
Blocked by: 02

# Module and package architecture

## Question

How is the code split so that production logic is separated from UI and module boundaries cannot erode?

- Maven modules (e.g. `core` with no JavaFX dependency, plus `ui`), or a single module.
- JPMS (`module-info.java`) yes or no.
- How "fenced packages" are enforced, given that Java packages are flat (package-private does not reach subpackages): ports as the only public types, `api`/`internal` naming, ArchUnit, JPMS exports.
- UI pattern: View/ViewModel split, bindings over listeners, the single UI-thread adapter for `Platform.runLater`.
- The initial generic package skeleton.

## Answer

Settled in a grilling session on 2026-11-28. ArchUnit and JavaFX facts were checked first-hand against Maven Central jars on JDK 25.0.4.1 the same day.

**Build: Maven 3.10.2 through the wrapper, not Maven 4.**
- Maven 4.0.0 is still a release candidate, and maven-compiler-plugin 4 is in beta. The Error Prone setup verified in "Toolchain on Java 25" only covers compiler-plugin 3.x.
- Agents know Maven 3 POMs (model 4.0.0) well and model 4.1.0 syntax poorly. That syntax would be a steady source of failures.
- What Maven 4 adds (`<subprojects>`, parent version inference, consumer POM, `${revision}`, several JPMS modules in one project) does not pay off here.
- Migration later is cheap: 3.10 already enforces stricter POM validation and pinned plugins.
- Revisit when Maven 4.0.0 and maven-compiler-plugin 4 are both GA and Error Prone documents them.

**Maven modules, one top-level directory each, plus a parent POM (`projectf-parent`) at the root:**
- `core`: plain Java, no JavaFX dependency.
- `viewmodel`: depends on `core` and `javafx-base` only. `javafx-base` holds `javafx.beans`, `javafx.collections`, `javafx.event` and `javafx.util`, but not `Platform` or any `Node` (they are in `javafx-graphics`). So a ViewModel cannot call `Platform.runLater` or touch the scene graph, and ViewModel tests run without the FX toolkit.
- `ui`: `javafx-controls`, AtlantaFX, the Views, the UI-thread adapter, the launcher and the composition root.
- `architecture`: test-only module that depends on the other three and holds every ArchUnit rule, grouped per module (one test class per module).

**No JPMS.** Everything runs on the classpath.
- JPMS exports only fence Maven modules, and the Maven dependencies already do that. Inside a module, where the fences are needed, JPMS adds nothing.
- It would cost module-path patching for tests, `opens` for Mockito, ArchUnit and TestFX, and `--add-exports` for Monocle.
- On the classpath JavaFX warns at launch with "Unsupported JavaFX configuration" (JDK-8256362, still in 25.0.5). The launch therefore puts only the JavaFX jars on `--module-path` with `--add-modules javafx.controls --enable-native-access=javafx.graphics`, and the app stays on the classpath. Verified: no warnings.

**Fenced packages, enforced by ArchUnit (`com.tngtech.archunit:archunit-junit6:1.5.1`):**
1. **One system is one package.** Package-private by default.
2. **Code may know a type from another package only if it is an interface (a port), a record, an enum or an exception.** This applies to all of `dev.projectf..`. A subpackage counts as another package, so Java's flat packages stop mattering, and making a class `public` gains nothing. Exceptions:
   - a View may depend on the concrete class of its ViewModel;
   - the composition root may depend on anything.
3. **No cycles between packages** (slices).
4. **In `ui`, only the composition root's package may depend on `dev.projectf.core..`.** Views know only `viewmodel`, JavaFX and AtlantaFX.
- Every rule carries an instruction in `.because(...)`. ArchUnit appends it to the rule text (`Rule '<description>, because <instruction>' was violated`); `.as(...)` replaces the description instead.
- Use `archunit-junit6`, not `archunit-junit5`. The `-junit5` artifact pulls `junit-platform-engine` 1.14.4, which clashes with the JUnit 6.1.3 BOM.
- `archRule.failOnEmptyShould` stays at its default, `true`, so a rule that matches no class fails. That is why the skeleton below has a real class under every rule.

**UI pattern:**
- **ViewModel:** exposes `ReadOnly*Property` (or `Property` for editable fields) and command methods. It reaches `core` only through ports.
- **View:** a Java class that builds nodes and binds them to its ViewModel. It holds no logic, no `addListener` and no `Platform.runLater`.
- **Async results** reach a ViewModel through the `UiThread` port (`Executor`-shaped), injected through the constructor. `FxUiThread` is its only production adapter and the only caller of `Platform.runLater`; tests use a direct executor.
- **ArchUnit** bans `Platform.runLater` outside `FxUiThread` and `addListener` in Views, with the message "bind to a ViewModel property; move the reaction into the ViewModel".

**Composition root:** one class in `ui` (`App`) wires adapters, ViewModels and Views by hand through constructors. No DI framework.

**What is configuration:** a value goes into `.properties` only if it varies between installations or environments, or a human has explicitly said they will tune it without a code change. An agent never promotes a value to configuration on its own; it may propose one in its final message. Everything else:
- **Visual values** go in CSS and AtlantaFX variables.
- **Other values** are a literal at the point of use, or a `private static final` constant next to its only use. A shared constant appears only with a second use.
- **User preferences and state** are application state, not configuration.

Keys are tested only by the single generic two-way check, never per key, and there is no magic-number lint. Sources: 12-factor "Config" (config is what varies between deploys); Ousterhout, *A Philosophy of Software Design*, "Pull complexity downwards", on configuration parameters ("will users be able to determine a better value than we can?"); Fowler, "Speculative Generality". The binding mechanism, and whether it ships in the skeleton at all, stays in "Gate set".

**Naming:** groupId and base package `dev.projectf`; artifacts `core`, `viewmodel`, `ui`, `architecture`. Commit scopes: `harness`, `core`, `viewmodel`, `ui`, `architecture`. Scopes stay at Maven-module level, never per package.

**Skeleton:** the smallest vertical slice, a main window showing the app's name and version. Every package gets a `package-info.java` with `@NullMarked`.

```
core/          dev.projectf.core.appinfo     AppInfo (record), AppInfoSource (port), ManifestAppInfo (package-private adapter)
viewmodel/     dev.projectf.viewmodel        UiThread (port)
               dev.projectf.viewmodel.main   MainViewModel (ReadOnlyStringProperty title)
ui/            dev.projectf.ui               App (Application + composition root), Launcher (main, does not extend Application)
               dev.projectf.ui.main          MainView
               dev.projectf.ui.fx            FxUiThread
architecture/  rules above, one test class per module
```

- `AppInfoSource` has only one adapter, so its seam is hypothetical for now. It exists so the skeleton shows the pattern the rules enforce.
- Tests: one toolkit-free ViewModel test, plus a TestFX smoke test as "JavaFX version line" decides.

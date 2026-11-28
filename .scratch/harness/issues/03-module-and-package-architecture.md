Type: grilling
Status: open
Blocked by: 02

# Module and package architecture

## Question

How is the code split so that production logic is separated from UI and module boundaries cannot erode?

- Maven modules (e.g. `core` with no JavaFX dependency, plus `ui`), or a single module.
- JPMS (`module-info.java`) yes or no.
- How "fenced packages" are enforced, given that Java packages are flat (package-private does not reach subpackages): ports as the only public types, `api`/`internal` naming, ArchUnit, JPMS exports.
- UI pattern: View/ViewModel split, bindings over listeners, the single UI-thread adapter for `Platform.runLater`.
- The initial generic package skeleton.

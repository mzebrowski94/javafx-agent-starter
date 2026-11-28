Type: grilling
Status: open
Blocked by: 02

# JavaFX version line

## Question

Which JavaFX line does the project follow, given what "UI stack status" found?

- **(a)** JavaFX 25 (LTS, free updates without an end date) + AtlantaFX 2.1.0 (frozen) + Monocle 21.0.2 for headless (internal APIs, fragile).
- **(b)** JavaFX 27 (non-LTS, six-month upgrades) + AtlantaFX 3.0.0 + the built-in headless platform.
- How much UI testing goes through TestFX at all, versus toolkit-free ViewModel tests on `javafx-base`. A thin TestFX layer shrinks the Monocle risk in (a).
- What upgrade cadence the harness supports (e.g. a dependency-update check in `verify` or CI).

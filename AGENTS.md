# AGENTS

Read any same-directory `AGENTS.local.md` alongside this file; it contains private, untracked local rules.

## Project

- ItemTray is a native macOS menu bar app (Swift, AppKit; SwiftUI where it fits) that shows chosen apps and their Dock badges as status items.
- Bundle identifier: `com.campfirium.itemtray`. Do not change it: permissions and settings are keyed to it.
- The implementation is independent. Do not copy source, assets, or other protected expression from similar tools.

## Language

- Write this file, code, comments, commit messages, and UI copy in English.

## Platform

- Use public Apple APIs by default. Explain and wait for confirmation before relying on a private API, on polling as the main mechanism, or on a new dependency.
- Verify menu bar and Accessibility behavior on a real system; reports and documentation alone are not evidence.

## Work Unit

- Deliver one runnable, verifiable increment at a time. Do not mix in unrelated refactoring.

## Tests

- Every bug fix adds a regression test where the behavior can be tested without the live menu bar.
- Style, layout, and copy-only changes do not add or run automated tests; check them in the running app.

## Structure

- Source files target 220 lines and must be split above 260; functions target 40 lines and must be split above 60.

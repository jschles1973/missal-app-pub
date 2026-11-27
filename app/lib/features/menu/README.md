# Main menu

The app's first screen after the splash (R21, design §6.2, Jason's mock-up 3 of 2026-11-22):
the chalice, MISSAL, today's date and celebration for the chosen form, then five buttons
(Missal, Training, Library, Settings, About) and Exit.

- **One level down.** Every button opens one screen; Android's Back, or the back arrow at the top
  left, comes back here. There is no shortcut home button in v1 (Jason).
- **Packs opened once.** The menu opens the content packs and hands the same opening to the Today
  screen, so they are not opened twice. Library and About wait until the packs are open.
- **Settings gear (R21.11).** The top-right gear also opens Settings, next to the Settings button
  (Jason). It is drawn after the list in the menu's `Stack`, or the list would take its taps.
- **Exit.** Calls Flutter's standard way to close an Android app, the same as Back on the menu.
  On Linux it does nothing; close the window as usual.
- **Training.** Lists Hear the Mass spoken (speaker mode, R18), Responses, Latin primer and
  Quizzes. Each is greyed and marked "coming soon" until it is built; the last three are in
  `specs/backlog.md`. Speaker mode starts only from here, never from the Mass screen.

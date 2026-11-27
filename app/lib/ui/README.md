# UI: theme and shared widgets

`theme/tokens.dart` holds the colors and fonts, and `theme/materials.dart` each theme's material
(texture, gold edges, raised shading, marks, corners, watermark; R22). `widgets/` holds pieces used by two or
more features (CLAUDE.md rule 3); each screen lives in `lib/features/`.

- **Navigation bar (Jason).** Every screen and dialog stays clear of Android's navigation bar, at
  the bottom or, sideways, at either edge. The strip behind the bar takes the page color. The
  status bar at the top is left to each screen's own header.
- **Auto-silence status line (R8.7, `silence_status.dart`).** Thin, so the diagram can sit just
  below it (Jason), on the Mass screen and the home screen. It reads "Phone currently silenced
  9:00 AM–10:30 AM" during a scheduled time (without the times when the sound button silenced the
  phone), "Next scheduled silence today, 9:00 AM–10:30 AM" (or a weekday) when the schedule is on
  but not running, and "No scheduled silence" otherwise. It wraps at larger text sizes. When a
  scheduled time starts or ends while the app is open, it also says so in a pop-up, since the
  phone's notification is easy to miss in the app.
- **Settings gear (R21.11, `settings_button.dart`).** The top-right gear that opens Settings on the
  menu, Training, Library, Calendar and Today.
- **Sound button (R8.7–R8.9, `sound_button.dart`).** A toggle between On and Off that always
  overrides the schedule. Silencing needs no question (it is also the panic button); turning the
  sound on asks first.

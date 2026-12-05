# UI: theme and shared widgets

`theme/tokens.dart` holds the colors and fonts, and `theme/materials.dart` each theme's material
(texture, gold edges, raised shading, marks, corners, watermark; R22). `widgets/` holds pieces used by two or
more features (CLAUDE.md rule 3); each screen lives in `lib/features/`.

- **Navigation bar (Jason).** Every screen and dialog stays clear of Android's navigation bar, at
  the bottom or, sideways, at either edge. The strip behind the bar takes the page color. The
  status bar at the top is left to each screen's own header.
- **Mute Phone status line (R8.19, `silence_status.dart`).** On the Missal card under the day's
  details. Its words and the button beside it (the schedule icon, or "Turn on" or "Allow") come
  from `domain/mute_check.dart`, one row of R8.19's table each, two lines at most. Warnings use
  the `warning` and `caution` token colors. When a scheduled time starts or ends while the app is
  open, or the app forces Mute Phone off for want of permission, it also says so in a pop-up (`mute_news.dart`); the forced-off one has an Allow button.
- **Settings gear (R21.11, `settings_button.dart`).** The top-right gear that opens Settings on the
  menu, Training, Library, Calendar and Today.
- **Sound button (R8.7–R8.9, `sound_button.dart`).** A toggle between On and Off that always
  overrides the schedule. Silencing needs no question (it is also the panic button); turning the
  sound on asks first.

# Auto-silence

Settings for silencing the phone during Mass (R8.1 to R8.13). The Android side is in
`lib/platform/silence.dart`; the status line and sound button shared with other screens are in
`lib/ui/widgets/`.

| File | Holds |
| --- | --- |
| `silence_settings.dart` | Settings > Auto-silence: the three modes (Off, On, Scheduled), and what to do if the phone hasn't given the app Do Not Disturb access (R8.12). |
| `schedule_screen.dart` | The scheduler (R8.2, R8.10): times with days of the week, a start and an end; add, remove, remove all. |
| `silence_text.dart` | Times as words: "6:00 AM", "Sundays 6:00 AM to 1:00 PM", the Settings summary. |

## Checks on a changed time (R8.2)

- The end can't be the same minute as the start.
- An end before the start asks whether the time really runs into the next day.
- No two times may overlap. A new time has no days yet, so it overlaps nothing until a day is picked.
- A refused change leaves the time as it was. Nothing is merged or guessed.
- Each change applies to the time as it stands now, so quick taps build on each other.

# Calendar

The Calendar (R2): a month of days tinted by season with a dot on feasts, or a timeline of Sundays
and feasts. Tapping a day shows it; "Open this Mass" takes that date back to the Today screen.

| File | Holds |
| --- | --- |
| `calendar_screen.dart` | The screen's state, the picked day, and the switch between the two views. |
| `calendar_month.dart` | The month view, which swipes month to month (a `PageView` from January 2000 to December 2100; the arrows slide it too), and the sheet for a picked day. |
| `year_picker.dart` | The year grid the month title opens: Flutter's `YearPicker` on the feast-card surface, the chosen year on the style's active color (R6.9). |
| `calendar_timeline.dart` | The timeline: a year of Sundays and feasts. |

The two view files are `part`s of the screen and hold `extension`s on its state class. An extension
may not call `setState`, so they call `_update` instead.

- **Theme touches (R22, Jason 2026-11-27).** The weekday letters sit on their own band in the
  switches' style, so Season's corner branches never hide them. The start screen's decorative
  dividers separate the header from the month or timeline and the calendar from the day's card;
  in the timeline the year and its divider stay put while the list scrolls inside a tan card with a scroll bar, from the same height as the start screen's card to well over the foot picture. In the month view the picked day's card (a `RaisedSurface` with the style's card corners and an Open button in the active color) comes right under the month; the color key stays hidden until the "Color key" button is tapped (Jason, 2026-11-28). The timeline's box is a `RaisedSurface` in the control material. Season's top branches drape in front of both views, and in the timeline the bottom two also come to the front and hug the card's foot.
- **Month English | Latin (R6.8).** For the Latin Mass, a slider where the timeline's title
  slider sits switches the picked day's title; there is no Both here (Jason).
- **Timeline switches (R6.8).** "Key days | Every day" and, for the Latin Mass, "English |
  Both | Latin" (Both: English left, Latin right) are sliders (`SlideSwitch`) under the year and are remembered in Settings. Every row is built (a year is at most
  366), so the list can scroll exactly to the picked day when it opens or a switch changes. After each layout the screen measures the box's top and moves Season's
  top branches down to rest on it (`seasonTopLower`), keeping one set that drapes over the box.

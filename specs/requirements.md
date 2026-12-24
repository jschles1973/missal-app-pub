# Missal App: Requirements

Status: **approved** by Jason · 2026-11-01
Scope: release **v1**. Requirements for v2 and Later are listed at the end so we don't design them out by accident.
Related: [style-guide.md](style-guide.md) · [backlog.md](backlog.md)

## Introduction

The Missal App is a portable missal for phones. **Release v1 is Android only**; the iPhone version is v2 (decided 2026-11-01). It covers the modern Mass and the Latin Mass of 1962 (Low, High and Solemn High). It shows every part of the day's Mass, in order, on one continuous scroll, so you never flip between the Ordinary, the Propers and a hymnal. It is for Catholics who lose their place at Mass or want to learn the Latin Mass, and it is complete enough for an experienced layperson. The app works fully offline.

## Glossary

- **Celebration:** what is celebrated on a date (a Sunday, feast or weekday), as decided by the calendar for a given form.
- **Form:** Modern Mass (1970 Missal) or Latin Mass (1962 Missal).
- **Kind:** for the Latin Mass, Low Mass, High Mass (Missa Cantata) or Solemn High Mass.
- **Part:** a named part of the Mass, such as the Kyrie or the Canon.
- **Line:** one unit of text with a speaker and a voice (aloud, silent or sung).
- **Rubric:** an instruction in red.
- **Reading line:** the fixed gold line in the text area; the line beneath it is the current line.
- **Your posture:** what the congregation does at the current line: stand, sit, kneel or walk (to Communion).
- **Content pack:** a versioned bundle of texts and calendar rules stored on the device.

Requirement format: EARS. "The app shall" applies always; "When" applies to an event; "While" applies to a state; "Where" applies to an option; "If … then" applies to an unwanted situation.

---

## R1. Today screen

**User story:** As a churchgoer, I want a calm opening screen that tells me what today is and starts the Mass in one tap.

1. The Today screen (opened from the Missal button of the main menu, R21) shall show only: a row of days (R22.13), today's date, the celebration's title, the liturgical season, its rank and liturgical color, the silence status, the chosen form and kind, a Settings button, and a Begin Mass button.
2. The app shall let the user choose the Mass on one slider: English (the modern Mass), or the 1962 Latin Mass as Low, High or Solemn High (Jason, 2026-11-28).
3. When the user taps Begin Mass, the app shall open the Mass screen for the chosen date, form and kind.
4. Where the user has chosen another date in the row of days or the calendar, the Today screen shall show that date and a back-to-today button.
5. A small label above the row of days shall show the month and year (for example "January 2027") of the day in the middle of the row, and shall change as the row scrolls (Jason, 2026-12-04).

## R2. Settings

**User story:** As a user, I want all choices in one place, out of the way of the Mass.

1. When the user taps Settings, the app shall open the Settings screen.
2. Settings shall contain: text size (A−/A+ with a sample line shown at the chosen size), the diagram switch, the Latin display mode, the reading line on or off, and auto-silence.
3. Settings shall contain links to the Calendar, Prayers, and Parts of the Mass.
4. The Latin display mode shall be one of: Latin only, English only, side by side, or over and under. The modern Mass shall always show English.
5. The diagram setting shall be one on/off switch row, "Diagram of the sanctuary" with the line "Who stands where, at the top of the Mass.", styled like the Reading line and Keep the screen on rows, and on by default, with a round (i) button in the Mass screen's key style between the words and the switch that opens the Diagram key (R2.8). On shows the diagram in the Mass screen's title card (R5.8); off shows none (Jason, 2026-12-04: the floating, see-through and in-the-text diagrams are removed with their code).
6. The app shall remember all settings between sessions, without an account.
7. Settings shall have a switch "Collapse silent prayers", off by default (R3.17) (Jason, 2026-12-04).
8. In the During Mass card, the words of each switch row (diagram, reading line, glow, keep the screen on) wrap at the middle of the row, leaving a column for (i) buttons, which sit centered on the same line as the switch. An (i) button opens a pop-up centered on the screen, on the style's feast-card surface, with its title and an X that closes it; this is the format for every information pop-up in Settings. The Diagram key shows two labeled diagrams, one above the other, each under an underlined title, scrolling if the screen is short: first the modern Mass at the first reading (Posture, Lamp, Tabernacle, Chair, Priest, Credence, Reader, Ambo, Altar, Servers, Rail), then the Latin Mass at a Solemn High Mass (Posture, Lamp, Altar, Missal, Priest, Deacon, Server, Subdeacon, Server, Rail, Steps, Credence), each with thin lines radiating from its parts to one-word labels that do not cross, and one line under it on the facing arrows and the letters P, D, Sd, S and L; the (i) button is a true circle (Jason, 2026-12-04).
9. The During Mass card shall have a switch row "Glow", on by default, after Reading line: "A soft halo around the block you are on." (R3.18) (Jason, 2026-12-04).

## R3. The Mass screen

**User story:** As someone following Mass, I want the whole Mass in order on one scroll with nothing in the way, so I always know where we are.

1. The app shall show every part of the chosen Mass, Ordinary and Propers merged, in the order celebrated, as one continuous scroll.
2. The Mass screen shall contain only a title card, the rail, and the text area. The title card stays fixed (it never scrolls with the Mass): it shows the day's title, across its whole width, and under it one narrow row in regular weight with the date and the kind of Mass separated by a dot, for example "Tuesday, Jan 19, 2027 · Low Mass" ("Modern Mass" for the modern Mass), cut short with an ellipsis if it does not fit (Jason, 2026-12-04); the sound button (R8.7), A−, A+ and Settings sit in the top bar above it (Jason, 2026-11-28: the form, date, rank and silence status are left out so the docked card stays small). Where the diagram switch is on, the diagram sits centered below both sides. A pull handle under the card hides the whole card — title, date row and diagram — so only the handle shows under the top bar; while a finger holds the handle the card follows it (slide up to hide, slide down to show) and snaps fully open or closed when let go, and a tap toggles it too (Jason, 2026-12-18).
3. The page shall not scroll. Only the text area shall scroll.
4. No element inside the text area shall open another screen.
5. The app shall show each part's English name, Latin name and posture.
6. The app shall start each line with its speaker and voice icon (aloud, silent or sung), inline at the start of the text, with no column reserved for them. The speaker is the diagram's raised bead with its letter (P, S, C for the cantor or choir, L, D, Sd, ℟ for the people, and a note for Music) in the diagram's color for that person (Jason, 2026-12-05; the people's ALL label became the ℟ bead 2026-12-07; the cantor's Ch became C 2026-12-17).
7. The app shall render text by the conventions in the style guide: bold for the user's words, italic for English, the silent color for silent lines, and red for rubrics.
8. (Removed 2026-12-06, Jason: the one-line key at the top of the Mass; the Key panel, R3.20, stays.)
9. The app shall show a bell line wherever a bell customarily rings, with one or three bell icons leading a short inline label (for example "Elevation of the Host").
10. When the user taps A− or A+, the app shall change the text size in 2 pt steps between 15 and 31 pt, and shall keep the current line in place.
11. Where the kind is High Mass or Solemn High Mass, the app shall mark the parts sung by the priest, ministers or choir as sung, and shall show the Asperges before the principal Sunday Mass.
12. Where the kind is Solemn High Mass, the app shall show the deacon's and subdeacon's parts, with speaker beads D and Sd.
13. Where the Mass offers a choice the parish makes (for example the form of the Penitential Act, the Eucharistic Prayer, the memorial acclamation, the long or short form of a reading, or optional texts), the app shall show a choice control inline, where the choice begins, with one labeled option per alternative; when the user picks an option, the app shall show that alternative in place, keep the current line in place, and remember the pick for the next Mass with that choice.

14. Where the user picks Red text: Brief in Settings, the app shall show each rubric as a short phrase of at most 60 characters with no paragraphs, and shall leave out rubrics that only give background or sources; Verbose (the default) shows the full text (Jason, 2026-11-05).
15. Where the Latin Mass shows Latin and English together, the app shall draw a thin line between them in each text block: across, over and under; down the middle, side by side. In the Season style the line takes the day's liturgical color; otherwise it is grey (Jason, 2026-11-05).
16. Where a mouse is used (the Linux build), dragging with the left button shall scroll the text, the rail and the choice rows as a finger does; the pointer shall be an open hand over the text, the rail and the choice rows, a closed hand while the button is held, and the arrow over the scroll bar, the reading line handles and the title card (Jason, 2026-11-05).
17. Where Collapse silent prayers is on (R2.7), the app shall show each run of lines said silently, with any rubrics between them, as one line "The priest prays silently." in the silent color with the silent icon. Bell lines inside a run stay visible and split it. The up and down buttons treat the collapsed line as one block (Jason, 2026-12-04).
18. The block you are on shall look bold without changing its height: its regular-weight letters are thickened, so its line breaks and height match every other block and the text never shifts when the highlight moves. Its tinted box has no gold bar on its left and is surrounded on all four sides by a soft halo: in Linen, Parchment and Season a deep dark shadow, and in Vespers and Night Chapel a compact near-white glow, with the box slightly lighter than the page (LOCKED by Jason, 2026-12-04); the Glow switch in Settings (R2.9) turns the halo off, leaving the tinted box and thickened letters (Jason, 2026-12-04: real bold made blocks wrap taller, which made the next and previous buttons skip short blocks).
19. The up and down buttons at the top right of the text shall be the same size as the round button at the lower right and spaced by its own 8-pixel gap (Jason, 2026-12-04; 2026-12-18: only one round button stays at the lower right).
20. The key to the marks shall open as a panel that slides up inside the Mass screen from an always-visible handle on the bottom edge of the screen, under the floating lower-right button, which stays where it is above them both. While a finger holds the handle the panel follows it (pull up to open, push down to close) and snaps fully open or closed when let go, and a tap toggles it too; at rest only the handle shows (Jason, 2026-12-04; 2026-12-18: the key button with its close mark and the panel's own drag bar are removed, so both panels work only by their handles). The open key shall show every entry without scrolling and take at most half the screen, ideally about a third, with short entries two to a line; the floating button hides while the key is open. A double tap anywhere on either panel closes it, as a tap on its handle does; only the handle's pill catches touches on the bottom edge (Jason, 2026-12-18).
21. In the modern Mass, the part called Offertory shall be named "Preparation of the Gifts", as in the 2011 Roman Missal, on the rail and in the Library's Parts of the Mass (Jason, 2026-12-04).
22. In the Latin Mass, the part "Gradual and Alleluia" shall be named for what is said that day: "Gradual and Tract" in Lent (from Septuagesima), "Alleluia" in Eastertide, and "Gradual and Alleluia" otherwise (Jason, 2026-12-04).
23. In the modern Mass, the reader shall open the First and Second Reading, and each of their choices, with the Lectionary's announcement for the book cited, for example "A reading from the Book of the Prophet Isaiah.", "A reading from the first Letter of Saint Paul to the Corinthians." or "A reading from the Acts of the Apostles."; the wording for each book comes from a data file (Jason, 2026-12-05).
24. In the modern Mass, a part the parish may leave out (the Entrance hymn and antiphon, the priest's introduction, the Communion antiphon and hymn, the hymn after Communion, the recessional) shall be marked by a small plain heading where it helps (for example "Entrance Antiphon") and the word "OPTIONAL;" in bold italic capitals on its own line at the start of its box, before the speaker bead. Nothing else marks it: no dashed edges, no faded text, no extra red notes (Jason, 2026-12-06).
25. In the modern Mass, the Blessing shall offer the simple blessing and, on the days the Roman Missal gives one, that day's Solemn Blessing (Advent, Christmas, Easter Time, Ordinary Time, Our Lady, the Apostles, and the others), read from the Roman Missal; which days each fits comes from a data file (Jason, 2026-12-06).
26. In the modern Mass, from Easter Sunday through its octave and on Pentecost, the dismissal shall be the two forms with the double alleluia; at Christmas and the Annunciation, the Nicene Creed shall show that all kneel at "and became man", and the Apostles' Creed stays offered; the days come from the same data file (Jason, 2026-12-06; Apostles' Creed kept 2026-12-07).
27. In the modern Mass, Music shall be its own speaker (a bead with a note). A hymn shall be a box in the Music color holding what happens while it is sung (at the Preparation of the Gifts, the priest's quiet prayers; at Communion, the people going forward). If everything inside is silent, the box is one stop for the up and down buttons; if anything inside is said aloud, each line is a stop (Jason, 2026-12-06).
28. The Universal Prayer shall show the priest's invitation, one box for the parish's intentions ("any number are said here"), the people's "Lord, hear our prayer.", and the priest's closing prayer; the Kyrie, Gloria, Sanctus and Agnus Dei shall each offer English or Latin (Greek for the Kyrie); the Preparation of the Gifts shall offer Hymn (the quiet prayers) or Said aloud (Jason, 2026-12-06).
29. Choice pills come in four kinds: normal; Latin or Greek, with a second ring in the style's edge color; seasonal, named for the day (for example "Advent: Solemn Blessing") in the day's liturgical color; and Hymn, in the Music color with a note (Jason, 2026-12-06).
30. In the modern Mass, one Sung or Said pick, shown at the start of the Mass, shall set who leads the Entrance and Communion antiphons, the Responsorial Psalm and the Gospel Acclamation: sung, the cantor (C, sung icon, the cantor at the ambo in the diagram); said, the reader (L, spoken icon, the reader at the ambo). It starts on Sung on Sundays and solemnities and on Said on other days, until the user picks (Jason, 2026-12-07).

## R4. Reading line and rail

**User story:** As someone who loses my place, I want a steady marker and a list of parts, so I can find my place and jump to it.

1. Where the reading line is on, the app shall show a fixed line about one quarter of the way down the text area and highlight the line (or bell line) under it as the current line.
2. Where the reading line is off, the app shall show no line or highlight, and shall still track the current line as the line nearest that position.
3. The app shall let the first and last lines of the Mass reach the reading line.
4. The app shall show a horizontal rail of part names below the title bar.
5. While the current line changes part, the app shall highlight that part in the rail and scroll the rail to keep it visible.
6. When the user taps a part in the rail, the app shall scroll so the part's first line sits at the reading line.
7. The current line shall be addressable by a stable line ID, so that a later listening mode can move it.

## R5. Sanctuary diagram and your posture

**User story:** As a learner, I want to see where the priest and servers are, where the missal is, and what I should be doing.

1. The diagram shall show the altar, the priest (with the direction he faces), the servers, and the missal's position. For the Latin Mass it shall also show the steps, credence table and altar rail, and for Solemn High Mass the deacon and subdeacon. For the modern Mass it shall show the chair, ambo, credence table and reader.
2. Attached to the left of the diagram, the app shall show a small side-view figure of your posture: standing, sitting, kneeling, or walking (kneeling with an arrow to walking, for going to Communion). The people's ℟ bead (as in the Mass text) sits above the figure and the posture's name below it; the three are centered top to bottom as one group, with equal space above and below (Jason, 2026-12-05).
3. Each line shall carry a diagram position and your posture, inherited from its part unless the line changes them.
4. (Removed 2026-12-04, Jason: the floating diagram.)
5. (Removed 2026-12-04, Jason: minimizing the floating diagram.)
6. (Removed 2026-12-04, Jason: the diagram in the text.)
7. Where the diagram switch is off, the app shall show no diagram.
8. Where the diagram switch is on, the app shall show the diagram for the current line in the title card, centered below its two sides (R2.2), with no box shadow.
9. (Removed 2026-12-04, Jason: dragging the diagram between the title card and the Mass.)
10. The diagram and posture figure sit on their own light tint of the theme's accent color, in the title card, so they stand apart from what is around them.
8. Diagram captions shall scale with the text size.
11. The speaker beads in the Mass text shall look the same as the diagram's and take the same colors in every style (Jason, 2026-12-05).
12. Each role has one fixed color, never changed by a style or season, with a slightly lighter value on dark styles (except the priest and the people, which stay the same): Priest #9E2A3A (muted crimson), Deacon #7A5C1E, Subdeacon #AA7300, Servers #1D0BA8, Reader #586E00, Cantor #7B397B, Music #A739A7, People #155E75. Color says who, shape says how: the spoken, silent and sung icons take the speaker's color (Jason, 2026-12-06). The people's own words are in a slightly darker teal, #0F4A5C, on light styles (Jason, 2026-12-07).

## R6. Liturgical calendar

**User story:** As a Catholic, I want to see the seasons and feasts and open any day's Mass, so I can read ahead or catch up.

1. The app shall compute the celebration for any date from calendar rules, separately for each form.
2. The calendar shall cover at least the whole previous year through the whole next year.
3. The app shall show a month view in which each day is tinted by its season, with a dot in the vestment color on days with a feast or memorial.
4. When the user taps a day, the app shall show its celebration, rank and color, with a button to open that day's Mass.
5. The app shall show a timeline view listing every Sunday, solemnity, feast and memorial in date order, grouped under season headings, starting at today.
6. When the user opens a past or future day's Mass, the app shall show it as it would appear on that day.
7. The calendar shall use the United States calendar for the modern Mass in v1.
8. The timeline shall have two switches under the year (Jason, 2026-11-27): "Key days | Every day" (Key days lists Sundays and the higher feasts as in item 5; Every day lists every date) and, for the Latin Mass only, "English | Both | Latin" for the day titles, where Both shows the English title on the left half of each row and the Latin on the right. Both are sliders, the same height as Month | Timeline. They start on Key days and English, and the app remembers the choice. Tapping a row still opens the day's "Open this Mass" card. The month view has an "English | Latin" slider for the Latin Mass in the same place and size as the timeline's title slider (no Both), switching the picked day's title; it is remembered too (Jason, 2026-11-27).
9. The month view shall follow the finger left and right to the previous or next month, as the timeline scrolls; the arrows stay and slide it too. Tapping the month and year title shall open a year grid (2000 to 2100) whose chosen year wears the theme's colors and shape; picking a year shows the same month in that year (Jason, 2026-12-04).

## R7. Library

**User story:** As a learner, I want to read what each part of the Mass means and learn common prayers, outside of Mass.

1. The app shall offer a Library, from the main menu (R21) and from Settings, with: Parts of the Mass and Prayers in v1; Hymnal and Saints and feast days in v2; the Rosary (R23); other devotions in v2; Catechism later.
2. The app shall show shelves that are not yet available as "coming later" and shall not open them.
3. Parts of the Mass shall have one entry per part, each with an image, English and Latin names, what the part is, what the user does, and how it differs between the two forms.
4. Prayers shall include at least: Sign of the Cross, Our Father, Hail Mary, Glory Be, Apostles' Creed, Act of Contrition, Hail Holy Queen, Prayer to St Michael, the Fatima Prayer ("O my Jesus"), the Rosary closing prayer ("O God, whose only-begotten Son"), the Memorare, the Angelus, the Regina Caeli, the Guardian Angel Prayer, the Anima Christi, Grace before and after meals, Eternal Rest, Come Holy Spirit, the Morning Offering, and the Acts of Faith, Hope and Love.
5. The app shall show each prayer in English, Latin (where a traditional Latin text exists), or both, using the Latin display modes.
6. The app shall let the user search the Library by English or Latin name.
7. *Withdrawn 2026-12-13 (Jason): prayers are no longer read aloud, in Latin or English, and the app ships no voices (task M21).*
8. *Withdrawn 2026-12-13 (see 7).*
9. *Withdrawn 2026-12-13 (see 7).*
10. *Withdrawn 2026-12-13 (see 7).*

## R8. Auto-silence (Mute Phone)

**User story:** As a churchgoer, I want my phone to go silent during Mass without my remembering, so it never rings in church.

1. Auto-silence shall have three modes, kept until the user changes them, whether or not the app is running: **Off** (the phone's own sound), **On** (silenced), and **Scheduled** (silenced during the scheduled times, sound the rest of the time). Settings shall have an Auto-silence panel to choose the mode.
2. Where the mode is Scheduled, the app shall provide a scheduler to create up to 10 times, each with days of the week, a start time and an end time (for example, Sundays 6:00 a.m. to 1:00 p.m.). Settings shall list every time, one per line. The scheduler names each time (Time 1, Time 2…) and checks every change simply, without merging or guessing: an end at the same minute as the start is refused; an end before the start asks whether the time really runs into the next day (and how many hours); and a time that would overlap another is refused with a message naming the other time. A refused change leaves the time as it was; a new time starts with no days, so it overlaps nothing until a day is picked.
3. Silencing shall be done once, at the moment it starts: the app first saves a snapshot of the phone's sound settings (a small file on the phone: Do Not Disturb, ringer mode and each volume, the alarm volume included), then mutes them all, alarms included. After that the app shall not watch the phone: sounds the user turns back on with the phone's own controls are left alone.
4. Turning the silencer off shall put every setting back to the snapshot and delete it. If the phone was already muted when the silencer started, the snapshot is muted, so nothing changes. If the silencer is started while it is already on, the first snapshot is kept.
5. The silencer starts when the mode becomes On, or when a scheduled time starts (mode Scheduled), or when the mode becomes Scheduled during a scheduled time. It is turned off when the mode becomes Off, or when a scheduled time ends (mode Scheduled), or when the mode becomes Scheduled outside a scheduled time.
6. Opening or closing the app, restarting the phone, or changing the time shall not change the mode or the sound: an On silence stays on, and the schedule keeps running.
7. The Mass screen shall always show a sound button in the title bar, to the left of the A− button. Its icon shall show at a glance: sound on (a speaker with sound waves); silenced (a speaker crossed out); or silenced by the schedule (a speaker crossed out with a small clock). Under the row of buttons, the Mass screen and the home screen shall show the same thin status (one self-contained widget, so a future overall home screen can show it too): "Phone currently silenced" with the scheduled time's range on the next line (such as "9:00 AM–10:30 AM") during a scheduled time, or without a range when silenced with the button; "Next scheduled silence today," (or the weekday) with the range on the next line when the schedule is on but not running; and "No scheduled silence" otherwise. It may wrap at larger text sizes, but never inside the range. When a scheduled time starts or ends while the app is open, the app shall also say so in a pop-up, since the phone's notification is easy to miss inside the app; only while the app is in front (a change that happens while it is in the background gets no pop-up, then or on return; the notification shade has it), and a new pop-up replaces any still open, so they never pile up.
8. The sound button is a toggle that always overrides the schedule; the mode is one of Off, On or Scheduled, never two at once. When the phone has its sound (mode Off, or mode Scheduled outside a scheduled time), tapping it shall set the mode to On at once, with no question (so it also works as a panic button when the phone makes a noise during Mass).
9. When the phone is silenced (mode On, or mode Scheduled during a scheduled time), tapping it shall ask "Turn on the sound?" with two choices, **Turn on sound** and **Cancel**. Turn on sound sets the mode to Off. To go back to Scheduled, the user picks it in Settings; the times are still there.
10. Changing the mode shall never change or clear the scheduled times. Times can be removed only on the scheduler screen (each time's Remove, and a "Remove all times" button that asks first).
11. Where the mode is Scheduled, when a scheduled time starts and when it ends, the app shall post a notification with the app's icon in the status bar and its full chalice-and-host icon beside the text ("Missal silenced your phone until 1:00 PM" / "Missal turned your sound back on"), every time, whether the app is open, in the background or closed, and whatever brought the change about. The notice has no sound of its own, and the start's notice is posted only after everything is muted. When the app is open it also shows its own pop-up (R8.7); the two are separate. If the user has not allowed notifications, silencing still works and Settings says notifications are off.
12. If the operating system denies permission to change the sound settings, then the app shall explain how to grant it and shall not fail silently.
13. Where the mode is Scheduled, the app shall never leave the phone silenced after a scheduled end time.
14. When the user taps the thin status (R8.7) on the Today screen, the app shall open the scheduler screen that lists every scheduled time (R8.2); Back returns to the Today screen. The status sits on the Missal card under the day's details, with a small square schedule button beside it that opens the same list. The Mass screen shows no status line, so nothing interrupts a Mass in progress; the sound button still shows whether the phone is silenced (Jason; approved 2026-11-22, PR #66; moved 2026-11-28).

15. **Mute Phone (Jason, 2026-11-30).** The feature is named **Mute Phone** wherever the user sees it (the Settings panel, the scheduler screen's title, the Missal card), with the same three modes **On**, **Off** and **Scheduled**. "Mute" replaces "silence" in the wording below; the notifications (R8.11) keep their text. Where R8.15–R8.21 differ from R8.5, R8.7 (the status wording) or R8.12, these win.
16. **One check, rerun from the start on every event.** The app shall decide the phone's mute and the Missal card's message with one check (Jason's flowchart, design §8.4), run again from the start whenever: the app starts or comes back to the front; a scheduled time starts or ends; the user changes the mode or any time; or permission is granted or taken away (noticed when the app opens or comes back, or at the next scheduled start or end).
17. **Permission missing forces Off.** If the phone has not given the app permission to change its sound (Do Not Disturb access), the app cannot mute or unmute the phone. Then, if the mode is On or Scheduled, the app shall set it to Off and keep it Off; it shall never erase the saved times. While the app is in front it shows a pop-up, **"Mute forced off"**, when the mode was On, or Scheduled during a scheduled time; with the app closed, the same news goes in a notification. The pop-up has an **Allow** button beside OK that opens the phone's Do Not Disturb access page, and it shows on whichever screen is open, Settings included. When permission comes back, the mode the user had chosen returns (Jason, 2026-12-05).
18. **The app unmutes only what it muted.** Whenever the check says the phone should have its sound, the app restores the sound settings it saved (R8.4) only if the app itself muted the phone; a phone muted by the user is left alone. This holds in every mode, Off included.
19. **The Missal card's message** (replaces R8.7's three wordings on the Missal card), at most two lines (a time range always on its own line, never broken):

    | Permission | Mode | Scheduled times | The phone | Message | Button beside it |
    | --- | --- | --- | --- | --- | --- |
    | Yes | On | any | muted | "Mute is On" | schedule |
    | Yes | Scheduled | one running now | muted | "Mute is scheduled" / "Phone is muted now" | schedule |
    | Yes | Scheduled | next one later | unmuted (if the app muted it) | "Mute is scheduled" / "Next: Sunday 6:00 AM–1:00 PM" ("today" for today) | schedule |
    | Yes | Scheduled | none | unmuted (if the app muted it) | "No scheduled mute times" | schedule |
    | Yes | Off | one running now | unmuted (if the app muted it) | "⚠ Scheduled mute ignored" (caution color) | "Turn on" |
    | Yes | Off | next one later | unmuted (if the app muted it) | "Mute schedule ignored" | "Turn on" |
    | Yes | Off | none | unmuted (if the app muted it) | "Mute is Off" | schedule |
    | No | Off (user's choice), or On forced off | any | unchanged | "Mute is Off" | schedule |
    | No | Scheduled forced off, a time running now | | unchanged | "⚠ Scheduled mute failed" (warning color) | "Allow" |
    | No | Scheduled forced off, next time later | | unchanged | "⚠ Future mute schedule off" (caution color) | "Allow" |
    | No | Scheduled forced off, no times | | unchanged | "Mute is Off" | schedule |

    "Forced off" is remembered until permission returns or the user picks a mode, so the warning stays after the pop-up. The two colors come from the style's tokens: warning (red family) and caution (olive gold).
20. **The button beside the message** is a small button in the style's control face (Jason chose a word over an icon, 2026-11-30): **schedule** (the existing square icon button; opens the scheduler, as R8.14); **"Turn on"** (spoken "Turn on the mute schedule"; sets the mode to Scheduled at once, then the check reruns); **"Allow"** (spoken "Allow Missal to mute the phone"; opens the phone's Do Not Disturb access page; the check reruns when the user comes back). The message beside it says what is wrong, so the word says what the tap fixes. Tapping the message text does what its button does. The message keeps its two lines with the slightly narrower room.
21. **The scheduler screen** shall show the mode at its top (On, Off, Scheduled), so the times are never edited without seeing whether they are in use.

Note (v2, iPhone): iOS does not let apps change the sound mode. On iPhone, R8 will be met by a one-time guided setup of a Focus schedule and Shortcuts automations (see design §8.1).

## R9. Offline content

**User story:** As someone in a church with no signal, I want everything stored on my phone.

1. The app shall work with no network connection for every feature in v1.
2. The app shall store texts by celebration, not by date, and shall compute dates from calendar rules.
3. The app shall install with complete content packs for both forms: the Ordinary, Propers and readings for the whole year (all three Sunday cycles and both weekday cycles for the modern Mass).
4. Each content pack shall carry a version, and the app shall show pack versions and sources in an About screen.
5. The installed size of text content shall stay under 30 MB.
6. The content-pack format shall allow a later version of the app to download updated packs (update checks are v2).

## R10. Accessibility and comfort

1. The app shall meet WCAG 2.1 AA contrast for all text in light and dark themes.
2. The app shall follow the phone's light or dark setting.
3. Touch targets shall be at least 40 px.
4. The app shall not rely on color alone: silent, aloud and sung lines each carry an icon.
5. The app shall keep the screen awake while the Mass screen is open (user can turn this off).

## R11. Content integrity and licensing

1. The app shall record the source and license of every text, image and icon in its content packs.
2. Licensed texts (current English Mass texts, US Lectionary, hymnals) shall be kept in separate content packs from code and public-domain texts.
3. The app shall not be publicly released with a licensed text until that license is granted (see backlog, Release prerequisites).

## R16. Start-up splash

Numbered after the P2 items so their numbers stay. Approved by Jason 2026-11-07.

**User story:** As someone opening the app, I want a short, calm title screen that says what the app is and who made it.

1. When the app starts, it shall show one splash screen on the splash navy: the chalice under slowly turning beams of light, the word MISSAL, and under it the tagline "Two Forms. One Mass. One App." in italics.
2. Near the bottom, the splash shall show the maker's line: the word FROM, the Quinidore Labs sun mark, and QUINIDORE LABS.
3. The splash shall show the app's version ("Version X (build N)") at the very bottom, under the maker's line and smaller than it. The build number N is the project's own reference number, for matching what Jason is looking at to our conversation: one number kept in the source code (the file `BUILD_NUMBER`), starting at 1, that every pull request raises by 1 (a CI check fails a pull request that does not), so a phone's APK and a computer's build of the same code show the same number (Jason, 2026-12-05). The splash shows, where the version was, one line: "Build N, Android version code V" on the phone, or "Build N, Local Linux version" on a computer. About shows, under "Missal" and "Beta" and above Content, two lines in a fixed format: "Build number: N", then "Android version code: V" on the phone or "Local Linux version" on a computer. The APK file is named `missal-build-N.apk` (phones), with `missal-build-N-emulator.apk` beside it for the emulator (2026-12-13). N is display only: Android's version code V works as before, and the GitHub run number appears nowhere else. Every message about a build, from Claude or any other agent, names it only by this number.
4. The maker's line shall fade in shortly after the chalice and MISSAL appear.
5. The splash shall last about 3 seconds and then fade into the app; when the user taps it, the app shall skip it.
6. While the phone's "remove animations" setting is on, the splash shall show everything at once with still beams.
7. A screen reader shall read the splash as "Missal. Two Forms. One Mass. One App. From Quinidore Labs."
8. The app icon on the home screen shall stay the chalice. The Quinidore Labs sun mark is the maker's mark, not the app's icon.
9. On Android 12 and later, the phone's own brief start-up screen shall keep showing the app icon (the chalice) on the splash navy.

## R17. Listen mode

Numbered after R16. Drafted 2026-11-15 from Jason's Q&A answers; approved by Jason 2026-11-22.

**User story:** As someone following Mass, I want the phone to listen and keep my place for me, word by word, so I never have to hunt for where we are.

1. The Mass screen shall show an ear button in the title card's button row. Tapping it shall turn listen mode on or off, as simply as the sound button (R8.7), so the user can start Mass as usual and switch listening on or off at any time without leaving their place (Jason, 2026-11-17; approved).
2. The ear button shall show what the listener hears, apart from where it is: the ear pulses whenever it detects any sound; a red question mark joins the pulsing ear while it hears sound it cannot understand; and a still ear with three small horizontal dots beside it means it hears nothing right now (Jason, 2026-11-15). While the phone's "remove animations" setting is on, the ear shall not pulse; it shows a small sound mark instead.
3. The first time listen mode is turned on, the app shall ask for the microphone. If the user refuses, the app shall explain how to allow it and shall turn listen mode off, never failing silently.
4. The app shall do all listening on the phone, with no network. It shall never record, keep or send the sound it hears.
5. The listener shall listen only for the Mass on the screen (that day, form and kind, with the parish choices made in R3.13). For the Latin Mass it shall also follow the readings when they are read again in English before the sermon.
6. **Following** (the default when listen mode turns on): as each word is heard, the app shall highlight it, and shall scroll so the line being heard sits at the reading line (R4.1). The highlight shall follow the words as they are heard, not run ahead of them.
7. **Free scrolling:** when the user scrolls the text by hand while following, the app shall stop moving the text and keep listening. Scrolling never tells the listener where the Mass is.
8. While free scrolling, the app shall show a Confirm button at the far right of the line the listener thinks is current. Tapping Confirm shall return to Following.
9. While free scrolling and the listener's current line is off screen, the app shall show an arrow at the top edge (when that line is above) or the bottom edge (when it is below). Tapping the arrow shall scroll to that line, so two taps (arrow, then Confirm) always return to Following.
10. If the listener cannot choose between two or more places, the app shall show an arrow to each in a second color, and Confirm on one shall settle it.
11. The content build shall mark every line whose words occur more than once in that Mass (for example "Dóminus vobíscum", "Et cum spíritu tuo", "Amen", "Orémus") and shall list them in a build report. The listener shall never move to a marked line on its words alone; it needs the words around it to point to one place.
12. The listener shall search forward from where it is first. It shall move back to an earlier place only on a longer run of words found nowhere else.
13. While nothing is heard, or only silent prayers are being said, the listener shall stay on the last line it heard and pick up at the next part said aloud. In the Latin Mass the bells (R3.9) may serve as a cue.
14. If the listener is in the wrong place, it shall correct itself within about 10 seconds of clear speech from a line found only once in that Mass. There is no manual override; a listener that stays wrong is a fault to fix.
15. The listener shall use the priest's sung lines (such as "Dóminus vobíscum" or the start of the Gloria) where it can. Following the choir's chant is not required in v1.
16. Listen mode shall never change the phone's sound or the auto-silence mode (R8).

## R18. Speaker mode (practice)

Drafted 2026-11-15; approved by Jason 2026-11-22. Revised 2026-11-27 for the phone's built-in voices (R18.6, R18.12–R18.15, R18.18); revision approved 2026-11-29. Note 2026-12-05: Speaker mode will use the app's own voices of R20, not the phone's; R18.6 and R18.12–R18.15 are rewritten for them before Speaker mode is designed. Note 2026-12-13: those voices are removed (R20), so Speaker mode needs a new speech route before it is designed.

**User story:** As someone learning the Mass, I want the phone to read the Mass aloud with each word highlighted as it is spoken, so I can practice the responses and learn Church Latin.

1. Speaker mode shall be started from the Training section of the app's main menu (Missal, Training, Prayer Library), as an entry such as "Hear the Mass spoken", never from the Mass followed in church, so it cannot start by accident during a live Mass (Jason, 2026-11-17). The main menu is built first, before Speaker mode. Approved by Jason, 2026-11-17.
2. (Approved by Jason, 2026-11-17.) When the user starts Speaker mode, the app shall first warn: "You are in Speaker mode. The app will speak aloud and act out a Mass. Use it for practice only, never during a live Mass." with **Start practice** and **Cancel**.
3. While Speaker mode is on, the Mass screen's bottom row shall keep its buttons (the formatting key, the diagram and the reading line) and add one button in a single spot that shows Pause while the app is speaking and Play while it is paused (Jason, 2026-11-17). Play starts reading at the line at the reading line.
4. The app shall read the Mass aloud in order, and shall highlight and scroll word by word exactly as Following does (R17.6).
5. The app shall read every spoken line, including the silent prayers unless R18.7 turns them off, and never a rubric. Sung lines are spoken, not sung, in v1.
6. Each speaker shall have its own voice: Priest, Deacon, Subdeacon, Reader, Server and People. The Latin voices are the phone's own built-in voices in Catalan, Spanish and Romanian (Jason, 2026-11-27; Italian and Indonesian dropped 2026-11-29), which read Church Latin well from a respelling (R18.12): the phone's real male voices in those languages, its female voices, and each female voice lowered to a man by the presets in R20.5.
7. Settings shall have a switch "Read the silent prayers", on by default; when it is off, the app shall skip the lines said silently (Jason, 2026-11-15).
8. Settings shall have a switch "Read the people's parts", on by default. When it is off, the app shall pause for the people's lines, highlighting their words at a speaking pace, so the user can say them.
9. The Latin Mass shall be read in Latin, in the Church Latin pronunciation, slowly and with every vowel sounded, never rolling the R, keeping each word distinct and pausing only at punctuation. The modern Mass shall be read in English.
10. Speaker mode shall work with no network.
11. Leaving the Mass screen shall stop the reading.
12. The Latin speech shall be made on the phone from the text, so any Latin text in the app can be read aloud, the Propers included, not only lines recorded in advance (Jason, 2026-11-17). The app shall give the phone's voice a respelling of the Latin in that voice's own language, made by our Church Latin rules, so it sounds Church Latin; for example, a language that reads every C as "ch" gets "cum" and "Kyrie" spelled with a K (Jason, 2026-11-27).
13. The Latin speech shall be repeatable: the same line in the same voice shall sound the same every time on a phone, with the accents and pronunciation of our Church Latin rules and a pause at each comma and full stop. The phone's voice sets its own word lengths; a phone update may change a voice slightly.
14. Settings shall have a Latin Mass voices page (Jason, 2026-11-17) where the user chooses: a voice for the Priest, from the male voices only (real or lowered); a voice for the respondent (the Server); and a voice for the People: any one voice, or All voices, a group voice made of every listed voice speaking together in step (Jason, 2026-11-17). The page lists only the voices this phone has in those languages. By default the Priest takes the first male voice in the order Catalan, Romanian, Spanish, preferring a real male voice to a lowered one, and the Server the next one. A reverb slider sets the echo. Deacon, Subdeacon and Reader take default voices unlike the Priest's. Each choice can be heard from the page before it is kept.
15. The All voices group shall keep its voices in step: every voice starts each sentence together, and each word is fitted to one shared length using the word positions the phone reports, so the people speak in unison (Jason, 2026-11-27). The group sounds set back from the listener, with more reverb than a single voice. Its voices are the Catalan and Romanian men and the Catalan and Romanian women (Jason, 2026-11-28, sample version 4b, less the Italian man dropped 2026-11-29); more low men made it sound heavy and robotic.
16. The reverb slider on the Latin Mass voices page shall run from none, for plain language practice, to a large church; it shall apply to every voice (Jason, 2026-11-17).
17. The speech shall be made one sentence at a time, never a word at a time and never a whole text block at a time; how text is split into blocks on screen is a display choice and shall not change how it is spoken (Jason, 2026-11-17).
18. Each word shall be highlighted as it is spoken, timed from the word positions the phone's voice reports, or, where it reports none, from the pauses between words in the sound it made; the highlight shall start afresh at each sentence, so it can never drift further than one sentence (Jason, 2026-11-17).
19. The next sentence shall be made while the current one plays, so there is no gap between sentences beyond the pause the rules call for.
20. Speaker mode for the Latin Mass shall be built in two phases (Jason, 2026-11-17). Phase A: spoken Latin for Low Mass and High Mass (the High Mass's sung parts spoken, as R18.5 says), with the Latin Mass voices page (R18.14) and its reverb, then tested until the voices and settings work. Phase B: singing for High Mass and Solemn High Mass, starting with finding the Gregorian chant scores; its requirements are written after Phase A is tested. In Phase B, a Proper without a usable score may fall back to a simple psalm tone fitted to its text; the Propers need not be note-perfect at first (Jason, 2026-11-17).
21. While the app is speaking, the user shall not be able to scroll: the app knows where the Mass is and keeps the spoken word in view. Pause is the only way to stop it (Jason, 2026-11-17). Unlike Listen mode (R17), there is no free scrolling while it runs. While paused, the user may scroll freely; Play snaps the screen back to the spoken place and carries on from there (Jason, 2026-11-17).
22. The bottom row shall also have Back and Forward buttons beside Play/Pause (Jason, 2026-11-17). A tap on Back restarts the current sentence, and a second quick tap goes back one more; a tap on Forward skips to the next sentence. Pressing and holding either one shall wait about 0.6 seconds, so a tap is never mistaken for a hold, and then move one sentence every quarter second, back or forward, until it is released; the highlight follows each jump, and speech carries on from the sentence reached on release.
23. While paused, the user may tap any line and press Play to start speaking from that line, so a single prayer can be practiced without stepping through what comes before it (Jason, 2026-11-17).

## R20. Speech files and size

*Withdrawn 2026-12-13 (Jason): prayers are no longer read aloud, in Latin or English, and the app ships no voices (task M21). The eight voices, the sherpa-onnx engine and their files are removed; git history keeps the old text (Build 10).*

## R19. Testing with recordings

Drafted 2026-11-15; approved by Jason 2026-11-22.

1. The listener shall be testable on the Linux build with a recording file in place of the microphone, so a YouTube Mass saved on the Beelink can be played through it.
2. A test tool shall run a recording through the listener and report, minute by minute, the line it followed; it shall score how much of the Mass it followed in order, how often it jumped back, and how long it could not match.
3. A recording may come with a few checkpoints (the time a part begins, such as "Gloria at 12:34"); the tool shall then also report how far off the listener was at each one.
4. The pool shall start with four recordings (a modern Mass in English, a Low Mass, a High Mass and a Solemn High Mass) and grow toward about forty. The repository keeps only the list of links and checkpoints; the recordings stay on the Beelink.

### Feasibility (5 = no problem, 0 = impossible)

| Capability | Score | Why |
| --- | --- | --- |
| Word-by-word highlight and scrolling (shared by R17 and R18) | 5 | Every line already has a stable ID (R4.7). |
| Two modes, Confirm and arrows, repeated lines marked by the build | 5 | Screen work plus a build step. |
| Listening to spoken English | 4 | The phone's own recognizer, matched against known text. |
| Listening to spoken Latin | 3 | A Latin speech model exists; untested in a church. |
| Keeping place through a silent Low Mass Canon | 2 | Nothing to hear; it holds its place and picks up at the bells. |
| A noisy, echoing church | 3 | The recording tests will measure it. |
| Speaking English, a voice per speaker | 4 | The app's own engine and English voices (R20); word timing needs care. |
| Speaking Church Latin | 4 | Kokoro and Piper voices with our Latin word list; Jason passed eight voices by ear on the Beelink (2026-12-05). |
| Making speech on the phone | 4 | sherpa-onnx has an official Flutter plugin; speed on a real phone is not yet measured. |
| Latin Mass voices page (Priest, Server, People) | 5 | A Settings page with a Play button for each choice. |
| People as a group voice, in step, with reverb | 3 | Each phone voice is fitted to a shared sentence length; looser than round 23's word-by-word sync. |
| Reading the Library prayers, one or two voices (R7.7–R7.9) | 4 | Our engine plus screen work; no highlight. |
| Same sound every time | 5 | Our own engine and files on every phone, randomness off. |
| Chant, both modes (later) | 1 | Research territory. |
| Recording test tool on the Linux build | 4 | |

---

## R21. Main menu

**User story:** As a user, I want one starting point that separates following a live Mass from training and from the Library, so each is easy to find.

Status: **approved** by Jason · 2026-11-22 (PR #66). Built before speaker mode (R18).

1. When the app starts, after the splash (R16), the app shall open the main menu.
2. The main menu shall show, centered down the page: the chalice, the word MISSAL, today's date and today's celebration title for the chosen form; then five buttons of equal size, in this order: **Missal**, **Training**, **Library**, **Settings** and **About**; and, at the foot, an **Exit** button (Jason's mock-up 3, 2026-11-22).
3. When the user taps Missal, the app shall open the Today screen (R1), which keeps its Calendar, Library and Settings buttons.
4. When the user taps Training, the app shall open the Training screen, which lists **Hear the Mass spoken** (speaker mode, R18), **Responses**, **Latin primer** and **Quizzes** (see the backlog). Until each is built, it shall show as "coming soon" and shall not open.
5. Speaker mode shall be started only from Training, never from the Mass screen. Listening mode (R17) shall stay a switch inside the Mass screen, not a main-menu item.
6. When the user taps Library, Settings or About, the app shall open the Library (R7) exactly as it is today (its shelves, each an icon followed by a title and description), the Settings screen (R2) or the About screen.
7. When the user taps Exit, the app shall close.
8. Android's Back shall go up one level at a time: from the Mass screen (normal or listening) to the Today screen, from the Today screen to the main menu, and from any screen reached from the menu back to the menu. Every screen below the menu, the Today screen included, shall show a back arrow at its top left that does the same. On the main menu, Back shall close the app.
9. The app shall not show a shortcut button to the main menu in v1; a shortcut is later polish.
10. The main menu shall follow the chosen theme and text size, and shall give every button a spoken label for TalkBack.
11. The main menu, Training, the Library (and its Prayers and Parts of the Mass pages), the Calendar and the Today screen shall show a settings gear at the top right that opens Settings. The menu keeps its Settings button as well; the Mass screen keeps its own gear; About has none (Jason, 2026-11-27).

**Feasibility** (5 = no problem, 0 = impossible)

| Capability | Score | Why |
|---|---|---|
| Menu screen with five buttons and Exit | 5 | Plain Flutter screen in a new `app/lib/features/menu/` folder. |
| Today's date and title on the menu | 5 | Read from the calendar already in the content pack. |
| Opening on the menu after the splash | 5 | One change to the app's first screen. |
| Exit button | 5 | Flutter's standard call to close an Android app. |
| Training screen with four "coming soon" items | 5 | A short list screen. |
| Back one level at a time, with a back arrow on Today | 5 | Android's normal behaviour once the menu is the first screen. |

## R22. Theme materials and ornaments

Status: **approved** by Jason · 2026-11-27. Built before the voice work (Jason). Mock-ups approved by Jason 2026-11-27: https://claude.ai/artifact/CmfeMzxuV6CKZe55UN6riu (art in the project files, `theme-redo/`).

**User story:** As a user, I want each theme to feel like a real material, such as cloth, linen or paper, with a few simple ornaments, while the text stays easy to read.

1. The app shall keep its five themes, Linen, Parchment and Season (light) and Vespers and Night Chapel (dark), and shall draw each one as in the approved mock-ups: colors, line weights, shading, textures and ornaments.
2. Every card, button, two- or three-way switch and chip shall take its look from the chosen theme through one shared surface, so a theme looks the same on every screen.
3. Each theme shall have its own surface: Vespers, woven navy cloth; Linen, woven linen; Parchment, fine paper grain; Season, soft paper tinted with the day's color; Night Chapel, dark grain. Cards and buttons shall look slightly raised, with a gold double border; selected switch segments shall look pressed in.
4. Corner ornaments: Season shall show the season's branch in all four screen corners, in the screen's own corners, smaller (about 78 by 70 pixels), drawn in front of the cards (the card keeps the same place and width as in the other themes and has no branches of its own) and at the same place on every screen (Jason, 2026-11-27; moved to the true corners 2026-11-28); Parchment shall show red-berry curls in the two top screen corners; Linen shall show small brackets in the feast card's corners; Vespers shall show a small gold embroidered quatrefoil and cross, with running-stitch trails, in each card corner, and its Begin Mass button shall have a stitched border like Linen's (Jason, 2026-11-28); Night Chapel shall show none.
5. Season shall pick its branch by season: Ordinary Time, olive; Advent, evergreen; Christmas, holly; Lent, thorns; Gaudete and Laetare Sundays, rose; Easter, lily; Pentecost, flames; feasts of martyrs, palm; Requiem Masses, cypress.
6. Where the theme is Season, the feast card and the selected switch segments shall take the day's liturgical color. Vespers keeps its fixed navy and red palette: its feast card and selected segments are always red (Jason, 2026-11-27). Parchment's ribbon and every theme's color dot shall take it too. The colors (main surface, deep shadow) are: red #70242B, #350B12; green #24513E, #10251D; violet #50335E, #27172F; white and gold #65503A, #30241B; rose #74434E, #3F222C; black #292727, #101010. Borders stay antique gold #C79A50.
7. The Begin Mass button and the dividers shall carry a small mark: Vespers and Night Chapel, a dark four-pointed star; Season, the season's small picture (olive, evergreen, holly, thorns, rose, lily, flames, palm or cypress); Linen, a gold cluster of four diamonds; Parchment, a red four-pointed star. The Missal start screen shows no crucifix in any style (Jason, 2026-11-28; the earlier crucifix under Begin Mass is removed).
8. Any theme may have one optional watermark picture, drawn behind all text and controls; it shall never cover a control or take a tap. Night Chapel's watermark shall be a lit Gothic window low in the middle, a little above a candle near each bottom corner, pinned as separate pieces so they do not stretch on taller phones. Parchment's watermark shall be an old paper sheet stretched to fill the whole screen, 60% see-through. Every style shall also show a picture along the foot of the Missal start and Calendar screens, there at once (no fade) and half see-through: Linen, an altar cloth with the IHS monogram; Season, the season's picture (Advent wreath, Nativity, empty tomb, rose, cross with purple cloth, martyr's crown, Chi-Rho, Holy Spirit dove, cross with cypress), chosen by the same rule as its branch; Vespers, a gold embroidered chalice and host with wheat and vines; Parchment, Jason's open Missal on its stand, drawn as pencil and watercolor on the paper with pale washes to each side; Night Chapel, Jason's votive candles glowing out of the dark between the window's candles. A foot picture never takes more than the bottom quarter of the screen (Jason, 2026-11-27; Parchment and Night Chapel added 2026-11-28). On Season, the Begin Mass marks shall be Jason's small picture for the season, flipped on the right.
9. Textures, ornaments and watermarks shall be hidden from TalkBack, and all text shall still meet WCAG AA contrast (R10.1).
10. The themes shall keep the app's present fonts (EB Garamond for text, Source Sans 3 for small labels), so text size works as it does now (Jason, 2026-11-27).
11. On the Mass screen, the theme's surface texture shall show, but not its screen corners or watermark, so the long scrolling text stays clean; Parchment's paper watermark is the exception and stays. The Mass screen's top row is laid out exactly like the Missal screen's: back arrow, name, then sound, smaller and larger text, and Settings as plain icons, the gear in the same place. Its lower-right buttons and the options of every choice (such as alternative readings), picked or not, wear the theme's control material, texture and shading. A standard top bar (back arrow, the screen name "Mass" centered, sound, text size, Settings) always shows; below it the day's title sits alone on the theme's feast card, with the style's card corners, and the diagram when it is docked there; the day's details and the silence status are left out so the card stays small (Jason, 2026-11-28). Parchment's paper fills the whole screen, and a plain bar in the page's color covers it behind the standard top bar. The diagram's people are satin-finish beads with a soft shadow and a larger facing arrow, and the posture figure has the same finish. Tall panels keep their light to about 18 px at the top and, at the foot, rise faintly then drop into shadow. The text size buttons also scale the parts rail, the choice options, the title card, the day card at the start, the key panel and the diagram (which starts 1.3 times larger and grows almost as fast as the text, up to 85% of the screen width); the rail and option buttons keep their height and only grow wider. Only the highlighted text block, the one you are on, looks bold, by thickened letters that keep its height (R3.18); all other Mass text, the words of consecration included, is regular weight (the consecration stays in capitals, and the people's words keep their color); round up and down buttons at the top right of the text, sized and spaced like the lower-right buttons (R3.19),, above the shortened scroll bar, step to the previous or next text block (anything spoken, sung or prayed silently, skipping rubrics); sliding the reading line leaves the text where it is. The parts rail's buttons wear the theme's material on its light strip. On every screen, stock buttons, chips, radios and switches take the theme's material, Settings groups and the Training and Library lists sit on textured panels with the gold edge, the schedule's times sit on the theme's cards, and every top bar is 60 px tall with one full-width line under it, in the style's own line color but the same weight and place on every screen. The style swatches in Settings show the style's page color and pattern, its first letter in its own font, and its border; the style is chosen only in Settings (Jason, 2026-11-28). Settings' text size buttons are the same icons as the Mass screen's. Every toggle (Month | Timeline, Key days | Every day, English | Latin, and the Missal screen's English | Low | High | Solemn) is the same slider: a track in the style's control face with a raised thumb in its active face, and serif labels (Jason, 2026-11-28). The Library's prayer and part lists sit on the same textured panels as its shelves. Every screen's name sits halfway between beside the back arrow and the middle of its top row, in the Missal title's style (text font, 26). The parts rail's buttons are beveled rectangles like the top buttons, so they differ from the pill-shaped choice options (Jason, 2026-11-27).
12. All theme pictures together shall add no more than about 1.1 MB to the app (raised from 400 KB for the foot and button pictures, 2026-11-27, and from 850 KB for the Parchment and Night Chapel foot pictures, 2026-11-28).
13. The Missal start screen (Jason, 2026-11-28) shall show, from the top: the top bar (back arrow, "Missal" centered, Settings); a row of days that swipes left and right a day at a time, its ends fading out, each day showing its weekday letter, date and color dot, the picked day on the style's active face and today on the same face, faded; the day card, with a back-to-today button and then a calendar button, both small squares in the style's control face, at its top right, and the auto-silence status under its details (R8.14); one slider for the Mass, English | Low | High | Solemn; and Begin Mass (no crucifix, R22.7). The foot picture stays at the bottom. The Change date button, the style buttons, the "Which Mass" label, the "Back to today" label and the top bar's Library and calendar buttons are removed (the Library opens from the main menu, R21). On the Calendar, the picked day's sheet and the timeline box sit on the style's raised card with its card corners, and the color key is hidden behind a "Color key" button. In the modern Mass, the Preface's fixed opening dialogue comes before the choice of Preface.

**Feasibility** (5 = no problem, 0 = impossible)

| Capability | Score | Why |
|---|---|---|
| Colors, gradients, gold borders, shadows | 5 | Built into Flutter. |
| Raised and pressed-in look | 4 | Flutter has no inner shadow; done with gradient layers. |
| Woven, linen and paper textures | 4 | One small repeating picture per theme. |
| Season branches, corners and marks | 5 | Jason's SVG drawings; flutter_svg is already in the app. |
| Day's color on Season (Vespers fixed red) | 5 | The calendar already gives each day's color. |
| Watermark layer | 5 | A picture layer under the screen's content. |
| Same look on every screen | 4 | Every card and button moves to one shared surface; most of the work. |

## R23. Rosary

Status: **approved** by Jason · 2026-12-15/16 (praying screen requirements, design and his rounds of fixes in the build thread). Detail: [specs/rosary/requirements.md](rosary/requirements.md) and [design](rosary/design.md); mock-ups in `Rosary/prayer_screen_mockups/` on the Beelink.

**User story:** As a user, I want to pray the rosary bead by bead with my own rosary drawn on the screen, the prayer in front of me and, if I like, a voice leading.

1. The Library shall offer a Rosary shelf that opens the praying screen.
2. The screen shall first ask "Choose the Mysteries": four cards (Joyful, Luminous, Sorrowful, Glorious), each with its first mystery's picture, today's group picked; a Begin Rosary button starts. A row of normal buttons offers Opening prayers (to be decided) and Closing prayers; the controls stay hidden until Begin Rosary (Build 15).
3. The phone shall draw the rosary itself from its parts (beads, chain or cord, centre medal, crucifix), as the approved Python renderer does: the opening view and five decade views, loop in the background with depth blur, the sharp strand in front, bead patterns and colour variation. This build ships six rosaries (18, 02, 13a, 09b, 13b, 25b), picked in the rosary settings panel (the slider beside the app's Settings gear, Build 15).
4. The flow shall follow requirements "Praying flow": the opening (holder hand at the crucifix, Sign of the Cross and Creed in place, then the Our Father zoom), five decades, the three closing prayers at the medal (Hail, Holy Queen; "Pray for us…"; the Rosary Prayer), then any optional closing prayers switched on (Memorare, St Michael, St Gertrude, Eternal Rest), then Begin Again? and Exit.
5. In Pray mode one fixed zoom serves every view: the opening's scale under its small card, never fitted under the large mystery card, so a decade overflows behind the card (Jason, Build 15); the pointing hand climbs while the rosary scrolls down to keep the current bead under it; the current bead, chain step, medal or crucifix glows and flares at each new prayer.
6. Moving to a new view: the cards leave, the rosary zooms out to show the whole decade, the title returns with "The Nth Mystery: …", the views crossfade while the hand slides to the first bead; the name, verse (with the picture shown with the name) and fruit appear as they are read; the user advances; the rosary zooms back in for the Our Father.
7. The prayer box shows one prayer at a time, Latin, a gold line, then English (per the Latin setting); the Our Father, Hail Mary, Glory Be and Fatima Prayer show ℣ and ℟ parts; Next sits under the prayer, and tapping the current or next bead also advances.
8. Read aloud (the phone's own voice) shall read each prayer in one piece at the chosen speed, either everything (moving on by itself) or only the ℣ parts, leaving the response to the user (the Fatima Prayer is read whole); advancing cuts the voice off at once.
9. Ambient sound: a music track (six to choose from) and rain, water and wind-chime loops, each on or off with its own volume, dipping while the voice speaks; no sung music (Jason). Settings for reading and sound sit on their own Rosary Settings page (R23.14). While reading or a sound plays, the rosary runs as media playback (notification and lock-screen controls) so Android keeps it going with the screen off; the rosary is never drawn while the app is in the background (Build 15). On the Season theme, rosary cards use the theme's own card lettering (Build 15).
10. Mystery verses are Douay-Rheims (public domain) for now; NABRE may replace them once licensed (covenant rule 9).
11. **Mute and auto-pause (Jason, 2026-12-19, Build 26).** Once the rosary has begun, a mute button sits in the top bar left of the rosary settings icon; its icon shows what a press will do. Mute stops the voice, the sounds and the forward motion, and the rosary stays on its prayer; unmute brings the sounds back, and the voice and its forward motion if it was reading. Leaving the app (Home, another app, or a phone call's screen), an incoming call or alarm (the phone takes the sound) or unplugging headphones mutes it the same way. Rosary settings has one row, "When the screen locks:" with a slider Pause | Keep praying (default Pause): Pause mutes on lock and never resumes by itself, the user unmutes in the app; Keep praying goes on with the screen locked, with the lock-screen media controls (R23.9). Closing the app (swiping it away) shall stop the rosary and end the app's media service and Dart side, so nothing keeps running.
12. **Follow the word (Jason, 2026-12-19, Build 26).** While the word highlight is on, when the word being read is below the visible part of the prayer box, the box shall scroll so it shows, with a line to spare below.
13. **Full-screen rosary viewer (Jason, 2026-12-19, Build 27).** A full-screen button in the Choose Rosary window and beside Style in Rosary Settings opens the chosen rosary alone, fitted to the screen on the theme's background, its name at the top. Holding a finger magnifies it 1.5 times and it follows the finger; letting go shows it whole. Tapping a bead, chain step, the medal or the crucifix glows it as the current bead glows while praying. ‹ › (and a sideways swipe) change the rosary, as in the window. Up and down buttons at the top right cycle its six views (Opening, Decade 1 to 5), rolling over both ways; the view's name sits at the bottom left.
14. **Rosary Settings and AI Voice Mode (Jason, 2026-12-20, Build 27).** Rosary Settings is its own page titled "Rosary Settings", with Home and back at the left and the gear to the app's Settings at the right. Its first section, "Reading and Voice Options", has the launch screen's AI Voice Mode control (Off | Leader | Full) and under it a small red italic line: Off "No AI voice reading, user advances prayers."; Leader "AI reader leads, user responds and advances prayers."; Full "AI reads all and auto advances prayers." With the voice Off, the Play button is greyed out and does nothing, and the title card appears without a fade. The rosary's first screen (the hand holding the crucifix) shows one button only, Play (Next when the voice is Off); Back and Next appear once Play is pressed. Begin Rosary no longer starts the voice by itself.
15. **One hand, smooth view changes and the light (Jason, 2026-12-20, Build 28).** One hand stays on screen through every view change: the holder becomes the pointer at once, only the rosary crossfades while the hand glides to its new bead, and after the fifth decade the hand goes to the medal of the opening view. The end screen shows the four mystery cards above Begin Again?, which goes straight into the chosen set. On the launch strip the three Aves sit centred between the two Paters. The opening Glory Be is prayed on the second Our Father bead, as the common guides show, with the first decade's Our Father on the medal; a Glory Be on the chain (after the fifth decade) gets the same ring of light and lens flare as a bead. The glow, ring and flare are drawn over the prayer box; under the box the rosary is faded further while the background picture is not.
16. **Continue Previous Rosary (Jason, 2026-12-20, Build 28).** The rosary saves its place at every step, so it survives leaving the app, closing it or the phone dying. When a rosary was left unfinished, the launch screen shows Begin Rosary and Continue Previous Rosary side by side at the usual button height, the words wrapping inside. Continue returns to that step and starts its prayer over, with the same mysteries and the same opening and closing prayers. Begin Rosary starts fresh and forgets the saved place; finishing a rosary forgets it too.
17. **Glory Be chain placement and Pray-mode view crossfades (Jason, 2026-12-21, Build 29).** Amends R23.4, R23.6 and R23.15. In the opening prayers, the Glory Be and the First Mystery announcement point to the center of the chain between the third Ave and the second Our Father bead; the First Mystery's Our Father moves to that second Our Father bead on the opening view, and the rosary then crossfades directly in Pray mode to the first decade's first Ave bead. In every decade (1 to 5), the Glory Be and Fatima Prayer point to the center of the chain above the tenth Ave bead (between the tenth Ave and the next Our Father in decades 1 to 4, and the center of the chain to the medal in decade 5). After the fifth decade's Fatima Prayer, decade 5 fades out while the opening view fades in simultaneously at Pray zoom (no zoom out or zoom in) as the hand glides onto the medal with its glow and lens flare.
18. **Full-screen mystery transitions, gentler title fades, settings pause, steady Next link, true Mute, and background sound resume (Jason, 2026-12-21, Build 30).** Amends R23.11 and R23.14. In Full screen mystery art mode, the rosary picture keeps its animation state across decade transitions so the zoom, crossfade and hand glide stay smooth; the prior mystery painting fades out during the zoom-out after the Fatima Prayer, and the new painting fades in alongside the new mystery card. The mystery title card fades in gently (~650 ms) in every AI Voice Mode (Off, Leader and Full). In Voice Off mode, the Next link below each prayer appears with the prayer from the start with top-aligned crossfades and no vertical text jump. Opening Rosary Settings or App Settings pauses any active reader and quiets ambient sound while open (restoring ambient sound on return or when adjusting a sound control). The top-bar Mute button is a true in-app Rosary mute (never a pause and never changes overall phone sound): it deadens all Rosary voice and ambient sound without interrupting rosary progression in Full or Leader mode. Minimizing or switching away from the app pauses the reader and quiets ambient sound, and returning automatically resumes ambient sound and music (keeping the voice reader paused); closing the app or locking/logging out (when screen-lock is Pause) stops all playing noise.
19. **Compact single-screen Rosary launch layout and seamless mid-prayer Mute (Jason, 2026-12-21, Build 31).** Amends R23.13 and R23.18. On the Rosary launch screen, the rosary strip and AI Voice Mode share one section titled "Choose Rosary and Reading Options" (removing the separate "Reading Options" heading and extra divider), with tighter divider and button spacing so More Settings and Begin Rosary / Continue Previous Rosary fit on a real phone screen without scrolling. Toggling Mute mid-prayer takes effect immediately at the current reading position without advancing to the next prayer or restarting the current prayer, and shows the active speaker icon when audible and the crossed-out speaker icon when muted.
20. **Pause-on-word and Rosary Customization screen (Jason, 2026-12-21, Build 32).** Pausing read-aloud (via Pause, Settings, minimize, or screen lock) saves the exact current part and word start (keeping that word highlighted) so pressing Play on the same bead resumes right on that word; navigating to another bead or restarting clears the saved spot. An icon-only Customize button (combining `icon-rosary.svg` with a pencil pointing down-left) appears in both Rosary Settings and the large Choose Rosary window and opens the Rosary Customization screen for any rosary. The screen provides a live preview (intro strand plus all 5 decades showing each Pater and all 10 Ave beads in prayer order), horizontally scrollable Crucifix and Centerpiece pickers (with left/right scroll controls when 4+ options exist), wrapping-grid Ave bead pickers (Single / Multi-color with reshuffle / By Decade, respecting locked patterns), Bead Variability (None / Mild / Full, always editable), Pater bead single variant or fixed-order Sequence (respecting mandated sequences), Chain / Cord picker when multiple chains exist, a grayed-out Accessories (`TBD`) placeholder, and Reset Default, persisted per rosary. Pass 1 exports all part variants for four representative pilot rosaries (#06 Camino Wayfarer, #15 St. Michael, #20c Goan Coral and Gold, #21 Garden of Mary).
21. **Immediate live custom previews and full 50-rosary variant export (Jason, 2026-12-21, Build 33).** Saving or resetting a rosary's customizations immediately updates the horizontal rosary strip on the Rosary Launch screen, the full-rosary thumbnail in the large Choose Rosary window, and the Full-screen Rosary Viewer (which also exposes the Customize icon button) without waiting to begin praying. All 50 standard rosaries ship with their full exported Crucifix, Centerpiece, Pater, Ave, and Chain/Cord part variants (including World Mission #26's 8 centerpieces and Pearl vs. Gem bead finish toggle, and multi-chain options on #15, #23b, and #30).
22. **Customize icon, popup live refresh, full-screen 2-level zoom, scrollbar, and 4x component loupe (Jason, 2026-12-21, Build 34).** Amends R23.13, R23.20, and R23.21. The Customize Rosary icon button uses the standard pencil-on-box edit icon (`Icons.edit_square`). The Choose Rosary popup window renders customized rosaries live through the same `RosaryViews` + `RosaryPicture` pipeline as the full-screen viewer so saved or reset customizations refresh immediately. The Full-screen Rosary Viewer adds magnifying-glass `+` and `-` buttons stepping cleanly through two zoom levels above fit (1x, 2x, 4x) with drag panning while zoomed in. The Customize Rosary screen uses the fixed title "Customize Rosary", displays a right-side scrollbar matching the Mass screen style, and shows a borderless 4x proportional popup of any component graphic (Crucifix, Centerpiece, Ave beads, Pater beads, Chain/Cord) while pressed and held, returning to the screen on release.
23. **Rosary Viewer top toolbar, Launch 3-button strip, yellow selection highlights, and preview full-screen button (Jason, 2026-12-24, Build 35).** Amends R23.13, R23.20, and R23.22. In the Full-screen Rosary Viewer, the up/down view-cycle buttons move out of the AppBar (leaving room for the full rosary name alongside the Edit Rosary button) and sit inline across the top of the stage with the 2-level zoom buttons (`^ v` on the left, `- +` on the right). On the Rosary Launch screen, the chosen Mystery card uses a clear bright-yellow border highlight, and the rosary selection card displays three inline top-right icon buttons (popup picker window, full-screen viewer, and customize rosary). On the Customize Rosary screen, selected part tiles use the same bright-yellow border highlight, and the Live Preview box adds a top-right Full-screen button that opens the Full-screen Rosary Viewer with the current live draft.

## Approved for P2

Added and approved by Jason 2026-11-02, from ideas Jason saw in another missal app's store screenshots. The ideas are borrowed; the design is our own. These are P2 requirements, written now so v1 does not design them out.

### R12. Roman Martyrology

**User story:** As a Catholic who wants to honor the saints, I want to read the day's entry in the Roman Martyrology.

1. The app shall include the traditional Roman Martyrology as read with the 1962 calendar, in Latin from the 1956 Vatican edition and in English from the 1916 English translation (public domain).
2. The Today screen shall show one short line for the Martyrology (for example, the first saint named), for both forms; when the user taps it, the app shall open that day's full entry. This amends R1.1, which lists what Today shows.
3. The app shall show the saints commemorated on the date shown, with a note that in choir the entry is read on the day before.
4. The app shall show the entry in English, Latin or both, using the Latin display modes.
5. Where the 1962 calendar changed a saint's date after 1916, the English entry shall follow the 1962 Latin order and note the difference.
6. The Martyrology shall work offline.

### R13. Daily reflections

**User story:** As someone preparing for Mass, I want a short reading about today's saint or feast.

1. The app shall offer, for each date, reflections from Butler's Lives of the Saints and from Dom Prosper Guéranger's The Liturgical Year, in public-domain English editions (sources recorded per R11.1).
2. The Today screen shall show at most two reflection titles beneath the Martyrology line; when the user taps one, the app shall open it.
3. The Saints and feast days shelf of the Library shall list every reflection by date and by saint, with search.
4. If a date has no reflection in a source, then the app shall leave that source out for the day and shall not show an empty entry.
5. Reflections shall work offline.
6. Bishop Richard Challoner's Meditations for Every Day in the Year shall be added as a third source in a later phase.

### R14. Prayer cards

**User story:** As someone who wants to share a prayer, I want to make a card with a prayer on it to send or print.

1. When the user long-presses a prayer in the Library, or a Mass prayer outside the Mass screen (for example from a day opened in the calendar), the app shall offer Make a card. Per the rule that nothing in the Mass screen opens other screens, the Mass screen shall not offer it.
2. A card shall show the prayer's title, its text in English, Latin or both (side by side or over and under), the feast or source, and a small app mark.
3. The app shall offer a few card designs in our own style (border, color and an optional image from the app's image library).
4. The app shall let the user share the card as an image through the phone's share menu, or save it as a printable PDF (letter-size page and holy-card size).
5. Cards shall be made on the phone and work offline.
6. Card designs and images shall carry their source and license per R11.1.

### R15. Mass and confession times map

**User story:** As a traveler or a newcomer, I want to find nearby Latin Masses and confession times.

1. The app shall show a map and a list of nearby venues offering the Latin Mass, with their Mass and confession times.
2. The map shall be the only feature that needs internet. This is an exception to R9.1. The venue list shall be one file we publish alongside the app's builds (no server; decided 2026-11-02). When online, the app shall fetch the latest copy of that file; while offline, it shall show the last list it fetched and say how old it is.
3. When the user allows location, the app shall center on the user; otherwise it shall let the user search by city or ZIP code. The app shall not store or send the user's location.
4. Each venue shall show: name, address, who offers the Mass (diocese or religious community), Mass times by day with the kind (Low, High or Solemn High), confession times, a link to the parish's own page, and the date the times were last confirmed.
5. The app shall let the user filter by day (today, tomorrow, Sunday) and by distance.
6. When the user taps Directions, the app shall open the phone's map app.
7. The app shall let the user suggest a new venue, a change, or confirm that the times are still right; suggestions shall be sent by email or a simple form, and a change shall appear only after Jason reviews it and the file is republished. A live shared database may replace the file later without changing the map.
8. The app shall advise checking the parish's own page before travelling.
9. The venue list shall be our own, typed from parishes' and dioceses' public pages; church locations may come from OpenStreetMap (open map data, credited in the About screen). The app shall not copy another directory's listings.
10. Modern Masses may be added to the map in a later phase.

### Later

- Private prayer intentions (a personal list kept on the phone; no social media).

---

## Not in v1 (kept in view)

- **v2:** the iPhone version (and beta builds for iPhone); content-pack update checks; hymn identification; following chant in listen and speaker modes; Hymnal; Saints and feast days; Rosary and similar devotions (including Psalms); training mode; a main menu (Missal, Training, Prayer Library); tithing to the user's parish.
- **Later:** Catechism; other languages; accounts.

Design implication to protect now: every line carries a stable ID, speaker, voice (aloud, silent, sung), diagram position and your posture. Listening mode and training mode will build on those.

## Open questions

- Default voices for the Server and the People (one voice or All voices).
- Earlier note: the Latin voice started from sample take B2 (Jason, 2026-11-15: "much improved"): Church Latin rules, short vowels held, a light tapped R (never rolled), each line spoken in one breath, gaps inside a phrase cut to a very short pause, and pauses of 0.35 s at commas and 0.5 s at periods. Fine tuning continues during the build.

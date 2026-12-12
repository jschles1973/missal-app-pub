# Settings

Every choice in one place (style guide §8.3): theme, how the Latin Mass shows its languages, text
size, the During Mass switches, auto-silence (from `features/silence/`), feedback.

- **Themes (Jason, R10.2).** The five themes are one list; picking one sets light or dark too.
  Until one is picked, the app follows the phone and shows Linen or Vespers.
- **During Mass (R2.5, R2.7, R2.8, R2.9).** Switch rows for the diagram, the reading line, Glow,
  keeping the screen on and Collapse silent prayers (`switch_row.dart`). The words take the left
  half, so they wrap at the middle; a column before the switch holds an (i) button, centered on
  the switch's line, where a row has one. Each (i) opens the standard info pop-up
  (`showInfoDialog`): centered, on the feast-card surface, a title and an X. The diagram's (i)
  opens the Diagram key (`diagram_key.dart`): a modern and a Latin sample diagram with a spoke
  from each part to its name, placed so no spokes cross (Jason).
- **Latin prayer voices (R7.8, `latin_prayer_voice.dart`).** Two option chips, Prayer voice
  (George by default) and Response voice (Dora), each opening the shared voice list
  (`ui/widgets/voice_list.dart`) with the eight voices, a sample, and Speed and Reverb for the
  chosen voice.
- **Feedback.** Opens an email to the feedback address. Without an email app (or on a desktop), it
  copies the message and says where to send it.

# Domain layer

Calendar engine, Mass assembler, prayer and library lookup (design §2, §4, §5).

Pure Dart: nothing here may import Flutter, so it runs in plain `dart test`
and can be reused later by a listening mode or a web version.

## How the Mass is assembled (`assembler.dart`)

1. The calendar gives the date's celebration.
2. The Ordinary for the form: the modern Order of Mass, or the 1962 Low, High or Solemn High Mass.
   Each pack holds it inside the Dec 8 Mass, whose own texts carry IDs under that celebration,
   while the Ordinary's are `of.ord.*` and `tlm.ord.*`.
3. The day's Propers and readings fill their places (`todays_mass.dart`, `latin_mass.dart`); none
   of Dec 8's own texts reach another day.
4. `flatten` expands each Choice to the remembered pick and gives every row its section, diagram
   position and posture (R5.3). With Collapse silent prayers on, `collapseSilent`
   (`silent_runs.dart`) folds each run of silent lines into one `SilentRun` line (R3.17).

## Latin Mass rules (`latin_mass.dart`)

- **Gloria (1960 rubrics, simplified):** not in Requiems, not on the Sundays and ferias of the
  penitential seasons, not on ordinary ferias.
- **Gradual's name (R3.22):** "Gradual and Tract" from Septuagesima to Holy Week, when the Tract
  replaces the Alleluia; "Alleluia" in Eastertide, when the Gradual gives way to a double
  Alleluia; "Gradual and Alleluia" otherwise. The pipeline already puts in the season's text.
- **Asperges (R3.11):** before the principal Mass on Sundays, at a sung Mass: the Vidi aquam from
  Easter to Pentecost, the Asperges me otherwise.
- **How Propers are said (tasks 4.2, 4.3):** they are stored as at Low Mass. At a sung Mass the
  choir sings the chants (Introit, Gradual, Offertory, Communion), the priest sings the Collect,
  Epistle, Gospel, Preface and Postcommunion, and all sing the answers. At Low Mass the Secret is
  said silently.
- **Gospel answers:** the Propers leave out "Glória tibi, Dómine" after the announcement and
  "Laus tibi, Christe" with the priest's "Per evangélica dicta" at the end; they are copied from
  Dec 8's Gospel with IDs of their own.

## Modern Mass rules (`todays_mass.dart`)

- **Gloria (General Instruction of the Roman Missal 53):** Sundays outside Advent and Lent,
  solemnities and feasts.
- **Licensed texts:** when the licensed pack is present, its readings, Responsorial Psalm and
  Gospel Acclamation win over the stand-ins, slot by slot. On Dec 8 itself the Mass is returned
  as it is.
- **Roman Missal options:** each slot maps to its options, different texts only. A celebration
  with several Masses (Christmas, a vigil, All Souls) gives one option per Mass, labeled by the
  Mass; "Or:" texts give more, a Preface labeled by its title. The week before Epiphany has one
  variant per weekday, and the date's is taken.

## Voice marks (`voice_marks.dart`)

The Roman Missal (2011) prints music for nearly everything said aloud: the Greeting, the
Penitential Act, the Kyrie, Gloria and Creed, the presidential prayers and the readings
(Appendix I tones), the Gospel, the Prayer of the Faithful, "Pray, brethren", the Preface and the
Eucharistic Prayer, the Lord's Prayer, the Sign of Peace, the Lamb of God, "Behold the Lamb of
God", the Blessing and the Dismissal; the antiphons are sung or recited (General Instruction of
the Roman Missal 40, 48, 87). Only the Homily and the priest's prayers at the Preparation of the
Gifts have no music.

An icon goes on the first line of each part, on the first line of each response of the people
(the ℟ bead), and wherever the voice changes (said, sung, silent, said or sung) before the part ends.

## Season theme branch (`season_motif.dart`, R22.5)

The Season theme draws a branch in the corners chosen by the day, checked in this order, so the
first match wins: a Requiem or All Souls (black, or the All Souls celebration), cypress; a red
day named for Pentecost, flames; a rose Sunday (Gaudete, Laetare), rose; any other red day
(martyrs, apostles, Palm Sunday, Good Friday), palm; then by season, Advent evergreen,
Christmas holly, Lent with Septuagesima and Passiontide thorns, Easter lily; else olive.

## Latin voices (`latin_voice.dart`, `voice_effects.dart`, `spoken_pieces.dart`)

`latin_voice.dart` holds the eight voices of R20.2 as read from `voices.json`, and what each
engine is given: Kokoro the plain text without accents (capitals kept), read through the word
list; Piper the sounds of each accented word as codes, cut after full stops and commas. A voice's
engine speed is its speed ÷ its pitch × the user's speed. `voice_effects.dart` is plain Dart:
George's pitch (a slower play rate) and shelf filters, then reverb from none to a large church,
with no randomness, so a sentence sounds the same every time. `spoken_pieces.dart` cuts prayer
lines into sentences with their pauses, for English and Latin alike.

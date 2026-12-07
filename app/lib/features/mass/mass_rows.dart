// The Mass text: the parts rail, and each row of the text with its marks (tasks 3.2, 3.4).
part of 'mass_screen.dart';

sealed class _Row {
  const _Row(this.section);
  final int section;
}

class _Top extends _Row {
  const _Top() : super(0);
}

class _Rite extends _Row {
  const _Rite(super.section, this.name);
  final String name;
}

class _Head extends _Row {
  const _Head(super.section, this.s);
  final Section s;
}

class _ItemRow extends _Row {
  _ItemRow(super.section, this.item);
  final Item item;

  /// The hymn box this row is in (R3.27), set by _markRows.
  _Box? box;

  /// Marked OPTIONAL (R3.24), set by _markRows.
  bool optional = false;

  /// Lines and bells are what the reading line stops on; a quiet hymn box is one stop (R3.27).
  bool get tick =>
      (item is Line || item is Bell) &&
      !(box != null &&
          box!.whole &&
          !(item is Line && (item as Line).who == 'M'));
}

/// The chips of a choice (R3.13); the picked option's items follow it.
class _ChoiceRow extends _Row {
  const _ChoiceRow(super.section, this.choice, this.picked);
  final Choice choice;
  final String picked;
}

class _End extends _Row {
  const _End() : super(0);
}

/// Regular letters thickened by two side copies, so the width and line breaks never change (R3.18).
List<Shadow> _thickened(Color ink) => [
  for (final dx in const [-0.45, 0.45])
    Shadow(offset: Offset(dx, 0), color: ink),
];

extension _MassRows on _MassScreenState {
  /// A collapsed run of silent prayers: the silent icon and one line (R3.17).
  Widget _silentRun(MissalTokens t, double size, bool here) => Text.rich(
    key: const Key('silent-run'),
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: MissalIcon(
              'silent',
              size: size * 1.1,
              color: speakerColor('P', t),
            ),
          ),
        ),
        TextSpan(
          text: SilentRun.words,
          style: TextStyle(
            fontFamily: t.textFont,
            fontSize: size,
            fontStyle: FontStyle.italic,
            color: t.silent,
            shadows: here ? _thickened(t.silent) : null,
          ),
        ),
      ],
    ),
  );

  bool get _brief => widget.settings.rubrics == RubricMode.brief;

  Widget _rail(MissalTokens t) {
    final sections = widget.mass.sections;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: t.chrome,
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: GrabRegion(
        child: _scaled(
          SingleChildScrollView(
            key: const Key('rail'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (var si = 0; si < sections.length; si++)
                  if (!_skipped.contains(si))
                    Padding(
                      key: _railKeys.putIfAbsent(si, GlobalKey.new),
                      padding: const EdgeInsets.only(right: 6),
                      // The parts in the theme's material, on the light strip (Jason).
                      child: OptionChip(
                        label: sections[si].name,
                        selected: si == _section,
                        height: 32,
                        radius: 10,
                        onTap: () => _goTo(si),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(MissalTokens t, double size, int i, _Row r, double h) {
    switch (r) {
      case _Top():
        return Container(
          constraints: BoxConstraints(minHeight: h * _line),
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          // The mini key left the top of the Mass (R3.28); the full key stays on the (i) button.
          child: const SizedBox.shrink(),
        );
      case _End():
        return SizedBox(
          height: h * (1 - _line),
          child: Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              'End of Mass',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: t.uiFont,
                fontSize: 12,
                color: t.muted,
              ),
            ),
          ),
        );
      case _Rite():
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
          child: Text(
            r.name.toUpperCase(),
            style: TextStyle(
              fontFamily: t.uiFont,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: t.muted,
            ),
          ),
        );
      case _Head():
        return Container(
          margin: const EdgeInsets.fromLTRB(10, 10, 14, 0),
          padding: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      r.s.name,
                      style: TextStyle(
                        fontFamily: t.uiFont,
                        fontSize: size * 0.72,
                        fontWeight: FontWeight.w700,
                        color: t.ink,
                      ),
                    ),
                  ),
                  // A long Latin name wraps instead of running off the screen.
                  Flexible(
                    child: Text(
                      r.s.la,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontFamily: t.textFont,
                        fontStyle: FontStyle.italic,
                        fontSize: size * 0.8,
                        color: t.muted,
                      ),
                    ),
                  ),
                ],
              ),
              if (_postureAt.contains(i)) ...[
                const SizedBox(height: 6),
                _PostureTag(posture: r.s.posture, size: size, t: t),
              ],
              const SizedBox(height: 4),
            ],
          ),
        );
      case _ChoiceRow():
        return _ChoiceChips(
          choice: r.choice,
          picked: r.picked,
          size: size,
          t: t,
          onPick: (key) => _choose(r.choice, key),
          season: _seasonColor(t),
        );
      case _ItemRow(item: Rubric(brief: '')) when _brief:
        return const SizedBox.shrink(); // left out in brief mode
      case _ItemRow(item: final Mark m):
        return _mark(t, size, m);
      case _ItemRow(:final box?):
        return _boxed(t, size, r, box, i);
      case _ItemRow():
        final here = i == _current; // highlighted with or without the line
        return Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 14, 6),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: here
              ? BoxDecoration(
                  color: t.currentBox,
                  borderRadius: BorderRadius.circular(6),
                  // Painted only: the halo takes no space and moves nothing (Jason).
                  boxShadow: widget.settings.glow ? [t.currentHalo] : null,
                )
              : null,
          child: _item(t, size, r.item, i),
        );
    }
  }

  Widget _item(MissalTokens t, double size, Item i, [int row = -1]) {
    switch (i) {
      case SilentRun():
        return _silentRun(t, size, row >= 0 && row == _current);
      case Mark():
        return _mark(t, size, i);
      case Line():
        final people = i.who == '℟';
        final silent = i.voice == Voice.silent;
        final iconName = switch (i.voice) {
          Voice.silent => 'silent',
          Voice.sung => 'sung',
          Voice.aloud => 'aloud',
        };
        // Color = who, shape = how (Jason, 2026-12-06).
        final iconColor = people ? t.people : speakerColor(i.who, t);
        // Latin Mass: Latin, English or both (style guide §2); modern Mass: English.
        final latinMass = widget.mass.form == 'TLM';
        final mode = latinMass ? widget.settings.latinMode : LatinMode.english;
        final lead = mode == LatinMode.english ? i.en : i.la;
        final leadEnglish = mode == LatinMode.english && latinMass;
        final stackEn = latinMass && mode == LatinMode.stack;
        final side = latinMass && mode == LatinMode.side;
        // The block you are on looks bold, but real bold wraps taller and made Next skip blocks (R3.18).
        final here = row >= 0 && row == _current;
        final ink = silent
            ? t.silent
            : people
            ? t.people
            : t.ink;
        List<InlineSpan> words(String text, {bool english = false}) => [
          TextSpan(
            text: i.consecration ? text.toUpperCase() : text,
            style: TextStyle(
              fontWeight: FontWeight.w400,
              shadows: here ? _thickened(ink) : null,
              fontStyle: english || leadEnglish || text.startsWith('(')
                  ? FontStyle.italic
                  : FontStyle.normal,
              color: ink,
            ),
          ),
        ];
        final icon = _icon[row];
        Widget glyph(String name, Color c) =>
            MissalIcon(name, size: size * 1.1, color: c);
        // What a screen reader says first (R10.4), e.g. "Priest, said silently."
        final heard =
            '${speakerName(i.who)}, '
            '${voiceName(row < 0 ? i.voice.name : _voiceKey(i, widget.mass.sections[_rows[row].section].name))}.';
        final first = Text.rich(
          TextSpan(
            children: [
              if (row >= 0 && (_rows[row] as _ItemRow).optional)
                TextSpan(text: 'OPTIONAL;\n', style: _optionalStyle(t, size)),
              if (people && row >= 0 && !_allAt.contains(row))
                TextSpan(text: '\u200B', semanticsLabel: '$heard ')
              else if (people)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: AllLabel(
                      key: const Key('all-label'),
                      fontSize: size * 0.55,
                      semanticsLabel: heard,
                    ),
                  ),
                )
              else
                // The diagram's own bead, so the text and the diagram match (Jason, 2026-12-05).
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Semantics(
                    label: heard,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: SpeakerBead(
                        i.who,
                        key: const Key('speaker-bead'),
                        height: size * 1.4,
                      ),
                    ),
                  ),
                ),
              if (icon != null || row < 0)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: icon == 'either'
                          ? Row(
                              key: const Key('said-or-sung'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                glyph('aloud', iconColor),
                                Text(
                                  '/',
                                  style: TextStyle(
                                    fontFamily: t.uiFont,
                                    fontSize: size * 0.7,
                                    color: iconColor,
                                  ),
                                ),
                                glyph('sung', iconColor),
                              ],
                            )
                          : glyph(iconName, iconColor),
                    ),
                  ),
                ),
              ...words(lead),
            ],
          ),
          style: TextStyle(fontFamily: t.textFont, fontSize: size, height: 1.4),
        );
        // The day's color in the Season style, grey otherwise (Jason).
        final seasonal =
            widget.settings.lightStyle == LightStyle.season &&
            Theme.of(context).brightness == Brightness.light;
        final rule = seasonal
            ? t.accent.withValues(alpha: 0.7)
            : t.muted.withValues(alpha: 0.55);
        final second = stackEn
            ? Padding(
                padding: EdgeInsets.zero,
                child: Text.rich(
                  TextSpan(children: words(i.en, english: true)),
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: size * 0.92,
                    height: 1.35,
                  ),
                ),
              )
            : null;
        if (side) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: first),
                Hairline(color: rule, vertical: true, gap: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: words(i.en, english: true)),
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: size * 0.92,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return second == null
            ? first
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  first,
                  Hairline(color: rule, gap: 4),
                  second,
                ],
              );
      case Rubric():
        final text = i.shown(_brief);
        if (text == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: t.uiFont,
              fontStyle: FontStyle.italic,
              fontSize: size * t.rubricScale,
              height: 1.35,
              color: t.rubric,
            ),
          ),
        );
      case Cite():
        return Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            i.en,
            style: TextStyle(
              fontFamily: t.uiFont,
              fontSize: size * 0.66,
              letterSpacing: 0.3,
              color: t.muted,
            ),
          ),
        );
      case Choice():
        return const SizedBox(); // drawn as a _ChoiceRow
      case Bell():
        return Row(
          children: [
            Semantics(
              label: i.rings == 3 ? 'Bell rings three times:' : 'Bell rings:',
              child: MissalIcon(
                i.rings == 3 ? 'bell3' : 'bell',
                size: size * (i.rings == 3 ? 1.45 : 1.2),
                color: t.rubric,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                i.label,
                style: TextStyle(
                  fontFamily: t.uiFont,
                  fontSize: size * 0.76,
                  fontWeight: FontWeight.w700,
                  color: t.rubric,
                ),
              ),
            ),
          ],
        );
    }
  }
}

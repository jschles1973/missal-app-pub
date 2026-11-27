// The Mass title card: title, form, date, rank, text size, Settings, the
// lower-right buttons and the day card.
part of 'mass_screen.dart';

extension _MassTitleCard on _MassScreenState {
  /// Lower-right buttons: reading line, key to the marks, diagram.
  Widget _buttons(MissalTokens t) {
    Widget button(Key key, String tip, IconData icon, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ControlFace(
            radius: 999,
            child: Material(
              type: MaterialType.transparency,
              child: IconButton(
                key: key,
                tooltip: tip,
                icon: Icon(icon, color: context.material.controlInk),
                onPressed: onTap,
              ),
            ),
          ),
        );
    final s = widget.settings;
    // Above Android's navigation bar, when the phone shows one (Jason).
    return Positioned(
      right: 10,
      bottom: 12 + MediaQuery.viewPaddingOf(context).bottom,
      child: Row(
        children: [
          button(
            const Key('line-toggle'),
            s.readingLine ? 'Hide the reading line' : 'Show the reading line',
            s.readingLine ? Icons.horizontal_rule : Icons.drag_handle,
            () => s.update((x) => x.readingLine = !x.readingLine),
          ),
          button(
            const Key('legend'),
            'Key to the marks',
            Icons.info_outline,
            () => showModalBottomSheet<void>(
              context: context,
              backgroundColor: t.chrome,
              showDragHandle: true,
              builder: (_) => _scaled(_Legend(t: t)),
            ),
          ),
          if (_diagMode == DiagramMode.float || _diagMode == DiagramMode.see)
            _diagMin
                ? button(
                    const Key('diagram-show'),
                    'Show diagram',
                    Icons.map_outlined,
                    () => _update(() => _diagMin = false),
                  )
                : button(
                    const Key('diagram-hide'),
                    'Hide diagram',
                    Icons.map,
                    () => _update(() => _diagMin = true),
                  ),
        ],
      ),
    );
  }

  /// Up and down: the previous or next part, at the top right above the shortened scroll bars (Jason).
  Widget _sectionJumps() {
    // A 28-pixel face covers little text; the tap area stays 48 (TalkBack).
    Widget jump(Key key, String tip, IconData icon, int step) {
      final to = _nextBlock(step);
      return Tooltip(
        message: tip,
        child: Semantics(
          button: true,
          enabled: to != null,
          label: tip,
          excludeSemantics: true,
          child: InkResponse(
            key: key,
            radius: 20,
            onTap: to == null ? null : () => _goToRow(to),
            child: SizedBox.square(
              dimension: 48,
              // The face sits at the right of its tap area, so the pair hugs the edge (Jason).
              child: Align(
                alignment: Alignment.centerRight,
                child: Opacity(
                  opacity: to == null ? .45 : 1,
                  child: ControlFace(
                    radius: 999,
                    child: SizedBox.square(
                      dimension: 28,
                      child: Icon(
                        icon,
                        size: 20,
                        color: context.material.controlInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Down 4 px from the edge, up 4 px left of it; their tap areas overlap a little.
    return Positioned(
      right: 0,
      top: 0,
      width: 84,
      height: 48,
      child: Stack(
        children: [
          Positioned(
            right: 36,
            top: 0,
            child: jump(
              const Key('section-up'),
              'Previous prayer',
              Icons.keyboard_arrow_up,
              -1,
            ),
          ),
          Positioned(
            right: 4,
            top: 0,
            child: jump(
              const Key('section-down'),
              'Next prayer',
              Icons.keyboard_arrow_down,
              1,
            ),
          ),
        ],
      ),
    );
  }

  /// The row of the text block (spoken, sung or silent) [step] away; null at either end (Jason).
  int? _nextBlock(int step) {
    final from = _current >= 0 ? _current : _at;
    for (var k = from + step; k >= 0 && k < _rows.length; k += step) {
      if (_rows[k] case _ItemRow(item: Line())) return k;
    }
    return null;
  }

  void _goToRow(int row) => _list.scrollTo(
    index: row,
    alignment: _line,
    duration: const Duration(milliseconds: 250),
  );

  void _goTo(int section) {
    final row = _firstRowOf[section];
    final first = _rows.indexWhere((r) => r is _ItemRow && r.tick, row);
    _list.scrollTo(
      index: first == -1 ? row : first,
      alignment: _line,
      duration: const Duration(milliseconds: 300),
    );
  }

  void _resize(MissalTokens t, double step) {
    final now = widget.settings.textSize ?? t.textSize;
    final next = (now + step).clamp(t.textSizeMin, t.textSizeMax);
    if (next == now) return;
    // _onSettings redraws and keeps the same line on the reading line (R3.10).
    widget.settings.update((s) => s.textSize = next);
  }

  /// The rank and color, without what the form line already says.
  String get _rank => widget.mass.rankLine
      .split(' · ')
      .where((p) => p.isNotEmpty && !widget.subtitle.contains(p))
      .join(' · ');

  /// The header: the top bar, the title (it wraps), then form, date, rank and silence status.
  Widget _header(MissalTokens t, double size) {
    final m = context.material;
    final small = TextStyle(
      fontFamily: t.uiFont,
      fontSize: 12,
      color: m.cardMuted,
    );
    return KeyedSubtree(
      key: _headerKey,
      child: Material(
        key: const Key('mass-header'),
        type: MaterialType.transparency,
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The top bar and the title stay when the card is pushed up (Jason).
              _topBar(t, size),
              // The title and details sit on the theme's feast card (Jason).
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
                child: RaisedSurface(
                  key: const Key('mass-card'),
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                  child: _scaled(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _title(t),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          child: !_cardOpen
                              ? const SizedBox(width: double.infinity)
                              : _details(t, small),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _cardHandle(t),
            ],
          ),
        ),
      ),
    );
  }

  // Form, date and rank | a line | the silence status; the docked diagram below both.
  Widget _details(MissalTokens t, TextStyle small) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 4, 4, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.subtitle, style: small),
                      Text(
                        widget.dateLine,
                        key: const Key('mass-day-line'),
                        style: small,
                      ),
                      if (_rank.isNotEmpty)
                        Text(
                          _rank,
                          key: const Key('mass-rank-line'),
                          style: small,
                        ),
                    ],
                  ),
                ),
              ),
              VerticalDivider(
                key: const Key('mass-header-divider'),
                width: 17,
                thickness: 1,
                color: context.material.cardMuted,
              ),
              // A thin status line (Jason).
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 2),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: SilenceStatusLine(
                    settings: widget.settings,
                    service: widget.silence,
                    now: widget.now,
                    color: context.material.cardInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        // The diagram, centered below both sides (Jason).
        if (_diagMode == DiagramMode.top && _at >= 0)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _dockedDiagram(),
            ),
          ),
      ],
    ),
  );

  // Laid out as the Missal screen's top row, so the gear sits in exactly the same place.
  Widget _topBar(MissalTokens t, double size) => TopBar(
    key: const Key('mass-top-bar'),
    // The screen's name, halfway to the middle like every screen's (Jason).
    title: const ScreenTitle('Mass', key: Key('mass-screen-title')),
    actions: [
      SoundButton(settings: widget.settings, service: widget.silence),
      TextSizeButton(
        icon: Icons.text_decrease,
        tooltip: 'Decrease font size',
        onTap: size > t.textSizeMin ? () => _resize(t, -t.textSizeStep) : null,
      ),
      TextSizeButton(
        icon: Icons.text_increase,
        tooltip: 'Increase font size',
        onTap: size < t.textSizeMax ? () => _resize(t, t.textSizeStep) : null,
      ),
      // The same gear, in the same place, as on the Missal screen (Jason).
      IconButton(
        key: const Key('mass-settings'),
        tooltip: 'Settings',
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                SettingsScreen(settings: widget.settings, where: _where()),
          ),
        ),
      ),
    ],
  );

  /// The day's title, which runs across the whole card (Jason).
  Widget _title(MissalTokens t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 12, 0),
    child: Text(
      widget.title,
      key: const Key('mass-title'),
      style: TextStyle(
        fontFamily: t.uiFont,
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: context.material.cardInk,
      ),
    ),
  );

  /// The card's pull handle: push up to hide, pull down or tap to show (Jason).
  Widget _cardHandle(MissalTokens t) => Semantics(
    button: true,
    label: _cardOpen ? 'Hide the title card' : 'Show the title card',
    onTap: () => _update(() => _cardOpen = !_cardOpen),
    excludeSemantics: true,
    child: GestureDetector(
      key: const Key('card-handle'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _update(() => _cardOpen = !_cardOpen),
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < 0 && _cardOpen) _update(() => _cardOpen = false);
        if (v > 0 && !_cardOpen) _update(() => _cardOpen = true);
      },
      child: SizedBox(
        width: double.infinity,
        height: 22,
        child: Center(
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: t.muted.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.t});
  final MissalTokens t;

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(fontFamily: t.uiFont, fontSize: 12, color: t.ink);
    Widget key(String icon, Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MissalIcon(icon, size: 16, color: c),
        const SizedBox(width: 3),
        Text(label, style: small),
        const SizedBox(width: 10),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Scroll up. The line on the gold bar is where you are.',
          style: TextStyle(
            fontFamily: t.uiFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: t.accent,
          ),
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Bold',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' = the part you are at · '),
              TextSpan(
                text: 'Colored',
                style: TextStyle(color: t.people),
              ),
              const TextSpan(text: ' = you say it'),
            ],
          ),
          style: small,
        ),
        const SizedBox(height: 4),
        Wrap(
          runSpacing: 4,
          children: [
            key('aloud', t.muted, 'aloud'),
            key('silent', t.silent, 'silent'),
            key('sung', t.accent, 'sung'),
            key('bell', t.rubric, 'bell'),
            Text('Red = what to do', style: small.copyWith(color: t.rubric)),
          ],
        ),
      ],
    );
  }
}

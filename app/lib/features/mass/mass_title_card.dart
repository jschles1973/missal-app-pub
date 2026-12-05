// The Mass title card: title, form, date, rank, text size, Settings, the
// lower-right buttons and the day card.
part of 'mass_screen.dart';

extension _MassTitleCard on _MassScreenState {
  /// Lower-right buttons: reading line and key to the marks.
  Widget _buttons(MissalTokens t) {
    final button = _roundButton;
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
            _keyOpen ? 'Close the key' : 'Key to the marks',
            _keyOpen ? Icons.close : Icons.info_outline,
            () => _update(() => _keyOpen = !_keyOpen),
          ),
        ],
      ),
    );
  }

  /// The key to the marks, sliding up under the lower-right buttons, which stay on top (R3.20).
  Widget _keyPanel(MissalTokens t, double h) {
    void close() => _update(() => _keyOpen = false);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 200),
        builder: (_, y, child) =>
            FractionalTranslation(translation: Offset(0, y), child: child),
        child: Material(
          key: const Key('legend-panel'),
          color: t.chrome,
          elevation: 3,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: h * 0.75),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  key: const Key('legend-drag'),
                  behavior: HitTestBehavior.opaque,
                  onTap: close,
                  onVerticalDragEnd: (_) => close(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 4,
                        decoration: BoxDecoration(
                          color: t.muted,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                // Room under the list for the buttons that float over the panel.
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 64),
                    child: _scaled(_Legend(t: t)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Up and down a block, top right, sized and spaced as the lower-right buttons (Jason, R3.19).
  Widget _sectionJumps() {
    Widget jump(Key key, String tip, IconData icon, int step) {
      final to = _nextBlock(step);
      return Opacity(
        opacity: to == null ? .45 : 1,
        child: _roundButton(
          key,
          tip,
          icon,
          to == null ? null : () => _goToRow(to),
        ),
      );
    }

    return Positioned(
      right: 10,
      top: 4,
      child: Row(
        children: [
          jump(
            const Key('section-up'),
            'Previous prayer',
            Icons.keyboard_arrow_up,
            -1,
          ),
          jump(
            const Key('section-down'),
            'Next prayer',
            Icons.keyboard_arrow_down,
            1,
          ),
        ],
      ),
    );
  }

  /// A round button of the Mass screen, 8 px from the one on its left.
  Widget _roundButton(
    Key key,
    String tip,
    IconData icon,
    VoidCallback? onTap,
  ) => Padding(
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

  /// The header: the top bar, the title (it wraps), then the docked diagram.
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
                // The same corner ornaments as the Missal screen's feast card (Jason).
                child: Stack(
                  children: [
                    RaisedSurface(
                      key: const Key('mass-card'),
                      padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                      child: _scaled(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _title(t),
                            _dateRow(t),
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
                    const Positioned.fill(child: CornerOrnaments(card: true)),
                  ],
                ),
              ),
              _cardHandle(t),
            ],
          ),
        ),
      ),
    );
  }

  // The docked diagram under the title (Jason, 2026-11-28: no day details on the Mass card).
  Widget _details(MissalTokens t, TextStyle small) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 4, 4, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The diagram, centered below both sides (Jason).
        if (widget.settings.diagram && _at >= 0)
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

  /// One narrow row: the date and the kind of Mass, e.g. "Tuesday, Jan 19, 2027 · Modern Mass" (R3.2).
  Widget _dateRow(MissalTokens t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 12, 0),
    child: Text(
      '${widget.dateLine} · ${widget.subtitle.split('\n').last}',
      key: const Key('mass-date-row'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: t.uiFont,
        fontSize: 13,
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

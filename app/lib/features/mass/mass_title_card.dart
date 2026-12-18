// The Mass title card: title, form, date, text size, Settings and the
// lower-right buttons.
part of 'mass_screen.dart';

extension _MassTitleCard on _MassScreenState {
  /// Lower-right buttons: the reading line; the key has its own handle now (R3.20).
  Widget _buttons(MissalTokens t) {
    final button = _roundButton;
    final s = widget.settings;
    // Above Android's navigation bar, when the phone shows one (Jason).
    return Positioned(
      right: 10,
      bottom: 12 + MediaQuery.viewPaddingOf(context).bottom,
      // Hidden while the Key is open, so it covers neither the Key nor its handle (Jason, 2026-12-18).
      child: AnimatedBuilder(
        animation: _keyCtrl,
        builder: (_, row) =>
            _keyCtrl.value > 0.001 || _draggingKey ? const SizedBox() : row!,
        child: Row(
          children: [
            button(
              const Key('line-toggle'),
              s.readingLine ? 'Hide the reading line' : 'Show the reading line',
              s.readingLine ? Icons.horizontal_rule : Icons.drag_handle,
              () => s.update((x) => x.readingLine = !x.readingLine),
            ),
          ],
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

  /// A round button of the Mass screen (shared with the prayers' deck).
  Widget _roundButton(
    Key key,
    String tip,
    IconData icon,
    VoidCallback? onTap,
  ) => RoundButton(buttonKey: key, tip: tip, icon: icon, onTap: onTap);

  /// The row of the text block (spoken, sung or silent) [step] away; null at either end (Jason).
  int? _nextBlock(int step) {
    final from = _current >= 0 ? _current : _at;
    for (var k = from + step; k >= 0 && k < _rows.length; k += step) {
      if (_rows[k] case final _ItemRow r when r.item is Line && r.tick) {
        return k;
      }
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

  /// The header: the top bar, then the card that collapses to its handle.
  Widget _header(MissalTokens t, double size) {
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
              // The top bar stays when the card is hidden (Jason).
              _topBar(t, size),
              _cardArea(t),
              _cardHandle(t),
            ],
          ),
        ),
      ),
    );
  }

  /// The title and diagram on the theme's feast card (Jason).
  Widget _cardBody(MissalTokens t) => Padding(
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
              children: [_title(t), _dateRow(t), _details(t)],
            ),
          ),
        ),
        const Positioned.fill(child: CornerOrnaments(card: true)),
      ],
    ),
  );

  // The docked diagram under the title (Jason, 2026-11-28: no day details on the Mass card).
  Widget _details(MissalTokens t) => Padding(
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
}

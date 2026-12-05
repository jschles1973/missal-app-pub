// The Calendar's month view and the sheet for a picked day (R2).
part of 'calendar_screen.dart';

extension _CalendarMonth on _CalendarScreenState {
  /// The day cells of [month]; its seasons and colored dots go into [seasons] and [dots] for the key.
  Widget _grid(
    MissalTokens t,
    DateTime month, [
    Map<String, String>? seasons,
    Set<String>? dots,
  ]) {
    seasons ??= {};
    dots ??= {};
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final blank = first.weekday % 7; // Sunday first
    final cells = <Widget>[for (var i = 0; i < blank; i++) const SizedBox()];
    for (var n = 1; n <= days; n++) {
      final date = DateTime(month.year, month.month, n);
      final d = _day(date);
      final sc = d == null ? 'green' : _seasonColor(d);
      if (d != null) seasons.putIfAbsent(d.season, () => sc);
      final dot = d != null && _dot(d);
      if (dot) dots.add(d.color);
      final (_, tint) = _colors(t, sc);
      final sel = _CalendarScreenState._same(date, _sel);
      final today = _CalendarScreenState._same(date, widget.today);
      cells.add(
        Semantics(
          button: true,
          label:
              '${CalendarScreen._months[date.month - 1]} $n, '
              '${d?.titleEn ?? ''}',
          child: InkWell(
            key: Key('day-$n'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => _select(date),
            child: Container(
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(8),
                border: sel ? Border.all(color: t.ink, width: 2) : null,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      '$n',
                      style: TextStyle(
                        fontFamily: t.uiFont,
                        fontSize: 14,
                        fontWeight: date.weekday == DateTime.sunday
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: t.ink,
                      ),
                    ),
                  ),
                  if (today)
                    Positioned(top: 4, right: 5, child: _circle(6, t.ink)),
                  if (dot)
                    Positioned(
                      bottom: 5,
                      left: 0,
                      right: 0,
                      child: Center(child: _circle(7, _colors(t, d.color).$1)),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 7,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
      // Wider than tall, so six weeks, the day's card and the key fit on a phone (Jason).
      childAspectRatio: 1.1,
      children: cells,
    );
  }

  /// Moves the month view to [m]: sliding for the arrows, at once for a jump.
  void _goMonth(DateTime m, {bool slide = false}) {
    final page = _CalendarScreenState._pageOf(m).clamp(0, 101 * 12 - 1);
    _update(() => _month = _CalendarScreenState._monthOf(page));
    if (!_pages.hasClients) return;
    if (slide) {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      _pages.jumpToPage(page);
    }
  }

  /// The swiping grid, as tall as this month's weeks (R6.9).
  Widget _pager(MissalTokens t, Map<String, String> seasons, Set<String> dots) {
    _grid(t, _month, seasons, dots);
    final first = DateTime(_month.year, _month.month).weekday % 7;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = ((first + days) / 7).ceil();
    return LayoutBuilder(
      builder: (context, box) {
        final cell = (box.maxWidth - 6 * 3) / 7 / 1.1;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: weeks * cell + (weeks - 1) * 3,
          child: PageView.builder(
            key: const Key('month-pages'),
            controller: _pages,
            itemCount: 101 * 12,
            onPageChanged: (p) =>
                _update(() => _month = _CalendarScreenState._monthOf(p)),
            itemBuilder: (_, p) => _grid(t, _CalendarScreenState._monthOf(p)),
          ),
        );
      },
    );
  }

  Widget _monthView(MissalTokens t) {
    final seasons = <String, String>{}; // season name -> color
    final dots = <String>{};
    final grid = _pager(t, seasons, dots);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('month-prev'),
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: _month.year <= 2000 && _month.month == 1
                  ? null
                  : () => _goMonth(
                      DateTime(_month.year, _month.month - 1),
                      slide: true,
                    ),
            ),
            // Tapping the title opens the year grid (Jason, R6.9).
            Expanded(
              child: InkWell(
                key: const Key('month-year-button'),
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  final y = await pickYear(context, _month);
                  if (y != null) _goMonth(DateTime(y, _month.month));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${CalendarScreen._months[_month.month - 1]} ${_month.year}',
                    key: const Key('month-title'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: t.ink,
                    ),
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                _update(() => _sel = widget.today);
                _goMonth(DateTime(_sel.year, _sel.month));
              },
              child: const Text('Today'),
            ),
            IconButton(
              key: const Key('month-next'),
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: _month.year >= 2100 && _month.month == 12
                  ? null
                  : () => _goMonth(
                      DateTime(_month.year, _month.month + 1),
                      slide: true,
                    ),
            ),
          ],
        ),
        // English | Latin where the timeline's title slider sits; no Both here (Jason).
        if (widget.form == 'TLM')
          Row(
            children: [
              const Spacer(),
              const SizedBox(width: 8),
              Expanded(
                child: SlideSwitch<bool>(
                  key: const Key('month-language'),
                  choices: const [(false, 'English'), (true, 'Latin')],
                  selected: widget.settings.monthLatin,
                  onChanged: (v) => _update(
                    () => widget.settings.update((s) => s.monthLatin = v),
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 4),
        const MarkedDivider(),
        const SizedBox(height: 10),
        _weekdays(),
        const SizedBox(height: 6),
        grid,
        // The picked day's card right under the month, then the divider and the key (Jason).
        const SizedBox(height: 12),
        _sheet(t, _sel),
        const SizedBox(height: 14),
        const MarkedDivider(),
        Center(
          child: TextButton.icon(
            key: const Key('color-key'),
            style: TextButton.styleFrom(foregroundColor: t.ink),
            onPressed: () => _update(() => _showKey = !_showKey),
            icon: Icon(_showKey ? Icons.expand_less : Icons.palette_outlined),
            label: Text(_showKey ? 'Hide color key' : 'Color key'),
          ),
        ),
        if (_showKey) ...[
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final e in seasons.entries)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _colors(t, e.value).$2,
                        border: Border.all(
                          color: _colors(t, e.value).$1,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        e.key,
                        style: TextStyle(fontSize: 14, color: t.ink),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (dots.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                for (final c in dots)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _circle(11, _colors(t, c).$1),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          _dotMeaning[c] ?? c,
                          style: TextStyle(fontSize: 13, color: t.ink),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  static const _dotMeaning = {
    'white': 'White or gold: Our Lord, Our Lady, saints',
    'red': 'Red: martyrs, apostles, the Holy Spirit',
    'violet': 'Violet: penance',
    'black': 'Black: the dead',
    'rose': 'Rose: joy within a penitential season',
    'green': 'Green',
  };

  Widget _circle(double size, Color c) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: c,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0x26000000)),
    ),
  );

  Widget _sheet(MissalTokens t, DateTime date) {
    final d = _day(date);
    final m = context.material;
    // The Missal screen's feast card: texture, rims and corner ornaments (Jason, 2026-11-28).
    return Stack(
      key: const Key('day-sheet'),
      children: [
        RaisedSurface(
          padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${TodayScreen.formatDate(date)}${d == null ? '' : ' · ${d.season}'}',
                style: TextStyle(fontSize: 13, color: m.cardMuted),
              ),
              const SizedBox(height: 4),
              Text(
                d == null
                    ? 'Not in the calendar.'
                    : widget.form == 'TLM' &&
                          widget.settings.monthLatin &&
                          d.titleLa.isNotEmpty
                    ? d.titleLa
                    : d.titleEn,
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 20,
                  height: 1.15,
                  color: m.cardInk,
                ),
              ),
              if (d != null) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (d.rank.isNotEmpty) d.rank,
                    '${d.color} vestments',
                    ?d.cycleLine,
                    ?d.holyDayLine,
                  ].join(' · '),
                  style: TextStyle(fontSize: 13, color: m.cardMuted),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  key: const Key('open-day'),
                  onPressed: () => Navigator.of(context).pop(date),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    backgroundColor: m.activeHi,
                    foregroundColor: m.activeInk,
                  ),
                  child: const Text('Open this Mass'),
                ),
              ],
            ],
          ),
        ),
        const Positioned.fill(child: CornerOrnaments(card: true)),
      ],
    );
  }

  // Its own band in the switches' style, so the corner branches never hide the letters (Jason).
  Widget _weekdays() {
    final m = context.material;
    return Container(
      key: const Key('weekday-row'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: m.edge),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [m.controlHi, m.controlLo],
        ),
        boxShadow: [
          BoxShadow(color: m.shadow, blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          for (final d in 'SMTWTFS'.split(''))
            Expanded(
              child: Text(
                d,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: m.controlInk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

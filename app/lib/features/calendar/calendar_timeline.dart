// The Calendar's timeline: a year of Sundays and feasts (R2).
part of 'calendar_screen.dart';

extension _CalendarTimeline on _CalendarScreenState {
  Widget _timeline(MissalTokens t) {
    final m = context.material;
    final s = widget.settings;
    final titles = widget.form == 'TLM'
        ? s.timelineTitles
        : TimelineTitles.english;
    final year = _sel.year;
    final rows = <Widget>[];
    String? head;
    var anchor = 0;
    for (
      var date = DateTime(year);
      date.year == year;
      date = DateTime(date.year, date.month, date.day + 1)
    ) {
      final d = _day(date);
      if (d == null || (!s.timelineAll && !_major(d, date))) continue;
      final h = '${d.season} ${date.year}';
      if (h != head) {
        head = h;
        final (c, _) = _colors(t, _seasonColor(d));
        rows.add(
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c, width: 2)),
            ),
            child: Text(
              h.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: t.muted,
              ),
            ),
          ),
        );
      }
      if (!date.isBefore(_sel) && anchor == 0) anchor = rows.length;
      final sel = _CalendarScreenState._same(date, _sel);
      final (c, _) = _colors(t, d.color);
      final first = anchor == rows.length;
      rows.add(
        KeyedSubtree(
          key: first ? _anchorKey : null,
          child: InkWell(
            onTap: () => _select(date),
            child: Container(
              color: _CalendarScreenState._same(date, widget.today)
                  ? t.highlight
                  : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(
                      '${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1]}\n'
                      '${CalendarScreen._months[date.month - 1].substring(0, 3)} ${date.day}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: m.controlInk,
                      ),
                    ),
                  ),
                  _circle(10, c),
                  const SizedBox(width: 10),
                  Expanded(child: _titles(t, m, d, titles)),
                ],
              ),
            ),
          ),
        ),
      );
      if (sel) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            // The same divider as the month view, above the picked day's card (Jason).
            child: Column(
              children: [
                const MarkedDivider(),
                const SizedBox(height: 12),
                _sheet(t, date),
              ],
            ),
          ),
        );
      }
    }
    // The year and divider stay put above the scrolling list, like the month view's header.
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous year',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_left),
              onPressed: year <= 2000
                  ? null
                  : () => _update(() => _sel = DateTime(year - 1, 12, 31)),
            ),
            Expanded(
              child: Text(
                '$year',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: t.ink,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next year',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_right),
              onPressed: year >= 2100
                  ? null
                  : () => _update(() => _sel = DateTime(year + 1)),
            ),
          ],
        ),
        _timelineSwitches(s),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: MarkedDivider(),
        ),
        Expanded(child: _timelineCard(rows)),
      ],
    );
  }

  // A tan card like the weekday band, ending just over the top of the foot picture (Jason).
  Widget _timelineCard(List<Widget> rows) {
    final m = context.material;
    final controller = ScrollController();
    final jump = (_sel.year, widget.settings.timelineAll);
    if (_jumpedFor != jump) {
      _jumpedFor = jump;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final row = _anchorKey.currentContext;
        if (row != null) Scrollable.ensureVisible(row, alignment: 0.05);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _restBranches());
    return Padding(
      key: _cardKey,
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        m.footer == null ? 16 : seasonBottomInset + 12,
      ),
      child: Container(
        key: const Key('timeline-card'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: m.edge),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [m.controlHi, m.controlLo],
          ),
          boxShadow: [
            BoxShadow(
              color: m.shadow,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        // A new list when the switch changes, so it opens at the picked day again.
        child: Scrollbar(
          key: ValueKey(widget.settings.timelineAll),
          controller: controller,
          thumbVisibility: true,
          // Every row is built, so the picked day can be found and scrolled to exactly.
          child: SingleChildScrollView(
            key: const Key('timeline'),
            controller: controller,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          ),
        ),
      ),
    );
  }

  // Season's top pair moves down from its standard place to rest on the box's top (Jason).
  void _restBranches() {
    final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || box == null || _view != _View.timeline) return;
    final top = box.localToGlobal(Offset.zero).dy + 4;
    final start = MediaQuery.paddingOf(context).top + seasonTopInset;
    final lower = top - _CalendarScreenState._restAbove - start;
    if ((seasonTopLower.value - lower).abs() > 0.5) {
      seasonTopLower.value = lower;
    }
  }

  // Both: English on the left, Latin on the right, the rank under the English (Jason).
  Widget _titles(
    MissalTokens t,
    ThemeMaterial m,
    CalendarDay d,
    TimelineTitles titles,
  ) {
    Text title(String s, double size) => Text(
      s,
      style: TextStyle(
        fontFamily: t.textFont,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: m.controlInk,
      ),
    );
    final la = d.titleLa.isNotEmpty ? d.titleLa : d.titleEn;
    final english = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title(titles == TimelineTitles.latin ? la : d.titleEn, 16),
        Text(d.rank, style: TextStyle(fontSize: 12, color: t.muted)),
      ],
    );
    if (titles != TimelineTitles.both) return english;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: english),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            la,
            key: const Key('timeline-latin-title'),
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.italic,
              height: 1.2,
              color: m.controlInk,
            ),
          ),
        ),
      ],
    );
  }

  // Key days or every day; English, both or Latin titles for the Latin Mass (R6.8, Jason).
  Widget _timelineSwitches(Settings s) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(
          child: SlideSwitch<bool>(
            key: const Key('timeline-days'),
            choices: const [(false, 'Key days'), (true, 'Every day')],
            selected: s.timelineAll,
            onChanged: (v) => _update(() => s.update((s) => s.timelineAll = v)),
          ),
        ),
        if (widget.form == 'TLM') ...[
          const SizedBox(width: 8),
          Expanded(
            child: SlideSwitch<TimelineTitles>(
              key: const Key('timeline-language'),
              choices: const [
                (TimelineTitles.english, 'English'),
                (TimelineTitles.both, 'Both'),
                (TimelineTitles.latin, 'Latin'),
              ],
              selected: s.timelineTitles,
              onChanged: (v) =>
                  _update(() => s.update((s) => s.timelineTitles = v)),
            ),
          ),
        ],
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import '../../ui/widgets/home_button.dart';
import '../../data/content_pack.dart';
import '../../domain/model.dart';
import '../../state/settings.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/footer.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/surface/slide_switch.dart';
import '../../ui/widgets/settings_button.dart';
import '../today/today_screen.dart';
import 'year_picker.dart';

part 'calendar_month.dart';
part 'calendar_timeline.dart';

enum _View { month, timeline }

/// The Calendar (R2): a month view or a timeline; see README.md.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.core,
    required this.settings,
    required this.form,
    required this.selected,
    required this.today,
    this.onSelect,
  });

  /// A day was tapped (the Season theme takes its color at once).
  final ValueChanged<DateTime>? onSelect;

  final ContentPack core;
  final Settings settings;

  /// 'OF' or 'TLM'.
  final String form;
  final DateTime selected;
  final DateTime today;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _sel = widget.selected;

  /// How far Season's top branches start above the timeline box, so they rest on it.
  static const _restAbove = 12.0;
  final _cardKey = GlobalKey();

  // The timeline's first row on or after the picked day, and the list it was scrolled to for.
  final _anchorKey = GlobalKey();
  Object? _jumpedFor;

  // The month view's pages: one per month from January 2000 to December 2100 (R6.9).
  late var _pages = PageController(initialPage: _pageOf(_month));
  static int _pageOf(DateTime m) => (m.year - 2000) * 12 + m.month - 1;
  static DateTime _monthOf(int page) =>
      DateTime(2000 + page ~/ 12, page % 12 + 1);

  @override
  void dispose() {
    _pages.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => seasonTopLower.value = 0,
    );
    super.dispose();
  }

  void _select(DateTime date) {
    setState(() => _sel = date);
    widget.onSelect?.call(date);
  }

  late DateTime _month = DateTime(_sel.year, _sel.month);
  _View _view = _View.month;
  // The color key stays hidden until asked for, so the foot picture shows (Jason).
  bool _showKey = false;
  final _cache = <DateTime, CalendarDay?>{};

  CalendarDay? _day(DateTime d) =>
      _cache.putIfAbsent(d, () => widget.core.day(d, form: widget.form));

  static bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The season's tint: violet, white, green or red.
  String _seasonColor(CalendarDay d) {
    final s = d.season;
    if (const {'Advent', 'Lent', 'Septuagesima', 'Passiontide'}.contains(s)) {
      return d.color == 'rose' ? 'rose' : 'violet';
    }
    if (s.startsWith('Christmas') || s.startsWith('Easter')) {
      return s == 'Easter Triduum' ? 'red' : 'white';
    }
    return 'green';
  }

  /// Feasts of the saints and of Our Lord get a dot.
  bool _dot(CalendarDay d) {
    if (widget.form == 'OF') {
      if (d.rank == 'Solemnity') return true;
      return !d.celebrationId.contains('.temp.') &&
          (d.rank == 'Feast' || d.rank == 'Memorial');
    }
    if (d.rank == 'I class' && !d.celebrationId.contains('.temp.')) {
      return true;
    }
    return !d.celebrationId.contains('.temp.') &&
        (d.rank == 'II class' || d.rank == 'III class');
  }

  bool _major(CalendarDay d, DateTime date) {
    if (date.weekday == DateTime.sunday) return true;
    return widget.form == 'OF'
        ? d.rank == 'Solemnity' || d.rank == 'Feast' || d.rank == 'Triduum'
        : d.rank == 'I class' || d.rank == 'II class';
  }

  (Color, Color) _colors(MissalTokens t, String c) {
    final l = t.liturgical;
    return switch (c) {
      'violet' => (l.violet, l.tintViolet),
      'rose' => (l.rose, l.tintRose),
      'red' => (l.red, l.tintRed),
      'black' => (l.black, l.tintBlack),
      'white' || 'gold' => (l.white, l.tintWhite),
      _ => (l.green, l.tintGreen),
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        // Clear, so the theme's top corners show as on the Missal start screen (Jason).
        backgroundColor: Colors.transparent,
        title: Column(
          children: [
            const Text('Calendar'),
            Text(
              widget.form == 'OF' ? 'Modern Mass (US)' : 'Latin Mass (1962)',
              style: TextStyle(fontSize: 12, color: t.muted),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            // The same slider as every view toggle (Jason).
            child: SizedBox(
              width: 150,
              child: SlideSwitch<_View>(
                key: const Key('calendar-view'),
                choices: const [
                  (_View.month, 'Month'),
                  (_View.timeline, 'Timeline'),
                ],
                selected: _view,
                onChanged: (v) => setState(() {
                  // A new month view opens at the month it shows.
                  if (v == _View.month && _view != v) {
                    _pages.dispose();
                    _pages = PageController(initialPage: _pageOf(_month));
                  }
                  _view = v;
                  _jumpedFor = null;
                  if (_view == _View.month) seasonTopLower.value = 0;
                }),
              ),
            ),
          ),
          SettingsIconButton(settings: widget.settings),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FooterWatermark(),
          _view == _View.month ? _monthView(t) : _timeline(t),
          // Season's top branches drape over the calendar, as over the start screen's card.
          Positioned.fill(
            child: CornerOrnaments(
              overCard: true,
              below: topBarHeight,
              bottomToo: _view == _View.timeline,
            ),
          ),
        ],
      ),
    );
  }

  void _update(VoidCallback f) => setState(f);
}

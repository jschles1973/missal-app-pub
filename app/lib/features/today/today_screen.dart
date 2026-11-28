import 'package:flutter/material.dart';

import '../../domain/assembler.dart';
import '../../domain/latin_mass.dart';
import '../../domain/model.dart';
import '../../domain/season_motif.dart';
import '../../platform/pack_files.dart';
import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../ui/theme/theme.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/footer.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/surface/slide_switch.dart';
import '../calendar/calendar_screen.dart';
import '../library/library_screen.dart';
import '../mass/mass_screen.dart';
import 'day_card.dart';
import 'day_strip.dart';
import '../../ui/widgets/square_icon_button.dart';
import '../../ui/widgets/settings_button.dart';
import '../../ui/widgets/silence_status.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/top_bar.dart';

/// The opening screen (R1.1, style guide §8.3); see README.md.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.now,
    required this.packs,
    required this.settings,
    this.silence = const SilenceService(),
  });

  final DateTime Function() now;
  final Future<Packs> Function() packs;

  /// Auto-silence on the phone, for the status line (R8.7).
  final SilenceService silence;
  final Settings settings;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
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

  static String formatDate(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}, ${d.year}';

  /// "Sunday, Nov 1, 2026": short enough for one line in the Mass header.
  static String formatShortDate(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1].substring(0, 3)} '
      '${d.day}, ${d.year}';

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Packs? _packs;
  String? _error;
  DateTime? _picked; // null: today
  String? _seasonKey; // the day and form the Season color was set for

  Settings get _s => widget.settings;

  DateTime get _today {
    final n = widget.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get _date => _picked ?? _today;

  @override
  void initState() {
    super.initState();
    widget.packs().then(
      (p) {
        if (mounted) setState(() => _packs = p);
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = '$e');
      },
    );
  }

  CalendarDay? _day(String form) => _packs?.core.day(_date, form: form);

  /// The Season theme takes [date]'s liturgical color and branch, app-wide, at once.
  void _season(DateTime date) {
    final d = _packs?.core.day(date, form: _s.form);
    final c = d?.color;
    if (d == null || c == null || c.isEmpty) return;
    final motif = seasonMotif(d);
    if (c != _s.seasonColor || motif != _s.seasonMotif) {
      _s.update((x) {
        x.seasonColor = c;
        x.seasonMotif = motif;
      });
    }
  }

  Future<void> _openCalendar() async {
    final p = _packs;
    if (p == null) return;
    final d = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute(
        builder: (_) => CalendarScreen(
          core: p.core,
          settings: _s,
          form: _s.form,
          selected: _date,
          today: _today,
          onSelect: _season,
        ),
      ),
    );
    if (d != null && mounted) {
      setState(() => _picked = d == _today ? null : d);
    }
    // Back without opening a day: the color goes back to this one.
    _season(_date);
  }

  void _openLibrary() {
    final p = _packs;
    if (p == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LibraryScreen(prayers: p.core.prayers, settings: _s),
      ),
    );
  }

  /// The saved kind of Latin Mass, if the picker offers it.
  String get _kind => kindNames.containsKey(_s.kind) ? _s.kind : 'low';

  void _begin() {
    final p = _packs!;
    final form = _s.form;
    final day = _day(form)!;
    final mass = Assembler(
      core: p.core,
      ordinary: p.ordinary,
    ).mass(_date, form: form, kind: _kind)!;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => seasonal(
          context,
          _s,
          day.color,
          MassScreen(
            title: day.titleEn,
            subtitle: form == 'TLM'
                ? 'Latin Mass (1962)\n${kindNames[_kind]}'
                : 'Modern Mass',
            dateLine: TodayScreen.formatShortDate(_date),
            mass: mass,
            settings: _s,
            silence: widget.silence,
            now: widget.now,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final day = _day(_s.form);
        final key = '$_date ${_s.form}';
        if (day != null && key != _seasonKey) {
          // After this frame, so a tapped Calendar day keeps its color; see README.md.
          _seasonKey = key;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _season(_date);
          });
        }
        return seasonal(
          context,
          _s,
          day?.color ?? '',
          Builder(
            builder: (context) {
              final t = context.tokens;
              return Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    const FooterWatermark(),
                    SafeArea(
                      child: Column(
                        children: [
                          TopBar(
                            title: const ScreenTitle('Missal', centered: true),
                            // Back to the main menu (R21.8).
                            back: Navigator.of(context).canPop(),
                            actions: [
                              SettingsIconButton(
                                settings: _s,
                                packs: _packs,
                                onCalendar: _openCalendar,
                                onLibrary: _openLibrary,
                              ),
                            ],
                          ),
                          Expanded(child: _body(context, t, day)),
                        ],
                      ),
                    ),
                    const Positioned.fill(
                      child: CornerOrnaments(overCard: true),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    MissalTokens t,
    CalendarDay? day,
  ) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        // The page fills the screen, so Begin Mass sits at its foot (Jason, 2026-11-28).
        sliver: SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DayStrip(
                today: _today,
                selected: _date,
                dayFor: (d) => _packs?.core.day(d, form: _s.form),
                onPick: (d) => setState(() => _picked = d == _today ? null : d),
              ),
              const SizedBox(height: 4),
              const MarkedDivider(),
              const SizedBox(height: 14),
              DayCard(
                dateLine:
                    (_picked == null ? 'Today · ' : '') +
                    TodayScreen.formatDate(_date),
                day: day,
                status: _status(day),
                actions: [
                  SquareIconButton(
                    key: const Key('back-to-today'),
                    icon: Icons.today_outlined,
                    tooltip: 'Back to today',
                    size: 30,
                    align: const Alignment(.4, 0),
                    onTap: _picked == null
                        ? null
                        : () => setState(() => _picked = null),
                  ),
                  SquareIconButton(
                    key: const Key('open-calendar'),
                    icon: Icons.calendar_month_outlined,
                    tooltip: 'Calendar',
                    size: 30,
                    align: const Alignment(-.4, 0),
                    onTap: _packs == null ? null : _openCalendar,
                  ),
                ],
                // The auto-silence status under the chips (Jason, 2026-11-28).
                trailing: SilenceStatusLine(
                  opensSchedule: true,
                  settings: _s,
                  service: widget.silence,
                  now: widget.now,
                  color: context.material.cardMuted,
                ),
              ),
              const SizedBox(height: 16),
              const MarkedDivider(),
              const SizedBox(height: 14),
              // One slider picks the Mass: the modern Mass, or the 1962 Low, High or Solemn High (Jason).
              SlideSwitch<String>(
                key: const Key('mass-picker'),
                choices: const [
                  ('OF', 'English'),
                  ('low', 'Low'),
                  ('high', 'High'),
                  ('solemn', 'Solemn'),
                ],
                selected: _s.form == 'OF' ? 'OF' : _kind,
                onChanged: (v) => _s.update((s) {
                  s.form = v == 'OF' ? 'OF' : 'TLM';
                  if (v != 'OF') s.kind = v;
                }),
              ),
              const SizedBox(height: 24),
              _beginButton(t, day),
              // Every style shows the crucifix, Season too (Jason, 2026-11-28).
              const SizedBox(height: 20),
              const Center(child: Crucifix()),
              // The foot picture keeps the bottom quarter (Jason, 2026-11-28).
              SizedBox(height: MediaQuery.sizeOf(context).height * .2),
            ],
          ),
        ),
      ),
    ],
  );

  String? _status(CalendarDay? day) => _error != null
      ? 'Could not open the missal: $_error'
      : _packs == null
      ? 'Opening the missal…'
      : day == null
      ? 'This date is not in the missal.'
      : null;

  // Raised parchment button with the theme's mark on each side (R22.7).
  Widget _beginButton(MissalTokens t, CalendarDay? day) {
    final m = context.material;
    final mark = ThemeMarkIcon(mark: m.mark, color: m.markColor);
    final enabled = day != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: RaisedSurface(
          key: const Key('begin-mass'),
          role: SurfaceRole.action,
          onTap: enabled ? _begin : null,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              mark,
              const SizedBox(width: 16),
              Text(
                'Begin Mass',
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: m.actionInk,
                ),
              ),
              const SizedBox(width: 16),
              ThemeMarkIcon(mark: m.mark, color: m.markColor, mirror: true),
            ],
          ),
        ),
      ),
    );
  }
}

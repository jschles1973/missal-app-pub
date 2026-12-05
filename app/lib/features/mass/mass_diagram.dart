// The sanctuary diagram in the Mass screen's title card, and the reading line's handles (R5.8).
part of 'mass_screen.dart';

extension _MassDiagram on _MassScreenState {
  /// The Latin Mass's book is on the Gospel side from the Gospel to the Communion verse.
  bool _gospelSide(int section) {
    final names = widget.mass.sections.map((s) => s.name).toList();
    final g = names.indexOf('Gospel');
    final c = names.indexOf('Communion Verse');
    return g >= 0 && section >= g && (c < 0 || section < c);
  }

  // The whole box, figures, pips and words, grown with the text size.
  Widget _sizedDiagram(Widget box, {Key? key}) => SizedBox(
    key: key,
    width: sanctuaryBoxWidth * _diagScale,
    height: sanctuaryBoxHeight * _diagScale,
    child: FittedBox(child: box),
  );

  /// The diagram in the title card (R5.8).
  Widget _dockedDiagram() => _sizedDiagram(
    key: const Key('diagram-top'),
    SanctuaryBox(
      form: widget.mass.form,
      pos: _pos[_at],
      up: _up[_at],
      gospelSide: _gospelSide(_section),
      solemn: widget.mass.kind == 'solemn',
    ),
  );

  /// A handle at one end of the reading line: press and slide it up or down.
  Widget _handle(MissalTokens t, double h, Key key) => GrabRegion(
    idle: SystemMouseCursors.basic,
    child: GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragUpdate: (d) {
        // The day card's space follows the line, so pin the text where it is (Jason).
        final shown = _positions.itemPositions.value.where((p) => p.index > 0);
        final pin = shown.isEmpty
            ? null
            : shown.reduce((a, b) => a.index < b.index ? a : b);
        _update(() {
          widget.settings.lineAt = (_line + d.delta.dy / h).clamp(0.08, 0.85);
        });
        if (pin != null && _list.isAttached) {
          _list.jumpTo(index: pin.index, alignment: pin.itemLeadingEdge);
        }
        _onScroll();
      },
      onVerticalDragEnd: (_) => widget.settings.saveLineAt(),
      child: SizedBox(
        width: 24,
        height: 28,
        child: Center(
          child: Container(
            width: 8,
            height: 24,
            decoration: BoxDecoration(
              color: t.accent,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    ),
  );
}

// The sanctuary diagram on the Mass screen: docked, floating or in the text,
// and dragging it between them (R5).
part of 'mass_screen.dart';

extension _MassDiagram on _MassScreenState {
  /// The Latin Mass's book is on the Gospel side from the Gospel to the Communion verse.
  bool _gospelSide(int section) {
    final names = widget.mass.sections.map((s) => s.name).toList();
    final g = names.indexOf('Gospel');
    final c = names.indexOf('Communion Verse');
    return g >= 0 && section >= g && (c < 0 || section < c);
  }

  Widget _diagram(MissalTokens t, BoxConstraints box) {
    final mode = _diagMode;
    if (mode == DiagramMode.off ||
        mode == DiagramMode.inText ||
        mode == DiagramMode.top ||
        _at < 0) {
      return const SizedBox();
    }
    if (_diagMin) return const SizedBox();
    final w = sanctuaryBoxWidth * _diagScale;
    final h = sanctuaryBoxHeight * _diagScale;
    final room = _diagRoom(box.biggest);
    _room = room;
    final sx = widget.settings.diagramX, sy = widget.settings.diagramY;
    final at =
        _diagAt ??
        (sx != null && sy != null
            ? Offset(4 + sx * room.width, 4 + sy * room.height)
            : null) ??
        Offset(
          box.maxWidth - w - 10,
          box.maxHeight -
              h -
              12 -
              56 -
              MediaQuery.viewPaddingOf(context).bottom,
        );
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: _dragSource(
        const Key('diagram'),
        _sizedDiagram(
          SanctuaryBox(
            form: widget.mass.form,
            pos: _pos[_at],
            up: _up[_at],
            gospelSide: _gospelSide(_section),
            seeThrough: mode == DiagramMode.see,
            solemn: widget.mass.kind == 'solemn',
            onMinimize: () => _update(() => _diagMin = true),
          ),
        ),
      ),
    );
  }

  // The whole box, figures, pips and words, grown with the text size.
  Widget _sizedDiagram(Widget box) => SizedBox(
    width: sanctuaryBoxWidth * _diagScale,
    height: sanctuaryBoxHeight * _diagScale,
    child: FittedBox(child: box),
  );

  /// How far the floating diagram can move across and down the text area.
  Size _diagRoom(Size area) => Size(
    (area.width - sanctuaryBoxWidth * _diagScale - 8).clamp(1, double.infinity),
    (area.height -
            sanctuaryBoxHeight * _diagScale -
            8 -
            MediaQuery.viewPaddingOf(context).bottom)
        .clamp(1, double.infinity),
  );

  /// Remember where the floating diagram was left, for next time (Jason).
  void _saveDiagramAt() {
    final at = _diagAt, room = _room;
    if (at == null || room == null) return;
    widget.settings.saveDiagramAt(
      ((at.dx - 4) / room.width).clamp(0, 1),
      ((at.dy - 4) / room.height).clamp(0, 1),
    );
  }

  /// A diagram the finger can pick up; it claims the drag so the Mass doesn't scroll.
  Widget _dragSource(Key key, Widget child) => Listener(
    key: key,
    onPointerDown: (e) {
      if (_dragPointer != null) return;
      final s = widget.settings;
      if (s.diagram == DiagramMode.float || s.diagram == DiagramMode.see) {
        s.diagramSee = s.diagram == DiagramMode.see;
      }
      _dragPointer = e.pointer;
      _grab = e.localPosition;
      _liveDocked = s.diagram == DiagramMode.top;
    },
    child: GrabRegion(
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (_) {},
        onPanUpdate: (_) {},
        child: child,
      ),
    ),
  );

  void _dragMove(PointerEvent e) {
    if (e.pointer != _dragPointer) return;
    final header = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    final area = _textArea.currentContext?.findRenderObject() as RenderBox?;
    if (header == null || area == null) return;
    final cardEdge = header.localToGlobal(Offset(0, header.size.height)).dy;
    final dock = e.position.dy < cardEdge;
    _update(() {
      _liveDocked = dock;
      if (dock) return;
      final room = _room = _diagRoom(area.size);
      final p = area.globalToLocal(e.position) - _grab;
      _diagMin = false;
      _diagAt = Offset(
        p.dx.clamp(4, 4 + room.width),
        p.dy.clamp(4, 4 + room.height),
      );
    });
  }

  void _dragEnd(PointerEvent e) {
    if (e.pointer != _dragPointer) return;
    _dragPointer = null;
    final dock = _liveDocked ?? false;
    _liveDocked = null;
    final s = widget.settings;
    if (!dock) _saveDiagramAt();
    final want = dock
        ? DiagramMode.top
        : (s.diagramSee ? DiagramMode.see : DiagramMode.float);
    if (s.diagram != want) {
      s.update((x) => x.diagram = want);
    } else {
      _update(() {});
    }
  }

  /// The docked diagram (At the top); drag it into the Mass to float it.
  Widget _dockedDiagram() {
    Widget box({bool flat = true}) => SanctuaryBox(
      form: widget.mass.form,
      pos: _pos[_at],
      up: _up[_at],
      gospelSide: _gospelSide(_section),
      seeThrough: false,
      flat: flat,
      solemn: widget.mass.kind == 'solemn',
      onMinimize: () {},
    );
    return _dragSource(const Key('diagram-top'), _sizedDiagram(box()));
  }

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

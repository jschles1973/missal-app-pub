// The Mass screen's two collapsible panels and their handles: each follows a
// finger while held, snaps open or closed on release, and at rest leaves only
// its handle showing; a double tap closes either (R3.2, R3.20).
part of 'mass_screen.dart';

extension _MassPanels on _MassScreenState {
  /// The card clipped to the controller's share of it, hiding upward behind the top bar.
  Widget _cardArea(MissalTokens t) => AnimatedBuilder(
    animation: _cardCtrl,
    builder: (_, _) {
      if (!_draggingCard && _cardCtrl.value <= 0.001) return const SizedBox();
      return ClipRect(
        key: const Key('card-clip'),
        child: Align(
          alignment: Alignment.bottomLeft,
          heightFactor: _cardCtrl.value,
          child: KeyedSubtree(
            key: _cardKey,
            child: _closeOnDoubleTap(true, _cardBody(t)),
          ),
        ),
      );
    },
  );

  /// The card's handle: slide up hides the card, slide down shows it; a tap toggles.
  Widget _cardHandle(MissalTokens t) => AnimatedBuilder(
    animation: _cardCtrl,
    builder: (_, _) {
      final open = _cardCtrl.value > 0.5;
      return Semantics(
        button: true,
        label: open ? 'Hide the title card' : 'Show the title card',
        excludeSemantics: true,
        onTap: () => _tapPanel(true),
        child: GestureDetector(
          key: const Key('card-handle'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _tapPanel(true),
          onVerticalDragStart: (_) => _startPanel(true),
          onVerticalDragUpdate: (d) => _movePanel(_cardCtrl, d, true),
          onVerticalDragEnd: (d) => _endPanel(d, true),
          child: _pill(t),
        ),
      );
    },
  );

  /// The key panel above its handle; at rest only the handle shows (R3.20).
  Widget _keyPanel(MissalTokens t, double h) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _keyCtrl,
          builder: (_, _) {
            if (!_draggingKey && _keyCtrl.value <= 0.001) {
              return const SizedBox();
            }
            return ClipRect(
              key: const Key('legend-clip'),
              child: Align(
                alignment: Alignment.topLeft,
                heightFactor: _keyCtrl.value,
                child: KeyedSubtree(
                  key: _keyPanelKey,
                  child: _closeOnDoubleTap(false, _legendBody(t, h)),
                ),
              ),
            );
          },
        ),
        _legendHandle(t),
      ],
    ),
  );

  /// The key itself; it fits without scrolling, so the cap is only a guard for huge text sizes.
  Widget _legendBody(MissalTokens t, double h) => Material(
    key: const Key('legend-panel'),
    color: t.chrome,
    elevation: 3,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: h * 0.75),
      child: SingleChildScrollView(child: _scaled(_Legend(t: t))),
    ),
  );

  /// The key's handle on the bottom edge: pull up opens, push down closes; a tap toggles.
  Widget _legendHandle(MissalTokens t) => AnimatedBuilder(
    animation: _keyCtrl,
    builder: (_, _) {
      final open = _keyCtrl.value > 0.5;
      return Semantics(
        button: true,
        label: open ? 'Close the key' : 'Key to the marks',
        excludeSemantics: true,
        onTap: () => _tapPanel(false),
        // Only the pill catches touches, so a scroll along the bottom edge stays a scroll (review of PR 27).
        child: SizedBox(
          width: double.infinity,
          height: 22,
          child: Center(
            child: GestureDetector(
              key: const Key('legend-handle'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _tapPanel(false),
              onVerticalDragStart: (_) => _startPanel(false),
              onVerticalDragUpdate: (d) => _movePanel(_keyCtrl, d, false),
              onVerticalDragEnd: (d) => _endPanel(d, false),
              child: SizedBox(width: 96, child: _pill(t)),
            ),
          ),
        ),
      );
    },
  );

  /// A double tap anywhere on a panel closes it, as a tap on its handle does (Jason, 2026-12-18).
  Widget _closeOnDoubleTap(bool card, Widget child) => GestureDetector(
    key: Key(card ? 'card-double-tap' : 'legend-double-tap'),
    behavior: HitTestBehavior.opaque,
    onDoubleTap: () {
      final c = card ? _cardCtrl : _keyCtrl;
      if (c.value >= 0.5) _tapPanel(card);
    },
    child: child,
  );

  /// The 40×5 pill both handles show, as wide as its parent allows.
  Widget _pill(MissalTokens t) => SizedBox(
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
  );

  /// Snaps [c] fully open or closed.
  void _snap(AnimationController c, bool open) => c.animateTo(
    open ? 1 : 0,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOut,
  );

  double? _heightOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    return (box != null && box.hasSize) ? box.size.height : null;
  }

  void _setHeight(bool card, double h) {
    if (card) {
      _cardH = h;
    } else {
      _keyH = h;
    }
  }

  /// Caches the panel's height while it is open, then toggles it by tap.
  void _tapPanel(bool card) {
    final c = card ? _cardCtrl : _keyCtrl;
    final h = _heightOf(card ? _cardKey : _keyPanelKey);
    if (h != null && h > 0) _setHeight(card, h);
    _snap(c, c.value < 0.5);
  }

  /// Measures at a drag's start; a hidden panel is measured on the next frame.
  void _startPanel(bool card) {
    _update(() {
      if (card) {
        _draggingCard = true;
      } else {
        _draggingKey = true;
      }
    });
    final key = card ? _cardKey : _keyPanelKey;
    final h = _heightOf(key);
    if (h != null && h > 0) _setHeight(card, h);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final late = mounted ? _heightOf(key) : null;
      if (late != null && late > 0) _setHeight(card, late);
    });
  }

  /// Moves the panel with the finger: up hides the card and opens the key.
  void _movePanel(AnimationController c, DragUpdateDetails d, bool card) {
    final h = card ? _cardH : _keyH;
    if (h == null || h <= 0) return;
    final dy = card ? d.delta.dy : -d.delta.dy;
    c.value = (c.value + dy / h).clamp(0.0, 1.0);
  }

  /// Lets go: velocity flings it shut or open, otherwise how far it was pulled.
  void _endPanel(DragEndDetails d, bool card) {
    _update(() {
      if (card) {
        _draggingCard = false;
      } else {
        _draggingKey = false;
      }
    });
    final c = card ? _cardCtrl : _keyCtrl;
    final v = d.primaryVelocity ?? 0;
    final open = card
        ? (v > 350 || (v.abs() <= 350 && c.value >= 0.5))
        : (v < -350 || (v.abs() <= 350 && c.value >= 0.5));
    _snap(c, open);
  }
}

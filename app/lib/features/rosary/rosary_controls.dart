// The rosary screen's controls: Back / Read aloud / Next, and the Select rosary picker with its Back. R23.
part of 'rosary_screen.dart';

extension _RosaryControls on _RosaryScreenState {
  Widget _controls() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      RoundButton(
        tip: 'Back',
        icon: Icons.skip_previous,
        onTap: at > 0 ? () => _go(-1) : null,
        gap: 0,
      ),
      RoundButton(
        key: const Key('read-aloud'),
        tip: reader.on ? 'Pause reading' : 'Read aloud',
        icon: reader.on ? Icons.pause : Icons.play_arrow,
        onTap: _toggleRead,
        gap: 28,
      ),
      RoundButton(
        tip: 'Next',
        icon: Icons.skip_next,
        onTap: at < steps.length - 1 ? () => _go(1) : null,
        gap: 28,
      ),
    ],
  );

  /// Select rosary (Jason 2026-12-16): the rosary shows, with a picker and Back at the top.
  Widget _pickPanel(MissalTokens t) => Positioned(
    left: 12,
    right: 12,
    top: 8,
    child: RaisedSurface(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('select-back'),
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _set(() => picking = false),
          ),
          const SizedBox(width: 8),
          Expanded(child: _picker(t)),
        ],
      ),
    ),
  );

  Widget _picker(MissalTokens t) => DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      key: const Key('rosary-preset'),
      value: views.preset,
      isExpanded: true,
      style: TextStyle(fontFamily: t.textFont, fontSize: 18, color: t.ink),
      items: [
        for (final e in rosaryPresets.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text('${e.key}  ${e.value}', softWrap: false),
          ),
      ],
      onChanged: (id) {
        if (id == null || id == views.preset) return;
        _set(() {
          old = null;
          phase = 0;
          _trans++;
        });
        views.reset(preset: id).then((_) => _prepare());
      },
    ),
  );
}

// Rosary Customization screen (R23.20, Jason 2026-12-21): pick Crucifix, Centerpiece, Ave mode/color, Variability,
// Pater variant or Sequence, Chain (when multiple exist), and grayed-out Accessories (TBD), with live preview.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/rosary/rosary_custom.dart';
import '../../state/rosary_custom_store.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/home_button.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/surface/raised.dart';
import 'action_button.dart';
import 'rosary_custom_preview.dart';
import 'rosary_custom_tiles.dart';
import 'rosary_viewer_screen.dart';

class RosaryCustomScreen extends StatefulWidget {
  const RosaryCustomScreen({super.key, required this.preset, this.store});
  final String preset;
  final RosaryCustomStore? store;

  static Future<void> open(
    BuildContext context,
    String preset, {
    RosaryCustomStore? store,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RosaryCustomScreen(preset: preset, store: store),
    ),
  );

  @override
  State<RosaryCustomScreen> createState() => _RosaryCustomScreenState();
}

class _RosaryCustomScreenState extends State<RosaryCustomScreen> {
  final _scroll = ScrollController();
  Map<String, dynamic>? _raw;
  RosaryOptions? _opts;
  RosaryCustom _draft = const RosaryCustom();

  RosaryCustomStore get _store => widget.store ?? RosaryCustomStore.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(RosaryCustomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset) {
      setState(() {
        _raw = null;
        _opts = null;
        _draft = const RosaryCustom();
      });
      _load();
    }
  }

  Future<void> _load() async {
    final txt = await rootBundle.loadString(
      'assets/rosary/${widget.preset}/sheet.json',
    );
    if (!mounted) return;
    final raw = jsonDecode(txt) as Map<String, dynamic>;
    setState(() {
      _raw = raw;
      _opts = RosaryOptions.fromSheet(raw);
      _draft = _store.forRosary(widget.preset);
    });
  }

  Future<void> _apply() async {
    await _store.save(widget.preset, _draft);
    if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  void _reset() => setState(() => _draft = const RosaryCustom());

  @override
  Widget build(BuildContext context) {
    final raw = _raw, opts = _opts;
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: const ScreenTitle('Customize Rosary'),
        actions: [
          TextButton(
            key: const Key('custom-reset-top'),
            onPressed: _reset,
            child: const Text('Reset'),
          ),
        ],
      ),
      body: raw == null || opts == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, raw, opts),
    );
  }

  Widget _body(
    BuildContext context,
    Map<String, dynamic> raw,
    RosaryOptions opts,
  ) {
    final eff = _draft.applyToSheetJson(raw);
    final parts = (eff['cfg'] as Map<String, dynamic>)['parts'] as Map;
    final aveMode = _draft.aveMode ?? opts.defaultAveMode;
    final variation = _draft.variation ?? opts.defaultVariation;
    final paterMode = _draft.paterMode ?? opts.defaultPaterMode;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: RosaryCustomPreview(
              preset: widget.preset,
              effectiveSheet: eff,
              custom: _draft,
              options: opts,
              onFullScreen: () => RosaryViewerScreen.open(
                context,
                widget.preset,
                customOverride: _draft,
              ),
            ),
          ),
          Expanded(
            child: Scrollbar(
              key: const Key('custom-scrollbar'),
              controller: _scroll,
              thumbVisibility: true,
              interactive: true,
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomPartCarousel(
                      preset: widget.preset,
                      title: 'CRUCIFIX',
                      items: opts.crucifixes,
                      active: parts['CX'] as String,
                      onPick: (v) =>
                          setState(() => _draft = _draft.copyWith(crucifix: v)),
                      keyPrefix: 'cx',
                    ),
                    CustomPartCarousel(
                      preset: widget.preset,
                      title: 'CENTERPIECE',
                      items: opts.centerpieces,
                      active: parts['CP'] as String,
                      onPick: (v) => setState(
                        () => _draft = _draft.copyWith(centerpiece: v),
                      ),
                      keyPrefix: 'cp',
                    ),
                    _aveSection(
                      context,
                      opts,
                      aveMode,
                      parts['AB'] as String,
                      variation,
                    ),
                    _paterSection(
                      context,
                      opts,
                      paterMode,
                      parts['PB'] as String,
                    ),
                    if (opts.chains.length > 1)
                      customPartSection(
                        context,
                        preset: widget.preset,
                        title: 'CHAIN / CORD',
                        items: opts.chains,
                        active: parts['CC'] as String,
                        onPick: (v) =>
                            setState(() => _draft = _draft.copyWith(chain: v)),
                        keyPrefix: 'cc',
                      ),
                    customAccessoriesPlaceholder(context),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(
              children: [
                OutlinedButton(
                  key: const Key('custom-reset-default'),
                  onPressed: _reset,
                  child: const Text('Reset Default'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ActionButton(
                    key: const Key('custom-apply'),
                    label: 'Apply Customization',
                    onTap: _apply,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _aveSection(
    BuildContext context,
    RosaryOptions opts,
    String aveMode,
    String curAb,
    String variation,
  ) {
    final t = context.tokens;
    final canMulti = opts.aves.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        customHeading(
          context,
          'AVE BEADS',
          opts.aveLocked ? 'Locked pattern' : '${opts.aves.length} colors',
        ),
        if (opts.aveLocked) ...[
          RaisedSurface(
            padding: const EdgeInsets.all(10),
            child: Text(
              opts.aveLockNote ?? 'Fixed color pattern for this rosary.',
              style: TextStyle(fontFamily: t.textFont, color: t.muted),
            ),
          ),
          if (opts.hasGemPalette) ...[
            const SizedBox(height: 8),
            Text(
              'Bead Finish',
              style: TextStyle(
                fontFamily: t.textFont,
                fontSize: 13.5,
                color: t.muted,
              ),
            ),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              key: const Key('custom-ave-finish'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'pearl', label: Text('Pearl')),
                ButtonSegment(value: 'gem', label: Text('Gem')),
              ],
              selected: {_draft.aveFinish ?? 'pearl'},
              onSelectionChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(aveFinish: v.first)),
            ),
          ],
        ] else ...[
          if (canMulti)
            SegmentedButton<String>(
              key: const Key('custom-ave-mode'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'mono', label: Text('Single')),
                ButtonSegment(value: 'multi', label: Text('Multi-color')),
                ButtonSegment(value: 'by_decade', label: Text('By Decade')),
              ],
              selected: {aveMode},
              onSelectionChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(aveMode: v.first)),
            ),
          const SizedBox(height: 8),
          if (aveMode == 'mono')
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in opts.aves)
                  customPartTile(
                    context,
                    key: Key('custom-ave-$id'),
                    preset: widget.preset,
                    id: id,
                    selected: id == curAb,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(aveMode: 'mono', ave: id),
                    ),
                  ),
              ],
            )
          else if (aveMode == 'multi')
            RaisedSurface(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final id in opts.aves)
                          PartLoupeTrigger(
                            preset: widget.preset,
                            id: id,
                            fallbackSize: 24,
                            builder: (_, imgKey) => Image.asset(
                              'assets/rosary/${widget.preset}/$id.webp',
                              key: imgKey,
                              width: 24,
                              height: 24,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('custom-reshuffle'),
                    onPressed: () => setState(
                      () => _draft = _draft.copyWith(
                        seed: ((_draft.seed ?? 0) + 1) % 9999,
                      ),
                    ),
                    icon: const Icon(Icons.shuffle, size: 18),
                    label: const Text('Reshuffle'),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 10),
        Text(
          'Bead Variability',
          style: TextStyle(
            fontFamily: t.textFont,
            fontSize: 13.5,
            color: t.muted,
          ),
        ),
        const SizedBox(height: 6),
        SegmentedButton<String>(
          key: const Key('custom-variability'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'none', label: Text('None')),
            ButtonSegment(value: 'subtle', label: Text('Mild')),
            ButtonSegment(value: 'strong', label: Text('Full')),
          ],
          selected: {variation},
          onSelectionChanged: (v) =>
              setState(() => _draft = _draft.copyWith(variation: v.first)),
        ),
      ],
    );
  }

  Widget _paterSection(
    BuildContext context,
    RosaryOptions opts,
    String paterMode,
    String curPb,
  ) {
    final t = context.tokens;
    final multi = opts.paters.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        customHeading(
          context,
          'PATER BEADS',
          opts.paterLocked
              ? 'Locked sequence'
              : '${opts.paters.length} variant${multi ? 's' : ''}',
        ),
        if (opts.paterLocked)
          RaisedSurface(
            padding: const EdgeInsets.all(10),
            child: Text(
              opts.paterLockNote ?? 'Fixed sequence for this rosary.',
              style: TextStyle(fontFamily: t.textFont, color: t.muted),
            ),
          )
        else if (multi) ...[
          SegmentedButton<String>(
            key: const Key('custom-pater-mode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'mono', label: Text('Single')),
              ButtonSegment(value: 'series', label: Text('Sequence')),
            ],
            selected: {paterMode},
            onSelectionChanged: (v) =>
                setState(() => _draft = _draft.copyWith(paterMode: v.first)),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (idx, id) in opts.paters.indexed)
              customPartTile(
                context,
                key: Key('custom-pater-$id'),
                preset: widget.preset,
                id: id,
                selected: opts.paterLocked || paterMode == 'series'
                    ? true
                    : id == curPb,
                badge: (opts.paterLocked || paterMode == 'series') && multi
                    ? '#${idx + 1}'
                    : null,
                onTap: opts.paterLocked
                    ? () {}
                    : () => setState(
                        () => _draft = _draft.copyWith(
                          paterMode: 'mono',
                          pater: id,
                        ),
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

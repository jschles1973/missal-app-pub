// Rosary engine: what one view draws, in canvas px (1444 x 2056): warped chains, beads, medal and crucifix,
// each with its depth (0 = sharp foreground, 1 = far), plus the foreground strand and the hand nodes. Task 1.
import 'dart:typed_data';

import 'bead_pattern.dart';
import 'spline.dart';

/// A chain/cord bent along [curve]: per sample its zoom [k], depth [z], tile row [along] (tile px) and width factor.
class ChainRun {
  ChainRun(
    this.curve,
    this.k,
    this.z,
    this.along,
    this.sigma,
    this.tileScale, [
    this.widen,
  ]);
  final Curve curve;
  final Float64List k, z, along;
  final double
  sigma; // which side of the tile faces the curve's normal (decades.warp_curve)
  final double tileScale; // canvas px per tile px at zoom 1
  final Float64List? widen; // cord width match near the strand (decades WCORR)
  // double chain (Jason 2026-12-19): each chain's centre (tile px from the line) and where chain is drawn at all
  Float64List? centre;
  Uint8List? gate;
  double twinS = 0,
      chainHalf =
          0; // tile px: centre spacing of the two chains, half a chain's width
}

/// One part image drawn centred at [at]: [scale] canvas px per part px, cord turn [turn] (radians).
class Sprite {
  Sprite(
    this.image,
    this.at,
    this.scale, {
    this.turn = 0,
    this.orient,
    this.vary,
    this.z = 0,
    this.kind = 'AB',
  });
  final String image, kind;
  final Pt at;
  final double scale, turn, z;
  final Orientation? orient;
  final Variation? vary;
}

/// A part placed by an affine map from part px to canvas px (medal turned along the loop, crucifix upright).
class Placed {
  Placed(this.image, this.a, this.b, this.c, this.d, this.tx, this.ty, this.z);
  final String image;
  final double a,
      b,
      c,
      d,
      tx,
      ty,
      z; // x' = a x + b y + tx, y' = c x + d y + ty
}

/// The sharp strand's chain: straight, vertical, from y0 to y1 at x, tile row [phase] at y0.
class StraightChain {
  StraightChain(this.x, this.y0, this.y1, this.scale, this.phase);
  final double x, y0, y1, scale, phase;
}

/// A hand stop: where the pointer holds (bead centre and its half height) or the holder sits.
class Node {
  Node(this.at, this.half, this.kind);
  final Pt at;
  final double half;
  final String kind; // crucifix, pater, ave, chain, medal
}

class ViewPlan {
  ViewPlan({
    required this.chains,
    required this.beads,
    required this.fixed,
    required this.strandChain,
    required this.strand,
    required this.nodes,
    required this.beadLen,
    required this.crucifixCentre,
  });
  final List<ChainRun> chains;
  final List<Sprite> beads;
  final List<Placed> fixed;
  final StraightChain strandChain;
  final List<Placed> strandFixed = [];
  final List<ChainRun> strandRuns =
      []; // double chain: the sharp strand's chains (else strandChain)
  final List<Sprite> strand;
  final List<Node> nodes;
  final double beadLen; // longest background bead at zoom 1: sizes the depth masks along each curve
  final Pt crucifixCentre; // holder hand's palm point (intro)
}

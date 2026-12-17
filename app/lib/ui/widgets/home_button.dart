// The Home button (Jason 2026-12-17, style guide §10): on every screen two or more levels below the main menu,
// first in the top bar before the back arrow; it returns straight to the main menu. Depth is the route's own.
import 'package:flutter/material.dart';

/// Records how deep each screen sits (the main menu is depth 1).
class RouteDepth extends NavigatorObserver {
  static final instance = RouteDepth();
  final _depth = <Route<dynamic>, int>{};

  int of(Route<dynamic>? r) => r == null ? 1 : (_depth[r] ?? 1);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _depth[route] = previousRoute == null ? 1 : of(previousRoute) + 1;
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _depth[newRoute] = of(oldRoute);
    _depth.remove(oldRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _depth.remove(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _depth.remove(route);
}

/// Home (when two or more levels deep), then the back arrow: the leading part of every top bar.
class NavLeading extends StatelessWidget {
  const NavLeading({super.key});

  /// Room for both buttons, so titles stay put whether Home shows or not.
  static const width = 104.0;

  static bool showsHome(BuildContext context) =>
      RouteDepth.instance.of(ModalRoute.of(context)) >= 3;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (showsHome(context))
        IconButton(
          key: const Key('home'),
          tooltip: 'Home',
          icon: const Icon(Icons.home_outlined),
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      if (Navigator.of(context).canPop()) const BackButton(),
    ],
  );
}

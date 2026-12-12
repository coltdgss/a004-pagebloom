// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// Rebuilds the whole widget tree from scratch, so the gates run again: after
/// an import (back to Today) or Delete all data (back to Welcome, SCR-02).
class RestartScope extends StatefulWidget {
  const RestartScope({super.key, required this.child});
  final Widget child;

  static void restart(BuildContext context) =>
      context.findAncestorStateOfType<_RestartScopeState>()?._restart();

  @override
  State<RestartScope> createState() => _RestartScopeState();
}

class _RestartScopeState extends State<RestartScope> {
  Key _key = UniqueKey();

  void _restart() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}

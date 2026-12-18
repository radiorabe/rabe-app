/// RaBe Scaffold — a branded page wrapper.
///
/// Provides consistent structure across all screens:
/// editorial header with branding, generous padding,
/// and SafeArea handling.
library;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A branded scaffold that wraps content in the RaBe editorial style.
///
/// Mirrors the rabe.ch layout: bold header, generous whitespace,
/// content centered vertically with clear section separation.
class RabeScaffold extends StatelessWidget {
  const RabeScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
          child: body,
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

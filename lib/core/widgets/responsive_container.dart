import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Wadah tata letak responsif yang membatasi lebar baca pada tablet/desktop Web
/// agar nyaman dibaca anak SD dan bebas overflow pada layar ponsel kecil.
class ResponsiveReadingContainer extends StatelessWidget {
  const ResponsiveReadingContainer({
    super.key,
    required this.child,
    this.maxWidth = AppMetrics.maxReadingWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../core/brand.dart';

/// The SIMS Folded Prism symbol, announced once as the app name. [glow] is the
/// luminous planar version for SIMS Night surfaces (splash); otherwise the
/// full-colour mark for light plates.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 96, this.glow = false, super.key});
  final double size;
  final bool glow;

  static const asset = 'assets/brand/sims-symbol.png';
  static const glowAsset = 'assets/brand/sims-symbol-glow.png';

  @override
  Widget build(BuildContext context) => Semantics(
    label: appName,
    image: true,
    child: Image.asset(
      glow ? glowAsset : asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    ),
  );
}

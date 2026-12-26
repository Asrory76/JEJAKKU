import 'package:flutter/material.dart';

/// Skala elevasi & bayangan berdasarkan docs/DESIGN-uber.md.
abstract final class AppShadows {
  /// Level 0: datar tanpa bayangan (default kartu dan permukaan).
  static const List<BoxShadow> level0 = <BoxShadow>[];

  /// Level 1: Subtle Drop — rgba(0, 0, 0, 0.12) 0px 4px 16px 0px.
  static const List<BoxShadow> level1 = <BoxShadow>[
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.12),
      offset: Offset(0, 4),
      blurRadius: 16,
      spreadRadius: 0,
    ),
  ];

  /// Level 2: Card Drop — rgba(0, 0, 0, 0.16) 0px 4px 16px 0px.
  static const List<BoxShadow> level2 = <BoxShadow>[
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.16),
      offset: Offset(0, 4),
      blurRadius: 16,
      spreadRadius: 0,
    ),
  ];

  /// Level 3: Pill Float — rgba(0, 0, 0, 0.16) 0px 2px 8px 0px.
  static const List<BoxShadow> level3 = <BoxShadow>[
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.16),
      offset: Offset(0, 2),
      blurRadius: 8,
      spreadRadius: 0,
    ),
  ];
}

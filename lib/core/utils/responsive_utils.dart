import 'package:flutter/material.dart';

/// Näytön kokoluokat.
enum ScreenSize { small, medium, large, extraLarge }

/// Palauttaa näytön kokoluokan leveyden perusteella.
ScreenSize getScreenSize(double width) {
  if (width < 600) return ScreenSize.small;
  if (width < 840) return ScreenSize.medium;
  if (width < 1200) return ScreenSize.large;
  return ScreenSize.extraLarge;
}

/// Laskee ruudukon sarakkeiden määrän leveyden perusteella.
int getGridColumnCount(double width) {
  final size = getScreenSize(width);
  switch (size) {
    case ScreenSize.small: return 1;
    case ScreenSize.medium: return 2;
    case ScreenSize.large: return 3;
    case ScreenSize.extraLarge: return 4;
  }
}

/// Tarkistaa onko laite mobiililaite.
bool isMobile(BuildContext context) => MediaQuery.of(context).size.width < 600;
/// Tarkistaa onko laite työpöytälaite.
bool isDesktop(BuildContext context) => MediaQuery.of(context).size.width >= 840;

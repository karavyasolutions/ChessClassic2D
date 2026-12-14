import '../../chess/models/piece.dart';

/// Every asset path in the app lives here.
///
/// Replacing branding: drop the final files into `assets/logos/` and point
/// [logo] at it. No screen references asset paths directly.
abstract final class AppAssets {
  /// Final application logo used by the home and splash screens.
  static const String? logo = 'assets/logos/logo.jpeg';

  static String piece(Piece piece, {String set = 'classic'}) =>
      'assets/pieces/$set/${piece.assetCode}.svg';
}

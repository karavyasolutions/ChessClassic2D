import '../../chess/models/piece.dart';

/// Every asset path in the app lives here.
///
/// Replacing branding: drop the final files into `assets/logos/` and point
/// [logo] at it. No screen references asset paths directly.
abstract final class AppAssets {
  /// Final application logo. `null` = use the built-in placeholder wordmark
  /// (see `AppLogo`). Set to e.g. `'assets/logos/logo.png'` (or `.svg`) once
  /// the final logo is supplied.
  static const String? logo = null;

  static String piece(Piece piece, {String set = 'classic'}) =>
      'assets/pieces/$set/${piece.assetCode}.svg';
}

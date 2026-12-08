/// Route paths. Screens navigate only through these constants.
abstract final class Routes {
  static const splash = '/';
  static const home = '/home';
  static const newGame = '/new-game';
  static const game = '/game';
  static const result = '/result';
  static const review = '/review';
  static const puzzles = '/puzzles';
  static const savedGames = '/saved-games';
  static const howToPlay = '/how-to-play';

  /// How to Play shown on first launch; "Got it" continues to Home.
  static const tutorial = '/welcome';
  static const settings = '/settings';
  static const privacyPolicy = '/settings/privacy';

  static String newGameFor(String mode) => '$newGame?mode=$mode';
}

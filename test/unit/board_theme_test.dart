import 'dart:io';

import 'package:chess_game/core/theme/board_theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads a JPEG's pixel size from its SOF marker (no image library needed).
(int, int) jpegSize(List<int> b) {
  var i = 2;
  while (i < b.length) {
    final marker = b[i + 1];
    final length = (b[i + 2] << 8) | b[i + 3];
    if (marker >= 0xC0 && marker <= 0xC2) {
      return ((b[i + 7] << 8) | b[i + 8], (b[i + 5] << 8) | b[i + 6]);
    }
    i += 2 + length;
  }
  throw StateError('no SOF marker');
}

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('theme ids are unique and byId falls back to Neon', () {
    final ids = BoardTheme.all.map((t) => t.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(BoardTheme.byId('walnut'), BoardTheme.walnut);
    expect(BoardTheme.byId('no-such-theme'), BoardTheme.neon);
    expect(BoardTheme.byId(null), BoardTheme.defaultTheme);
  });

  test('the textured themes are Walnut, Marble, Tournament and Midnight Glass', () {
    expect(
      BoardTheme.all.where((t) => t.texture != null).map((t) => t.id),
      unorderedEquals(['walnut', 'marble', 'tournament', 'midnight_glass']),
    );
    // Only the wood and marble boards have a wide frame with coordinates.
    expect(BoardTheme.all.where((t) => t.hasWideFrame).map((t) => t.id), unorderedEquals(['walnut', 'marble']));
  });

  test('wood, marble and tournament boards use the Staunton pieces', () {
    for (final t in [BoardTheme.walnut, BoardTheme.marble, BoardTheme.tournament]) {
      expect(t.pieceSet, 'staunton', reason: t.id);
    }
    expect(BoardTheme.neon.pieceSet, 'classic');
  });

  test('every board image exists, is bundled, and boards are square', () {
    expect(pubspec, contains('- assets/boards/'));
    for (final theme in BoardTheme.all) {
      for (final asset in theme.images) {
        final file = File(asset);
        expect(file.existsSync(), isTrue, reason: asset);
        expect(file.lengthSync(), lessThan(400 * 1024), reason: '$asset should stay small');
      }
      if (theme.texture != null) {
        final (w, h) = jpegSize(File(theme.texture!).readAsBytesSync());
        expect((w, h), (1024, 1024), reason: theme.texture);
      }
    }
  });

  test('every piece set has all twelve pieces and is bundled', () {
    for (final set in {for (final t in BoardTheme.all) t.pieceSet}) {
      expect(pubspec, contains('- assets/pieces/$set/'), reason: set);
      for (final side in ['w', 'b']) {
        for (final kind in ['K', 'Q', 'R', 'B', 'N', 'P']) {
          expect(File('assets/pieces/$set/$side$kind.svg').existsSync(), isTrue, reason: '$set/$side$kind');
        }
      }
    }
  });
}

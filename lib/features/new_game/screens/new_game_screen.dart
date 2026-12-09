import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/option_group.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../settings/providers/settings_providers.dart';
import '../widgets/time_control_selector.dart';

/// Screen 3: choose colour, difficulty and clock, then start.
/// For Two Players the colour and difficulty choices are hidden.
class NewGameScreen extends ConsumerStatefulWidget {
  const NewGameScreen({super.key, required this.mode});

  final GameMode mode;

  @override
  ConsumerState<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends ConsumerState<NewGameScreen> {
  late ColorChoice _color;
  late Difficulty _difficulty;
  late TimeControl _time;
  late bool _autoFlip;

  bool get _vsComputer => widget.mode == GameMode.computer;

  @override
  void initState() {
    super.initState();
    // Start from the user's previous choices.
    final s = ref.read(settingsProvider);
    _color = s.lastColor;
    _difficulty = s.lastDifficulty;
    _time = s.lastTimeControl;
    _autoFlip = s.lastAutoFlip;
  }

  Future<void> _start() async {
    final config = GameConfig(
      mode: widget.mode,
      timeControl: _time,
      difficulty: _vsComputer ? _difficulty : null,
      humanSide: _vsComputer ? _color.resolve() : Side.white,
      colorChoice: _color,
      autoFlip: !_vsComputer && _autoFlip,
    );

    // Remember the choices for next time. Two-player games don't touch the
    // computer-only choices.
    await ref.read(settingsProvider.notifier).update(
          (s) => _vsComputer
              ? s.copyWith(lastColor: _color, lastDifficulty: _difficulty, lastTimeControl: _time)
              : s.copyWith(lastTimeControl: _time, lastAutoFlip: _autoFlip),
        );

    if (mounted) context.pushReplacement(Routes.game, extra: config);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.lg);

    return AppScreen(
      title: _vsComputer ? 'NEW GAME' : 'TWO PLAYERS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_vsComputer) ...[
            OptionGroup<ColorChoice>(
              label: 'Play as',
              selected: _color,
              onChanged: (v) => setState(() => _color = v),
              items: const [
                OptionItem(ColorChoice.white, 'White', ButtonTone.primary),
                OptionItem(ColorChoice.black, 'Black', ButtonTone.neutral),
                OptionItem(ColorChoice.random, 'Random', ButtonTone.secondary),
              ],
            ),
            gap,
            OptionGroup<Difficulty>(
              label: 'Difficulty',
              columns: 2,
              selected: _difficulty,
              onChanged: (v) => setState(() => _difficulty = v),
              items: const [
                OptionItem(Difficulty.beginner, 'Beginner', ButtonTone.primary),
                OptionItem(Difficulty.easy, 'Easy', ButtonTone.secondary),
                OptionItem(Difficulty.medium, 'Medium', ButtonTone.neutral),
                OptionItem(Difficulty.hard, 'Hard', ButtonTone.destructive),
              ],
            ),
          ] else
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rotate board after each move', style: AppTextStyles.sectionLabel),
              subtitle: const Text('Each player sees the board from their side', style: AppTextStyles.caption),
              value: _autoFlip,
              onChanged: (v) => setState(() => _autoFlip = v),
            ),
          gap,
          TimeControlSelector(value: _time, onChanged: (v) => setState(() => _time = v)),
          const SizedBox(height: AppSpacing.xl),
          PillButton(label: 'Start', tone: ButtonTone.primary, onPressed: _start),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: 'Back',
            tone: ButtonTone.neutral,
            onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

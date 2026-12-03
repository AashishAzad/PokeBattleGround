import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// Plays back the server's battle script: the "result analysis" screen.
/// Both active Pokémon face off on a stage, HP bars drain, hits shake the
/// target, and a classic battle text box narrates every move. The whole
/// script is paced to finish in well under a minute, and can be skipped.
class BattleView extends StatefulWidget {
  final AuctionMatchState match;
  final String myUserId;
  final VoidCallback onFinished;

  const BattleView({
    super.key,
    required this.match,
    required this.myUserId,
    required this.onFinished,
  });

  @override
  State<BattleView> createState() => _BattleViewState();
}

class _BattleViewState extends State<BattleView> with TickerProviderStateMixin {
  // Long battles are sped up to fit roughly this long.
  static const _targetTotalMs = 60000;
  static const _minStepMs = 650;

  late final List<BattleEvent> _log = widget.match.battle!.log;
  late final int _me = math.max(0, widget.match.indexOf(widget.myUserId));
  late final int _rival = 1 - _me;
  late final double _speed;
  int _index = 0;
  Timer? _timer;
  bool _done = false;

  // Per-side hit (shake + flash) and lunge animations.
  late final List<AnimationController> _hit = List.generate(
    2,
    (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    ),
  );
  late final List<AnimationController> _lunge = List.generate(
    2,
    (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    ),
  );

  @override
  void initState() {
    super.initState();
    final total = _log.fold<int>(0, (sum, e) => sum + _baseDuration(e));
    _speed = math.min(1, _targetTotalMs / math.max(total, 1));
    _schedule();
  }

  int _baseDuration(BattleEvent e) => switch (e.kind) {
    BattleEventKind.info => 2200,
    BattleEventKind.sendOut => 1650,
    BattleEventKind.attack => 1950,
    BattleEventKind.miss => 1750,
    BattleEventKind.immune => 1750,
    BattleEventKind.faint => 1850,
  };

  void _schedule() {
    final ms = math.max(
      _minStepMs,
      (_baseDuration(_log[_index]) * _speed).round(),
    );
    _timer = Timer(Duration(milliseconds: ms), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (_index >= _log.length - 1) {
      _finish();
      return;
    }
    setState(() => _index++);
    final e = _log[_index];
    final side = e.side;
    if (side != null &&
        (e.kind == BattleEventKind.attack ||
            e.kind == BattleEventKind.miss ||
            e.kind == BattleEventKind.immune)) {
      _lunge[side].forward(from: 0);
      if (e.kind == BattleEventKind.attack) {
        _hit[1 - side].forward(from: 0);
      }
    }
    _schedule();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) widget.onFinished();
    });
    setState(() {});
  }

  void _skip() {
    _timer?.cancel();
    setState(() => _index = _log.length - 1);
    _finish();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [..._hit, ..._lunge]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = _log[_index];
    final progress = (_index + 1) / _log.length;
    final players = widget.match.players;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Header(progress: progress, done: _done, onSkip: _done ? null : _skip),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final stageHeight = math.min(340.0, width * 0.78);
            final spriteSize = math.min(150.0, width * 0.34);
            return ClipRRect(
              borderRadius: AppRadii.xlAll,
              child: Container(
                height: stageHeight,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.xlAll,
                  border: Border.all(color: Colors.white24, width: 1.4),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1B1F5C),
                      Color(0xFF3A2470),
                      Color(0xFF1F5A4A),
                      Color(0xFF123A30),
                    ],
                    stops: [0, 0.45, 0.62, 1],
                  ),
                ),
                child: Stack(
                  children: [
                    const Positioned.fill(child: _StageBackdrop()),
                    // Rival: top right.
                    Positioned(
                      right: width * 0.06,
                      top: stageHeight * 0.1,
                      child: _Combatant(
                        player: players[_rival],
                        activeIndex: event.active[_rival],
                        hp: event.hp[_rival][event.active[_rival]],
                        size: spriteSize,
                        isMe: false,
                        hit: _hit[_rival],
                        lunge: _lunge[_rival],
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.sm + 4,
                      top: AppSpacing.sm + 4,
                      child: _HpCard(
                        player: players[_rival],
                        isMe: false,
                        activeIndex: event.active[_rival],
                        hpList: event.hp[_rival],
                      ),
                    ),
                    // Me: bottom left.
                    Positioned(
                      left: width * 0.06,
                      bottom: stageHeight * 0.04,
                      child: _Combatant(
                        player: players[_me],
                        activeIndex: event.active[_me],
                        hp: event.hp[_me][event.active[_me]],
                        size: spriteSize * 1.1,
                        isMe: true,
                        hit: _hit[_me],
                        lunge: _lunge[_me],
                      ),
                    ),
                    Positioned(
                      right: AppSpacing.sm + 4,
                      bottom: AppSpacing.sm + 4,
                      child: _HpCard(
                        player: players[_me],
                        isMe: true,
                        activeIndex: event.active[_me],
                        hpList: event.hp[_me],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        _Commentary(log: _log, index: _index, mySide: _me),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final double progress;
  final bool done;
  final VoidCallback? onSkip;
  const _Header({required this.progress, required this.done, this.onSkip});

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      blur: 8,
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              const PokeBallLoader(size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BATTLE ANALYSIS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                      ),
                    ),
                    Text(
                      done
                          ? 'Prediction complete!'
                          : 'Simulating every move of the 6 vs 6 battle…',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (onSkip != null)
                TextButton.icon(
                  onPressed: onSkip,
                  icon: const Icon(Icons.fast_forward_rounded, size: 18),
                  label: const Text('Skip'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Container(color: Colors.white.withValues(alpha: 0.1)),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 400),
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    heightFactor: 1,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppGradients.electric,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageBackdrop extends StatelessWidget {
  const _StageBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _StagePainter());
  }
}

class _StagePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Spotlight.
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.15),
      size.width * 0.6,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.12),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.5, size.height * 0.15),
                radius: size.width * 0.6,
              ),
            ),
    );
    // Center line of the arena.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.68),
        width: size.width * 0.5,
        height: size.height * 0.16,
      ),
      line,
    );
    // Platforms.
    void platform(Offset c, double w, Color tint) {
      final rect = Rect.fromCenter(center: c, width: w, height: w * 0.26);
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              tint.withValues(alpha: 0.45),
              tint.withValues(alpha: 0.12),
              Colors.transparent,
            ],
            stops: const [0, 0.7, 1],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect.deflate(w * 0.04),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    platform(
      Offset(size.width * 0.74, size.height * 0.5),
      size.width * 0.42,
      AuctionStyle.rival,
    );
    platform(
      Offset(size.width * 0.26, size.height * 0.9),
      size.width * 0.48,
      AuctionStyle.me,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Combatant extends StatelessWidget {
  final AuctionPlayer player;
  final int activeIndex;
  final int hp;
  final double size;
  final bool isMe;
  final AnimationController hit;
  final AnimationController lunge;

  const _Combatant({
    required this.player,
    required this.activeIndex,
    required this.hp,
    required this.size,
    required this.isMe,
    required this.hit,
    required this.lunge,
  });

  @override
  Widget build(BuildContext context) {
    final mon = player.team[activeIndex];
    final fainted = hp <= 0;
    return AnimatedBuilder(
      animation: Listenable.merge([hit, lunge]),
      builder: (context, child) {
        final shake = hit.isAnimating
            ? math.sin(hit.value * math.pi * 8) * 9 * (1 - hit.value)
            : 0.0;
        final l = lunge.isAnimating ? math.sin(lunge.value * math.pi) : 0.0;
        final dir = isMe ? 1 : -1;
        final flash = hit.isAnimating ? (1 - hit.value) : 0.0;
        return Transform.translate(
          offset: Offset(shake + l * 26 * dir, -l * 14 * dir),
          child: Stack(
            alignment: Alignment.center,
            children: [
              child!,
              if (flash > 0)
                IgnorePointer(
                  child: Container(
                    width: size * 0.8,
                    height: size * 0.8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.7 * flash),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: AnimatedSlide(
          key: ValueKey('${player.userId}-$activeIndex'),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeIn,
          offset: fainted ? const Offset(0, 0.35) : Offset.zero,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 500),
            opacity: fainted ? 0 : 1,
            child: Transform.flip(
              flipX: isMe,
              child: PokemonArtworkImage(
                url: mon.spriteUrl,
                size: size,
                semanticLabel: mon.name,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HpCard extends StatelessWidget {
  final AuctionPlayer player;
  final bool isMe;
  final int activeIndex;
  final List<int> hpList;

  const _HpCard({
    required this.player,
    required this.isMe,
    required this.activeIndex,
    required this.hpList,
  });

  @override
  Widget build(BuildContext context) {
    final mon = player.team[activeIndex];
    final hp = hpList[activeIndex];
    final accent = AuctionStyle.player(isMe);
    return Container(
      width: 168,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xE6140E33),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.8), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isMe ? 'YOU' : player.username.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          AnimatedSwitcher(
            duration: AppDurations.medium,
            child: Text(
              mon.name,
              key: ValueKey(mon.id),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Text(
                'HP',
                style: TextStyle(
                  color: AppColors.electricYellow,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(child: _HpBar(percent: hp)),
              const SizedBox(width: 6),
              SizedBox(
                width: 30,
                child: Text(
                  '$hp%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < hpList.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Opacity(
                    opacity: hpList[i] > 0 ? 1 : 0.3,
                    child: Greyscale(
                      enabled: hpList[i] <= 0,
                      child: Container(
                        decoration: i == activeIndex
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.9),
                                    blurRadius: 6,
                                  ),
                                ],
                              )
                            : null,
                        child: const PokeBall(size: 13),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HpBar extends StatelessWidget {
  final int percent;
  const _HpBar({required this.percent});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: percent / 100),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final color = value > 0.5
            ? AppColors.leafGreen
            : value > 0.2
            ? AppColors.electricYellow
            : AppColors.pokeRed;
        return ClipRRect(
          borderRadius: AppRadii.pillAll,
          child: Container(
            height: 7,
            color: Colors.white.withValues(alpha: 0.12),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color.lerp(color, Colors.white, 0.25)!, color],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The classic battle dialogue box: the newest line types itself out,
/// with the previous few lines fading above it.
class _Commentary extends StatelessWidget {
  final List<BattleEvent> log;
  final int index;
  final int mySide;
  const _Commentary({
    required this.log,
    required this.index,
    required this.mySide,
  });

  Color _colorFor(BattleEvent e) {
    if (e.kind == BattleEventKind.faint) return AppColors.pokeRed;
    if (e.kind == BattleEventKind.miss || e.kind == BattleEventKind.immune) {
      return AppColors.skyCyan;
    }
    if (e.side == null) return AppColors.electricYellow;
    return e.side == mySide ? AuctionStyle.me : const Color(0xFFFF8A95);
  }

  IconData _iconFor(BattleEvent e) => switch (e.kind) {
    BattleEventKind.attack =>
      (e.effectiveness ?? 1) > 1 ? Icons.bolt_rounded : Icons.flash_on_rounded,
    BattleEventKind.miss => Icons.air_rounded,
    BattleEventKind.immune => Icons.shield_rounded,
    BattleEventKind.faint => Icons.heart_broken_rounded,
    BattleEventKind.sendOut => Icons.catching_pokemon_rounded,
    BattleEventKind.info => Icons.campaign_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final start = math.max(0, index - 3);
    final history = [for (var i = start; i < index; i++) log[i]];
    final current = log[index];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xF0120C2E),
        borderRadius: AppRadii.lgAll,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 2.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < history.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Opacity(
                opacity: 0.3 + 0.15 * (i + 4 - history.length),
                child: _Line(
                  text: history[i].text,
                  icon: _iconFor(history[i]),
                  color: _colorFor(history[i]),
                ),
              ),
            ),
          _TypewriterLine(
            key: ValueKey(index),
            text: current.text,
            icon: _iconFor(current),
            color: _colorFor(current),
            emphasise: current.critical || (current.effectiveness ?? 1) > 1,
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final bool bold;
  const _Line({
    required this.text,
    required this.icon,
    required this.color,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: bold ? 15 : 13,
              height: 1.35,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _TypewriterLine extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final bool emphasise;
  const _TypewriterLine({
    super.key,
    required this.text,
    required this.icon,
    required this.color,
    required this.emphasise,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: math.min(700, text.length * 14)),
      builder: (context, t, _) {
        final shown = text.substring(0, (text.length * t).round());
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: emphasise ? 0.18 : 0.1),
            borderRadius: AppRadii.mdAll,
            border: Border(left: BorderSide(color: color, width: 3)),
          ),
          // The full line is laid out invisibly underneath so the box
          // keeps its final height while the text types itself out.
          child: Stack(
            children: [
              Opacity(
                opacity: 0,
                child: _Line(text: text, icon: icon, color: color, bold: true),
              ),
              _Line(text: shown, icon: icon, color: color, bold: true),
            ],
          ),
        );
      },
    );
  }
}

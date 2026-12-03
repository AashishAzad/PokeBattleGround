import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../type_clash/presentation/widgets/type_colors.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// The "SOLD!" moment: a Poké Ball wobbles, bursts open in a flash of
/// light, and the Pokémon pops out over spinning light rays in its type
/// colour, followed by who got it and for how much.
class RevealCard extends StatefulWidget {
  final AuctionReveal reveal;
  final String winnerName;
  final bool winnerIsMe;

  const RevealCard({
    super.key,
    required this.reveal,
    required this.winnerName,
    required this.winnerIsMe,
  });

  @override
  State<RevealCard> createState() => _RevealCardState();
}

class _RevealCardState extends State<RevealCard> with TickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: widget.reveal.how == AcquiredHow.auto ? 900 : 1700,
    ),
  )..forward();
  late final AnimationController _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _open.dispose();
    _rays.dispose();
    super.dispose();
  }

  String get _headline => switch (widget.reveal.how) {
    AcquiredHow.bid => 'SOLD!',
    AcquiredHow.kept => 'KEPT!',
    AcquiredHow.thrown => 'THROWN!',
    AcquiredHow.auto => 'AUTO-ASSIGNED',
  };

  String get _subline {
    final who = widget.winnerIsMe ? 'You' : widget.winnerName;
    final r = widget.reveal;
    return switch (r.how) {
      AcquiredHow.bid =>
        '$who won it for ${r.price} PokéCoin${r.price == 1 ? '' : 's'}',
      AcquiredHow.kept => '$who kept it — no coins spent',
      AcquiredHow.thrown =>
        widget.winnerIsMe
            ? 'Your rival threw it to you!'
            : 'You threw it to ${widget.winnerName}',
      AcquiredHow.auto =>
        widget.winnerIsMe
            ? "Yours automatically — your rival's team is full"
            : 'Goes to ${widget.winnerName} automatically — your team is full',
    };
  }

  @override
  Widget build(BuildContext context) {
    final mon = widget.reveal.pokemon;
    final typeColor = colorForType(mon.types.first);
    final accent = AuctionStyle.player(widget.winnerIsMe);

    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      borderColor: mon.tier.color.withValues(alpha: 0.7),
      borderWidth: 2,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          typeColor.withValues(alpha: 0.32),
          Colors.white.withValues(alpha: 0.04),
        ],
      ),
      child: AnimatedBuilder(
        animation: Listenable.merge([_open, _rays]),
        builder: (context, _) {
          final t = _open.value;
          final ballPhase = (t / 0.42).clamp(0.0, 1.0);
          final flash = t < 0.38
              ? 0.0
              : (1 - ((t - 0.38) / 0.25)).clamp(0.0, 1.0);
          final popT = ((t - 0.42) / 0.58).clamp(0.0, 1.0);
          final pop = Curves.elasticOut.transform(popT);
          final info = ((t - 0.6) / 0.4).clamp(0.0, 1.0);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _headline,
                style: TextStyle(
                  color: mon.tier.color,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  shadows: [
                    Shadow(
                      color: mon.tier.color.withValues(alpha: 0.8),
                      blurRadius: 18,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 220,
                width: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Spinning light rays behind the Pokémon.
                    Opacity(
                      opacity: popT,
                      child: Transform.rotate(
                        angle: _rays.value * 2 * math.pi,
                        child: CustomPaint(
                          size: const Size(240, 240),
                          painter: _RaysPainter(color: typeColor),
                        ),
                      ),
                    ),
                    if (t < 0.5)
                      Transform.rotate(
                        angle:
                            math.sin(ballPhase * math.pi * 4) *
                            0.35 *
                            (1 - ballPhase * 0.3),
                        alignment: Alignment.bottomCenter,
                        child: Transform.scale(
                          scale: 1 + (t > 0.38 ? (t - 0.38) * 6 : 0),
                          child: Opacity(
                            opacity: t > 0.38
                                ? (1 - (t - 0.38) / 0.12).clamp(0.0, 1.0)
                                : 1,
                            child: const PokeBall(size: 84),
                          ),
                        ),
                      ),
                    if (popT > 0)
                      Transform.scale(
                        scale: 0.2 + 0.8 * pop,
                        child: PokemonArtworkImage(
                          url: mon.spriteUrl,
                          size: 190,
                          semanticLabel: mon.name,
                        ),
                      ),
                    // White flash as the ball bursts open.
                    IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: flash),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Opacity(
                opacity: info,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - info)),
                  child: Column(
                    children: [
                      Text(
                        mon.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          TierChip(tier: mon.tier),
                          for (final type in mon.types) TypePill(type: type),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: AppRadii.pillAll,
                          border: Border.all(color: accent),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.reveal.how == AcquiredHow.bid) ...[
                              const PokeCoin(size: 18),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                _subline,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  final Color color;
  const _RaysPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    const rays = 14;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + radius * math.cos(a - 0.09),
          center.dy + radius * math.sin(a - 0.09),
        )
        ..lineTo(
          center.dx + radius * math.cos(a + 0.09),
          center.dy + radius * math.sin(a + 0.09),
        )
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(
      center,
      radius * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.5), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.45)),
    );
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.color != color;
}

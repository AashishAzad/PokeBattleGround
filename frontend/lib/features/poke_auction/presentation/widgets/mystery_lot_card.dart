import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// The centrepiece while a lot is open: a swirling mystery orb wrapped in
/// the bid clock, the clue briefing, and the current bid.
class MysteryLotCard extends StatelessWidget {
  final AuctionMatchState match;
  final AuctionLot lot;
  final DateTime? deadline;
  final String myUserId;

  const MysteryLotCard({
    super.key,
    required this.match,
    required this.lot,
    required this.deadline,
    required this.myUserId,
  });

  String _nameOf(String? userId) {
    if (userId == null) return '—';
    if (userId == myUserId) return 'You';
    return match.players.firstWhere((p) => p.userId == userId).username;
  }

  @override
  Widget build(BuildContext context) {
    final leaderIsMe = lot.leaderUserId == myUserId;
    final deciderIsMe = lot.deciderUserId == myUserId;
    final screen = MediaQuery.sizeOf(context);
    final compact = screen.height < 900 && screen.width < 600;
    final accent = switch (lot.mode) {
      LotMode.bid => AuctionStyle.player(leaderIsMe),
      LotMode.decide => AuctionStyle.player(deciderIsMe),
      LotMode.auto => AppColors.mysticPurple,
    };

    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      borderColor: Colors.white.withValues(alpha: 0.28),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.mysticPurple.withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0.04),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LotHeader(lot: lot, totalLots: match.totalLots),
          const SizedBox(height: AppSpacing.md),
          CountdownRing(
            deadline: deadline,
            totalMs: lot.timerTotalMs,
            // Smaller orb on short phone screens so the clues stay in view.
            size: compact ? 124 : 168,
            child: MysteryOrb(size: compact ? 96 : 132),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          // Bid status sits right under the clock so it stays visible on
          // short phone screens; the clues scroll below it.
          if (lot.mode == LotMode.bid)
            _BidStatus(
              bid: lot.highestBid,
              holder: _nameOf(lot.leaderUserId),
              accent: accent,
              lastRaise: match.bidLog.isEmpty ? null : match.bidLog.first,
              myUserId: myUserId,
            )
          else
            _DecisionStatus(
              decider: _nameOf(lot.deciderUserId),
              accent: accent,
              isMe: deciderIsMe,
            ),
          const SizedBox(height: AppSpacing.sm + 4),
          _Clues(key: ValueKey('clues-${lot.number}'), clues: lot.clues),
        ],
      ),
    );
  }
}

class _LotHeader extends StatelessWidget {
  final AuctionLot lot;
  final int totalLots;
  const _LotHeader({required this.lot, required this.totalLots});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            gradient: AppGradients.electric,
            borderRadius: AppRadii.pillAll,
            boxShadow: [
              BoxShadow(
                color: AppColors.electricYellow.withValues(alpha: 0.4),
                blurRadius: 12,
              ),
            ],
          ),
          child: Text(
            'LOT ${lot.number} / $totalLots',
            style: const TextStyle(
              color: AppColors.textOnAccent,
              fontWeight: FontWeight.w900,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const Spacer(),
        Text(
          lot.mode == LotMode.bid ? 'MYSTERY POKÉMON' : 'KEEP OR THROW',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 1.6,
          ),
        ),
      ],
    );
  }
}

class _Clues extends StatelessWidget {
  final List<String> clues;
  const _Clues({super.key, required this.clues});

  static const _icons = [
    Icons.visibility_rounded,
    Icons.menu_book_rounded,
    Icons.tips_and_updates_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < clues.length; i++)
          EntranceAnimation(
            delay: Duration(milliseconds: 250 + i * 380),
            offsetY: 14,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: AppRadii.mdAll,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _icons[i % _icons.length],
                      size: 18,
                      color: AppColors.electricYellow,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        clues[i],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BidStatus extends StatelessWidget {
  final int bid;
  final String holder;
  final Color accent;
  final BidLogEntry? lastRaise;
  final String myUserId;

  const _BidStatus({
    required this.bid,
    required this.holder,
    required this.accent,
    required this.lastRaise,
    required this.myUserId,
  });

  @override
  Widget build(BuildContext context) {
    final raise = lastRaise;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Column(
              children: [
                Text(
                  'CURRENT BID',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                CoinAmount(amount: bid, size: 34, color: AuctionStyle.coin),
              ],
            ),
            const SizedBox(width: AppSpacing.lg),
            Column(
              children: [
                Text(
                  'HELD BY',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: AppDurations.medium,
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.5),
                      end: Offset.zero,
                    ).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Container(
                    key: ValueKey(holder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.2),
                      borderRadius: AppRadii.pillAll,
                      border: Border.all(color: accent),
                    ),
                    child: Text(
                      holder,
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 20,
          child: AnimatedSwitcher(
            duration: AppDurations.medium,
            child: raise == null
                ? const SizedBox.shrink()
                : Text(
                    '${raise.userId == myUserId ? 'You' : raise.username} raised +${raise.raise} → ${raise.total}',
                    key: ValueKey('${raise.userId}-${raise.total}'),
                    style: TextStyle(
                      color: AuctionStyle.player(raise.userId == myUserId),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _DecisionStatus extends StatelessWidget {
  final String decider;
  final Color accent;
  final bool isMe;
  const _DecisionStatus({
    required this.decider,
    required this.accent,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: accent.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(Icons.gavel_rounded, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isMe
                  ? 'Only you have PokéCoins left — keep it for free, or throw it to your rival.'
                  : '$decider holds all the PokéCoins and decides who gets this one.',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A swirling sphere with a glowing "?" — the hidden Pokémon.
class MysteryOrb extends StatefulWidget {
  final double size;
  const MysteryOrb({super.key, this.size = 132});

  @override
  State<MysteryOrb> createState() => _MysteryOrbState();
}

class _MysteryOrbState extends State<MysteryOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return AnimatedBuilder(
      animation: _spin,
      builder: (context, _) {
        final t = _spin.value;
        final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 2);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.mysticPurple.withValues(
                  alpha: 0.35 + 0.25 * pulse,
                ),
                blurRadius: 30 + 12 * pulse,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Transform.rotate(
                    angle: t * 2 * math.pi,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: SweepGradient(
                          colors: [
                            Color(0xFF2B1B6B),
                            Color(0xFF7B4DFF),
                            Color(0xFF1E9BFF),
                            Color(0xFFFF5DA2),
                            Color(0xFF2B1B6B),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.35, -0.4),
                        radius: 0.9,
                        colors: [
                          Colors.white.withValues(alpha: 0.35),
                          const Color(0xCC120A33),
                        ],
                      ),
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: -t * 2 * math.pi,
                  child: PokeBall(
                    size: size * 0.86,
                    style: PokeBallStyle.outline,
                    outlineColor: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                Transform.scale(
                  scale: 0.94 + 0.08 * pulse,
                  child: ShaderMask(
                    shaderCallback: (rect) =>
                        AppGradients.brandText.createShader(rect),
                    child: Text(
                      '?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size * 0.58,
                        fontWeight: FontWeight.w900,
                        height: 1,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A ring that drains clockwise until [deadline], shifting from green to
/// yellow to red, with the seconds left shown in a badge.
class CountdownRing extends StatefulWidget {
  final DateTime? deadline;
  final int totalMs;
  final double size;
  final Widget child;

  const CountdownRing({
    super.key,
    required this.deadline,
    required this.totalMs,
    required this.size,
    required this.child,
  });

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _fraction = 1;
  int _remainingMs = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _tick())..start();
    _tick();
  }

  void _tick() {
    final deadline = widget.deadline;
    final remaining = deadline == null
        ? 0
        : deadline
              .difference(DateTime.now())
              .inMilliseconds
              .clamp(0, widget.totalMs);
    final fraction = widget.totalMs == 0 ? 0.0 : remaining / widget.totalMs;
    if ((fraction - _fraction).abs() > 0.002 || remaining != _remainingMs) {
      setState(() {
        _fraction = fraction;
        _remainingMs = remaining;
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Color get _color {
    if (_fraction > 0.6) {
      return Color.lerp(
        AppColors.electricYellow,
        AppColors.leafGreen,
        (_fraction - 0.6) / 0.4,
      )!;
    }
    if (_fraction > 0.3) {
      return Color.lerp(
        AppColors.sunsetOrange,
        AppColors.electricYellow,
        (_fraction - 0.3) / 0.3,
      )!;
    }
    return Color.lerp(
      AppColors.pokeRed,
      AppColors.sunsetOrange,
      _fraction / 0.3,
    )!;
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (_remainingMs / 1000).ceil();
    final urgent = _remainingMs > 0 && _remainingMs <= 2000;
    return SizedBox(
      width: widget.size,
      height: widget.size + 14,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: _RingPainter(fraction: _fraction, color: _color),
              child: Center(child: widget.child),
            ),
          ),
          Positioned(
            bottom: 0,
            child: AnimatedScale(
              scale: urgent ? 1.15 : 1,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF140E33),
                  borderRadius: AppRadii.pillAll,
                  border: Border.all(color: _color, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: _color.withValues(alpha: 0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_rounded, size: 14, color: _color),
                    const SizedBox(width: 4),
                    Text(
                      '${seconds}s',
                      style: TextStyle(
                        color: _color,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;
  final Color color;
  const _RingPainter({required this.fraction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    canvas.drawArc(
      arcRect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (fraction <= 0) return;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color;
}

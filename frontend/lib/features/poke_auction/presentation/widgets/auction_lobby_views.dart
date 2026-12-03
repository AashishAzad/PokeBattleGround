import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/pokemon_artwork.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';
import 'mystery_lot_card.dart';

/// Landing view: what the game is, how it works, and the big button.
class AuctionIntroView extends StatelessWidget {
  final VoidCallback onFindMatch;
  const AuctionIntroView({super.key, required this.onFindMatch});

  static const _rules = [
    (
      Icons.savings_rounded,
      'Both trainers get 25 PokéCoins to spend on 12 mystery Pokémon.',
    ),
    (
      Icons.visibility_off_rounded,
      "You never see who's up for auction — only three little clues.",
    ),
    (
      Icons.swap_horiz_rounded,
      'Turns alternate: the turn player holds each lot for 1 coin. You get 45 seconds to read the clues — outbid with +1 to +5 and the clock resets to 10 seconds.',
    ),
    (
      Icons.gavel_rounded,
      'Out of coins? Your rival gets every call: Keep it, or Throw it to you.',
    ),
    (
      Icons.groups_rounded,
      'Six Pokémon each. Once a team is full, the rest go to the other trainer.',
    ),
    (
      Icons.sports_mma_rounded,
      'Then the teams battle 6 vs 6 — more survivors means more points.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        EntranceAnimation(child: _Hero()),
        const SizedBox(height: AppSpacing.lg),
        EntranceAnimation(
          delay: const Duration(milliseconds: 120),
          child: GlassContainer(
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How it works',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                for (var i = 0; i < _rules.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.electricYellow.withValues(
                              alpha: 0.16,
                            ),
                            border: Border.all(
                              color: AppColors.electricYellow.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Icon(
                            _rules[i].$1,
                            size: 17,
                            color: AppColors.electricYellow,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _rules[i].$2,
                              style: const TextStyle(
                                color: Colors.white,
                                height: 1.35,
                              ),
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
        const SizedBox(height: AppSpacing.lg),
        EntranceAnimation(
          delay: const Duration(milliseconds: 220),
          child: GradientButton(
            label: 'Find a rival',
            icon: Icons.travel_explore_rounded,
            gradient: AppGradients.electric,
            foregroundColor: AppColors.textOnAccent,
            height: 60,
            fontSize: 18,
            onPressed: onFindMatch,
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  Widget _silhouette(int dexId, double angle) {
    return Transform.rotate(
      angle: angle,
      child: PokemonArtworkImage(
        url: PokemonArtwork.officialArtwork(dexId),
        size: 124,
        silhouette: true,
        silhouetteColor: const Color(0xFF3B2B8F),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 170,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                bottom: 0,
                child: _silhouette(PokemonArtwork.lucario, -0.16),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: _silhouette(PokemonArtwork.mewtwo, 0.16),
              ),
              const FloatingAnimation(child: MysteryOrb(size: 132)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PokeCoin(size: 26),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Bid blind. Battle big.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Radar sweep while waiting in the queue for a second trainer.
class AuctionSearchingView extends StatefulWidget {
  final VoidCallback onCancel;
  final String? preparingAgainst;
  const AuctionSearchingView({
    super.key,
    required this.onCancel,
    this.preparingAgainst,
  });

  @override
  State<AuctionSearchingView> createState() => _AuctionSearchingViewState();
}

class _AuctionSearchingViewState extends State<AuctionSearchingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preparing = widget.preparingAgainst != null;
    return GlassContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 190,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _RadarPainter(
                  t: _c.value,
                  color: preparing ? AppColors.leafGreen : AppColors.skyCyan,
                ),
                child: Center(
                  child: preparing
                      ? const PokeBallLoader(size: 64)
                      : const PokeBall(size: 64),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            preparing
                ? 'Rival found: ${widget.preparingAgainst}!'
                : 'Searching for a rival trainer…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            preparing ? 'Stocking the auction house with 12 mystery Pokémon…' : 'Poké Auction is a 1 vs 1 game. The match starts the moment another trainer joins.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (!preparing) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: widget.onCancel,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Cancel'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double t;
  final Color color;
  const _RadarPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        r * (0.35 + 0.65 * p),
        Paint()
          ..color = color.withValues(alpha: 0.5 * (1 - p))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    final sweep = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      sweep,
      t * 2 * math.pi,
      math.pi / 3,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: t * 2 * math.pi,
          endAngle: t * 2 * math.pi + math.pi / 3,
          colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.35)],
        ).createShader(sweep),
    );
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t || old.color != color;
}

/// "VS" splash shown for the first couple of seconds of a match.
class AuctionVersusView extends StatelessWidget {
  final AuctionMatchState match;
  final String myUserId;
  const AuctionVersusView({
    super.key,
    required this.match,
    required this.myUserId,
  });

  @override
  Widget build(BuildContext context) {
    final meIdx = math.max(0, match.indexOf(myUserId));
    final me = match.players[meIdx];
    final rival = match.players[1 - meIdx];

    Widget side(AuctionPlayer p, bool isMe, double from) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Transform.translate(
          offset: Offset(from * v, 0),
          child: Opacity(opacity: (1 - v).clamp(0, 1), child: child),
        ),
        child: Column(
          children: [
            PlayerAvatar(name: p.username, isMe: isMe, size: 78),
            const SizedBox(height: 10),
            Text(
              isMe ? 'You' : p.username,
              style: TextStyle(
                color: AuctionStyle.player(isMe),
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            CoinAmount(amount: p.coins, size: 18),
          ],
        ),
      );
    }

    return GlassContainer(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xl,
        horizontal: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(child: side(me, true, -120)),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 3, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: ShaderMask(
                  shaderCallback: (r) => AppGradients.brandText.createShader(r),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
              Expanded(child: side(rival, false, 120)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${match.totalLots} mystery Pokémon · ${match.startingCoins} PokéCoins each',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'The auction is about to begin…',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Shown if the match ends early (e.g. the rival disconnected).
class AuctionAbortedView extends StatelessWidget {
  final String message;
  final VoidCallback onPlayAgain;
  final VoidCallback onExit;
  const AuctionAbortedView({
    super.key,
    required this.message,
    required this.onPlayAgain,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: AppColors.pokeRed,
            size: 48,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Match ended', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onExit,
                  child: const Text('Home'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GradientButton(
                  label: 'Find another',
                  gradient: AppGradients.electric,
                  foregroundColor: AppColors.textOnAccent,
                  onPressed: onPlayAgain,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

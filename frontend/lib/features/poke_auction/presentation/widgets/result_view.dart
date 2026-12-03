import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// Final verdict: victory / defeat banner, the margin (Pokémon left
/// standing), points earned, and both teams with knocked-out members
/// greyed out.
class ResultView extends StatelessWidget {
  final AuctionMatchState match;
  final String myUserId;
  final VoidCallback onPlayAgain;
  final VoidCallback onExit;

  const ResultView({
    super.key,
    required this.match,
    required this.myUserId,
    required this.onPlayAgain,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final battle = match.battle!;
    final me = math.max(0, match.indexOf(myUserId));
    final rival = 1 - me;
    final iWon = battle.winnerUserId == myUserId;
    final winnerIdx = match.indexOf(battle.winnerUserId);
    final margin = battle.survivors[winnerIdx];
    final finalHp = battle.log.last.hp;
    final winnerName = match.players[winnerIdx].username;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        EntranceAnimation(
          child: _Banner(
            iWon: iWon,
            winnerName: winnerName,
            margin: margin,
            points: battle.pointsAwarded,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        EntranceAnimation(
          delay: const Duration(milliseconds: 200),
          child: _TeamSummary(
            player: match.players[me],
            isMe: true,
            hp: finalHp[me],
            won: iWon,
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        EntranceAnimation(
          delay: const Duration(milliseconds: 320),
          child: _TeamSummary(
            player: match.players[rival],
            isMe: false,
            hp: finalHp[rival],
            won: !iWon,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        EntranceAnimation(
          delay: const Duration(milliseconds: 450),
          child: Row(
            children: [
              Expanded(
                child: GradientButton(
                  label: 'Home',
                  icon: Icons.home_rounded,
                  gradient: AppGradients.mystic,
                  onPressed: onExit,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GradientButton(
                  label: 'Play again',
                  icon: Icons.replay_rounded,
                  gradient: AppGradients.electric,
                  foregroundColor: AppColors.textOnAccent,
                  onPressed: onPlayAgain,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  final bool iWon;
  final String winnerName;
  final int margin;
  final int points;

  const _Banner({
    required this.iWon,
    required this.winnerName,
    required this.margin,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    final color = iWon ? AppColors.gold : AuctionStyle.rival;
    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      borderColor: color.withValues(alpha: 0.8),
      borderWidth: 2,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.3),
          Colors.white.withValues(alpha: 0.04),
        ],
      ),
      child: Column(
        children: [
          FloatingAnimation(
            amplitude: 6,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: iWon
                    ? const LinearGradient(
                        colors: [AppColors.gold, AppColors.sunsetOrange],
                      )
                    : AuctionStyle.playerGradient(false),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: Icon(
                iWon ? Icons.emoji_events_rounded : Icons.shield_moon_rounded,
                color: Colors.white,
                size: 46,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ShaderMask(
            shaderCallback: (rect) =>
                (iWon ? AppGradients.brandText : AppGradients.danger)
                    .createShader(rect),
            child: Text(
              iWon ? 'VICTORY!' : 'DEFEAT',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            iWon
                ? 'Your team won with $margin Pokémon still standing!'
                : '$winnerName won with $margin Pokémon still standing.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Stat(label: 'MARGIN', value: '$margin', color: color),
              const SizedBox(width: AppSpacing.md),
              _Stat(
                label: iWon ? 'POINTS EARNED' : 'WINNER EARNED',
                value: '+$points',
                color: iWon ? AppColors.leafGreen : Colors.white70,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, s, child) =>
                Transform.scale(scale: s, child: child),
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamSummary extends StatelessWidget {
  final AuctionPlayer player;
  final bool isMe;
  final List<int> hp;
  final bool won;

  const _TeamSummary({
    required this.player,
    required this.isMe,
    required this.hp,
    required this.won,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AuctionStyle.player(isMe);
    final standing = hp.where((h) => h > 0).length;
    return GlassContainer(
      blur: 8,
      padding: const EdgeInsets.all(12),
      borderColor: accent.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlayerAvatar(name: player.username, isMe: isMe, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMe ? 'Your team' : "${player.username}'s team",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (won)
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.gold,
                  size: 18,
                ),
              const SizedBox(width: 4),
              Text(
                '$standing standing',
                style: TextStyle(
                  color: standing > 0 ? AppColors.leafGreen : Colors.white54,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < player.team.length; i++)
                _MonTile(mon: player.team[i], hp: i < hp.length ? hp[i] : 0),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonTile extends StatelessWidget {
  final RevealedPokemon mon;
  final int hp;
  const _MonTile({required this.mon, required this.hp});

  @override
  Widget build(BuildContext context) {
    final fainted = hp <= 0;
    return Tooltip(
      message: '${mon.name}\n${mon.moves.join(' · ')}',
      child: Container(
        width: 86,
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: AppRadii.mdAll,
          border: Border.all(
            color: fainted
                ? Colors.white12
                : mon.tier.color.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          children: [
            Greyscale(
              enabled: fainted,
              child: Opacity(
                opacity: fainted ? 0.5 : 1,
                child: PokemonArtworkImage(
                  url: mon.spriteUrl,
                  size: 54,
                  shadow: false,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              mon.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fainted ? Colors.white54 : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              fainted ? 'Fainted' : '$hp% HP',
              style: TextStyle(
                color: fainted ? AppColors.pokeRed : AppColors.leafGreen,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

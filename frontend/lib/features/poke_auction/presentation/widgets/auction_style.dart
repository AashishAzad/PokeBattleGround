import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../type_clash/presentation/widgets/type_colors.dart';
import '../../data/models/auction_models.dart';

/// Visual language shared by every Poké Auction widget.
abstract final class AuctionStyle {
  /// "You" is always cool blue, the opponent always Poké Ball red, so
  /// ownership reads at a glance everywhere (panels, bids, battle).
  static const Color me = AppColors.skyCyan;
  static const Color meDeep = AppColors.aquaBlue;
  static const Color rival = AppColors.pokeRed;
  static const Color rivalDeep = AppColors.pokeRedDeep;

  static const Color coin = Color(0xFFFFC93C);
  static const Color coinDeep = Color(0xFFE08E0B);

  static Color player(bool isMe) => isMe ? me : rival;

  static LinearGradient playerGradient(bool isMe) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: isMe ? const [me, meDeep] : const [rival, rivalDeep],
  );

  static const LinearGradient coinGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE07A), coin, coinDeep],
  );
}

extension AuctionTierStyle on AuctionTier {
  String get label => switch (this) {
    AuctionTier.legendary => 'Legendary',
    AuctionTier.mythical => 'Mythical',
    AuctionTier.pseudo => 'Pseudo-Legendary',
    AuctionTier.starter => 'Starter',
    AuctionTier.evolved => 'Fully Evolved',
    AuctionTier.wildcard => 'Wildcard',
  };

  Color get color => switch (this) {
    AuctionTier.legendary => const Color(0xFFFFC93C),
    AuctionTier.mythical => const Color(0xFFFF7AD9),
    AuctionTier.pseudo => const Color(0xFF9D7BFF),
    AuctionTier.starter => AppColors.leafGreen,
    AuctionTier.evolved => AppColors.skyCyan,
    AuctionTier.wildcard => const Color(0xFFB0BEC5),
  };

  IconData get icon => switch (this) {
    AuctionTier.legendary => Icons.auto_awesome_rounded,
    AuctionTier.mythical => Icons.blur_on_rounded,
    AuctionTier.pseudo => Icons.local_fire_department_rounded,
    AuctionTier.starter => Icons.eco_rounded,
    AuctionTier.evolved => Icons.trending_up_rounded,
    AuctionTier.wildcard => Icons.style_rounded,
  };
}

/// A shiny golden PokéCoin with an embossed "P".
class PokeCoin extends StatelessWidget {
  final double size;
  const PokeCoin({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AuctionStyle.coinGradient,
        border: Border.all(
          color: const Color(0xFFFFF1B8),
          width: math.max(1, size * 0.07),
        ),
        boxShadow: [
          BoxShadow(
            color: AuctionStyle.coin.withValues(alpha: 0.5),
            blurRadius: size * 0.45,
            spreadRadius: -size * 0.1,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'P',
        style: TextStyle(
          color: const Color(0xFF8A5300),
          fontSize: size * 0.56,
          fontWeight: FontWeight.w900,
          height: 1,
          shadows: const [
            Shadow(color: Color(0x88FFFFFF), offset: Offset(0, 1)),
          ],
        ),
      ),
    );
  }
}

/// Coin icon + amount that pops whenever the amount changes.
class CoinAmount extends StatelessWidget {
  final int amount;
  final double size;
  final Color color;
  const CoinAmount({
    super.key,
    required this.amount,
    this.size = 20,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PokeCoin(size: size),
        SizedBox(width: size * 0.3),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Text(
            '$amount',
            key: ValueKey(amount),
            style: TextStyle(
              color: color,
              fontSize: size * 0.9,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class TierChip extends StatelessWidget {
  final AuctionTier tier;
  final bool compact;
  const TierChip({super.key, required this.tier, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = tier.color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tier.icon, size: compact ? 12 : 15, color: color),
          const SizedBox(width: 4),
          Text(
            tier.label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: compact ? 9.5 : 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class TypePill extends StatelessWidget {
  final String type;
  final bool compact;
  const TypePill({super.key, required this.type, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = colorForType(type);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color.lerp(color, Colors.white, 0.15)!, color],
        ),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 8),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconForType(type), size: compact ? 11 : 14, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            type.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 9 : 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
              shadows: const [Shadow(color: Colors.black38, blurRadius: 3)],
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the six team slots: an empty Poké Ball socket until a Pokémon
/// arrives, which then pops in with a bounce inside a tier-coloured ring.
class TeamSlot extends StatelessWidget {
  final RevealedPokemon? pokemon;
  final double size;
  final bool fainted;
  const TeamSlot({
    super.key,
    this.pokemon,
    this.size = 44,
    this.fainted = false,
  });

  @override
  Widget build(BuildContext context) {
    final mon = pokemon;
    if (mon == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        alignment: Alignment.center,
        child: PokeBall(
          size: size * 0.55,
          style: PokeBallStyle.outline,
          outlineColor: Colors.white.withValues(alpha: 0.16),
        ),
      );
    }
    final ring = mon.tier.color;
    Widget art = PokemonArtworkImage(
      url: mon.spriteUrl,
      size: size * 0.9,
      shadow: false,
      semanticLabel: mon.name,
    );
    if (fainted) {
      art = Opacity(
        opacity: 0.45,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(_greyscale),
          child: art,
        ),
      );
    }
    return Tooltip(
      message: '${mon.name} · ${mon.tier.label}',
      child: TweenAnimationBuilder<double>(
        key: ValueKey('slot-${mon.id}'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (context, t, child) =>
            Transform.scale(scale: t.clamp(0, 1.3), child: child),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                ring.withValues(alpha: fainted ? 0.08 : 0.32),
                Colors.black.withValues(alpha: 0.25),
              ],
            ),
            border: Border.all(
              color: fainted ? Colors.white24 : ring.withValues(alpha: 0.9),
              width: 2,
            ),
            boxShadow: fainted
                ? null
                : [
                    BoxShadow(
                      color: ring.withValues(alpha: 0.45),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: art,
        ),
      ),
    );
  }
}

const List<double> _greyscale = [
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
];

/// Applies the greyscale matrix to any child (fainted Pokémon).
class Greyscale extends StatelessWidget {
  final Widget child;
  final bool enabled;
  const Greyscale({super.key, required this.child, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(_greyscale),
      child: child,
    );
  }
}

/// A small circular avatar with the player's initial.
class PlayerAvatar extends StatelessWidget {
  final String name;
  final bool isMe;
  final double size;
  const PlayerAvatar({
    super.key,
    required this.name,
    required this.isMe,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AuctionStyle.playerGradient(isMe),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AuctionStyle.player(isMe).withValues(alpha: 0.55),
            blurRadius: 14,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.45,
        ),
      ),
    );
  }
}

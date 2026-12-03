import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// The action bar under the lot: +1…+5 coin buttons while bidding, Keep /
/// Throw when this player is the only one with coins, or a status line
/// when there's nothing for this player to do.
class AuctionControls extends StatelessWidget {
  final AuctionLot? lot;
  final AuctionPlayer me;
  final String opponentName;
  final ValueChanged<int> onBid;
  final VoidCallback onKeep;
  final VoidCallback onThrow;

  const AuctionControls({
    super.key,
    required this.lot,
    required this.me,
    required this.opponentName,
    required this.onBid,
    required this.onKeep,
    required this.onThrow,
  });

  @override
  Widget build(BuildContext context) {
    final lot = this.lot;
    final Widget child;
    if (lot == null) {
      child = const _StatusLine(
        key: ValueKey('wait'),
        icon: Icons.hourglass_top_rounded,
        text: 'Next mystery Pokémon incoming…',
      );
    } else if (lot.mode == LotMode.decide) {
      child = lot.deciderUserId == me.userId
          ? _KeepThrow(
              key: const ValueKey('decide'),
              onKeep: onKeep,
              onThrow: onThrow,
            )
          : _StatusLine(
              key: const ValueKey('decide-wait'),
              icon: Icons.gavel_rounded,
              text: '$opponentName is deciding: keep it or throw it to you…',
            );
    } else if (lot.mode == LotMode.bid) {
      child = _BidButtons(
        key: const ValueKey('bid'),
        lot: lot,
        me: me,
        opponentName: opponentName,
        onBid: onBid,
      );
    } else {
      child = const _StatusLine(
        key: ValueKey('auto'),
        icon: Icons.auto_mode_rounded,
        text: 'A team is full — the rest are handed out automatically.',
      );
    }
    return AnimatedSwitcher(
      duration: AppDurations.medium,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SizeTransition(sizeFactor: a, child: c),
      ),
      child: child,
    );
  }
}

class _BidButtons extends StatelessWidget {
  final AuctionLot lot;
  final AuctionPlayer me;
  final String opponentName;
  final ValueChanged<int> onBid;

  const _BidButtons({
    super.key,
    required this.lot,
    required this.me,
    required this.opponentName,
    required this.onBid,
  });

  @override
  Widget build(BuildContext context) {
    final iLead = lot.leaderUserId == me.userId;
    final maxRaise = me.coins - lot.highestBid;
    final String hint;
    final Color hintColor;
    if (iLead) {
      hint = lot.turnUserId == me.userId && lot.highestBid == 1
          ? "It's your turn — this one is yours for 1 coin unless $opponentName outbids you!"
          : "You hold the bid! Hang on until the clock runs out…";
      hintColor = AuctionStyle.me;
    } else if (maxRaise <= 0) {
      hint = "You can't afford to outbid — it's going to $opponentName.";
      hintColor = Colors.white60;
    } else {
      hint =
          'Outbid $opponentName! You can raise up to +${maxRaise.clamp(0, 99)}.';
      hintColor = AppColors.electricYellow;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hint,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: hintColor,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // Five coins plus gaps must fit narrow side panels too.
            final size = ((constraints.maxWidth - 4 * 8) / 5).clamp(40.0, 58.0);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final raise in const [1, 2, 3, 4, 5])
                  _CoinButton(
                    raise: raise,
                    size: size,
                    enabled: !iLead && raise <= maxRaise,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onBid(raise);
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CoinButton extends StatelessWidget {
  final int raise;
  final bool enabled;
  final VoidCallback onTap;
  final double size;
  const _CoinButton({
    required this.raise,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: AppDurations.fast,
      opacity: enabled ? 1 : 0.35,
      child: PressableScale(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(size),
        pressedScale: 0.86,
        hoverScale: 1.08,
        semanticLabel: 'Raise by $raise',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: enabled
                ? AuctionStyle.coinGradient
                : const LinearGradient(
                    colors: [Color(0xFF6B6F80), Color(0xFF3F4252)],
                  ),
            border: Border.all(color: const Color(0xFFFFF1B8), width: 2.5),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AuctionStyle.coin.withValues(alpha: 0.55),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '+$raise',
            style: TextStyle(
              color: const Color(0xFF6B3E00),
              fontWeight: FontWeight.w900,
              fontSize: size * 0.34,
              shadows: const [
                Shadow(color: Color(0x99FFFFFF), offset: Offset(0, 1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeepThrow extends StatelessWidget {
  final VoidCallback onKeep;
  final VoidCallback onThrow;
  const _KeepThrow({super.key, required this.onKeep, required this.onThrow});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GradientButton(
            label: 'KEEP',
            icon: Icons.catching_pokemon_rounded,
            gradient: AppGradients.success,
            foregroundColor: AppColors.textOnAccent,
            onPressed: () {
              HapticFeedback.mediumImpact();
              onKeep();
            },
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: GradientButton(
            label: 'THROW',
            icon: Icons.sports_handball_rounded,
            gradient: AppGradients.danger,
            onPressed: () {
              HapticFeedback.mediumImpact();
              onThrow();
            },
          ),
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StatusLine({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

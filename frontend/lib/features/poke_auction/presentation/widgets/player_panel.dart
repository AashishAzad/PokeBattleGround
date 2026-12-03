import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/auction_models.dart';
import 'auction_style.dart';

/// A trainer's bench: avatar, name, purse and the six team slots. The
/// border glows while this player holds the current bid or has the call.
class PlayerPanel extends StatelessWidget {
  final AuctionPlayer player;
  final bool isMe;
  final int teamSize;
  final bool highlighted;
  final String? statusLabel;

  const PlayerPanel({
    super.key,
    required this.player,
    required this.isMe,
    required this.teamSize,
    this.highlighted = false,
    this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AuctionStyle.player(isMe);
    return AnimatedContainer(
      duration: AppDurations.medium,
      decoration: BoxDecoration(
        borderRadius: AppRadii.lgAll,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: highlighted ? 0.45 : 0.0),
            blurRadius: 24,
            spreadRadius: -4,
          ),
        ],
      ),
      child: GlassContainer(
        blur: 10,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        borderColor: accent.withValues(alpha: highlighted ? 0.95 : 0.35),
        borderWidth: highlighted ? 2 : 1.2,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.04),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                PlayerAvatar(name: player.username, isMe: isMe, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${player.username} (You)' : player.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: AppDurations.medium,
                        child: Text(
                          statusLabel ??
                              '${player.team.length}/$teamSize Pokémon',
                          key: ValueKey(statusLabel),
                          style: TextStyle(
                            color: statusLabel != null
                                ? accent
                                : Colors.white.withValues(alpha: 0.6),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: AppRadii.pillAll,
                    border: Border.all(
                      color: AuctionStyle.coin.withValues(alpha: 0.5),
                    ),
                  ),
                  child: CoinAmount(amount: player.coins, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final slot = ((constraints.maxWidth - 5 * 8) / teamSize).clamp(
                  32.0,
                  56.0,
                );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < teamSize; i++)
                      TeamSlot(
                        pokemon: i < player.team.length ? player.team[i] : null,
                        size: slot,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

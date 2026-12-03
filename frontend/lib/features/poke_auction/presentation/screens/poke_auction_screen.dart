import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../user/data/models/app_user.dart';
import '../../../user/presentation/providers/current_user_provider.dart';
import '../../data/models/auction_models.dart';
import '../providers/poke_auction_notifier.dart';
import '../widgets/auction_controls.dart';
import '../widgets/auction_lobby_views.dart';
import '../widgets/battle_view.dart';
import '../widgets/mystery_lot_card.dart';
import '../widgets/player_panel.dart';
import '../widgets/result_view.dart';
import '../widgets/reveal_card.dart';

class PokeAuctionScreen extends ConsumerWidget {
  const PokeAuctionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    return userAsync.when(
      loading: () =>
          const GlassScaffold(title: 'Poké Auction', body: LoadingView()),
      error: (err, _) => GlassScaffold(
        title: 'Poké Auction',
        body: ErrorView(message: 'Failed to load profile: $err'),
      ),
      data: (user) => _AuctionBody(user: user),
    );
  }
}

class _AuctionBody extends ConsumerStatefulWidget {
  final AppUser user;
  const _AuctionBody({required this.user});

  @override
  ConsumerState<_AuctionBody> createState() => _AuctionBodyState();
}

class _AuctionBodyState extends ConsumerState<_AuctionBody> {
  // The match id whose battle playback has finished, so the result screen
  // stays up (and a new match starts with a fresh playback).
  String? _battleWatchedFor;

  PokeAuctionNotifier get _notifier =>
      ref.read(pokeAuctionProvider(widget.user).notifier);

  bool _inLiveMatch(PokeAuctionState s) {
    final phase = s.match?.phase;
    return s.phase == AuctionScreenPhase.inMatch &&
        (phase == MatchPhase.intro ||
            phase == MatchPhase.bidding ||
            phase == MatchPhase.reveal);
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundHigh,
        title: const Text('Leave the auction?'),
        content: const Text(
          'Leaving now ends the match for both trainers and nobody scores.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: AppColors.pokeRed),
            ),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = pokeAuctionProvider(widget.user);
    final state = ref.watch(provider);

    ref.listen(provider.select((s) => s.errorTick), (prev, next) {
      final message = ref.read(provider).errorMessage;
      if (message == null || prev == next) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.pokeRed,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    });

    final live = _inLiveMatch(state);
    return PopScope(
      canPop: !live,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: GlassScaffold(
        title: 'Poké Auction',
        body: AnimatedSwitcher(
          duration: AppDurations.slow,
          switchInCurve: Curves.easeOutCubic,
          child: KeyedSubtree(
            key: ValueKey(_contentKey(state)),
            child: _content(state),
          ),
        ),
      ),
    );
  }

  String _contentKey(PokeAuctionState s) {
    final m = s.match;
    if (s.phase != AuctionScreenPhase.inMatch || m == null) {
      return s.phase.name;
    }
    final board = m.phase == MatchPhase.bidding || m.phase == MatchPhase.reveal;
    final watched = _battleWatchedFor == m.matchId;
    return '${m.matchId}-${board ? 'board' : m.phase.name}-$watched';
  }

  // [top] pins content to the top instead of centring it vertically, for
  // views whose height changes while you interact (the battle playback).
  Widget _scrollCentered(
    Widget child, {
    double maxWidth = 560,
    bool top = false,
  }) {
    return Align(
      alignment: top ? Alignment.topCenter : Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md + 4),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }

  Widget _content(PokeAuctionState state) {
    final myId = widget.user.id;
    switch (state.phase) {
      case AuctionScreenPhase.idle:
        return _scrollCentered(
          AuctionIntroView(onFindMatch: _notifier.findMatch),
        );
      case AuctionScreenPhase.queued:
        return _scrollCentered(
          AuctionSearchingView(onCancel: _notifier.cancelSearch),
        );
      case AuctionScreenPhase.preparing:
        return _scrollCentered(
          AuctionSearchingView(
            onCancel: _notifier.cancelSearch,
            preparingAgainst: state.opponentName ?? 'a rival',
          ),
        );
      case AuctionScreenPhase.inMatch:
        break;
    }

    final match = state.match!;
    switch (match.phase) {
      case MatchPhase.intro:
        return _scrollCentered(AuctionVersusView(match: match, myUserId: myId));
      case MatchPhase.aborted:
        return _scrollCentered(
          AuctionAbortedView(
            message: match.message ?? 'The match ended early.',
            onPlayAgain: _notifier.findMatch,
            onExit: () => Navigator.of(context).pop(),
          ),
        );
      case MatchPhase.battle:
      case MatchPhase.finished:
        if (match.battle == null) {
          return const LoadingView(message: 'Analysing the battle…');
        }
        if (_battleWatchedFor != match.matchId) {
          return _scrollCentered(
            BattleView(
              match: match,
              myUserId: myId,
              onFinished: () =>
                  setState(() => _battleWatchedFor = match.matchId),
            ),
            maxWidth: 640,
            top: true,
          );
        }
        return _scrollCentered(
          ResultView(
            match: match,
            myUserId: myId,
            onPlayAgain: _notifier.findMatch,
            onExit: () => Navigator.of(context).pop(),
          ),
          maxWidth: 640,
        );
      case MatchPhase.bidding:
      case MatchPhase.reveal:
        return _AuctionBoard(
          match: match,
          myUserId: myId,
          deadline: state.lotDeadline,
          notifier: _notifier,
        );
    }
  }
}

/// The live auction table: rival's bench on top, the lot (or reveal) in
/// the middle, the action bar and your own bench at the bottom.
class _AuctionBoard extends StatelessWidget {
  final AuctionMatchState match;
  final String myUserId;
  final DateTime? deadline;
  final PokeAuctionNotifier notifier;

  const _AuctionBoard({
    required this.match,
    required this.myUserId,
    required this.deadline,
    required this.notifier,
  });

  String? _statusFor(AuctionPlayer p) {
    final lot = match.lot;
    if (lot == null) return null;
    if (lot.mode == LotMode.decide && lot.deciderUserId == p.userId) {
      return 'Making the call…';
    }
    if (lot.mode == LotMode.bid && lot.leaderUserId == p.userId) {
      return 'Holding the bid · ${lot.highestBid}';
    }
    if (lot.mode == LotMode.bid && lot.turnUserId == p.userId) {
      return 'Outbid!';
    }
    return null;
  }

  bool _highlighted(AuctionPlayer p) {
    final lot = match.lot;
    if (lot != null) {
      return lot.leaderUserId == p.userId || lot.deciderUserId == p.userId;
    }
    return match.reveal?.winnerUserId == p.userId;
  }

  @override
  Widget build(BuildContext context) {
    final meIdx = match.indexOf(myUserId).clamp(0, 1);
    final me = match.players[meIdx];
    final rival = match.players[1 - meIdx];
    final lot = match.lot;
    final reveal = match.reveal;

    final Widget centre;
    if (lot != null) {
      centre = MysteryLotCard(
        key: ValueKey('lot-${lot.number}'),
        match: match,
        lot: lot,
        deadline: deadline,
        myUserId: myUserId,
      );
    } else if (reveal != null) {
      final winner = match.players.firstWhere(
        (p) => p.userId == reveal.winnerUserId,
      );
      centre = RevealCard(
        key: ValueKey('reveal-${reveal.lotNumber}'),
        reveal: reveal,
        winnerName: winner.username,
        winnerIsMe: winner.userId == myUserId,
      );
    } else {
      centre = const SizedBox(
        key: ValueKey('empty'),
        height: 200,
        child: LoadingView(),
      );
    }

    final rivalPanel = PlayerPanel(
      player: rival,
      isMe: false,
      teamSize: match.teamSize,
      highlighted: _highlighted(rival),
      statusLabel: _statusFor(rival),
    );
    final myPanel = PlayerPanel(
      player: me,
      isMe: true,
      teamSize: match.teamSize,
      highlighted: _highlighted(me),
      statusLabel: _statusFor(me),
    );
    final controls = GlassContainer(
      blur: 8,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: AuctionControls(
        lot: lot,
        me: me,
        opponentName: rival.username,
        onBid: notifier.bid,
        onKeep: notifier.keep,
        onThrow: notifier.throwToOpponent,
      ),
    );
    final stage = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.92, end: 1.0).animate(anim),
            child: child,
          ),
        ),
        child: centre,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Wide screens (tablet landscape, desktop, web): lot on the left,
        // both benches and the bid bar on the right, so nothing has to
        // share a short window's height.
        final wide =
            constraints.maxWidth >= 760 ||
            (constraints.maxWidth >= 600 && constraints.maxHeight < 760);
        if (wide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 11, child: stage),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      flex: 9,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            rivalPanel,
                            const SizedBox(height: 12),
                            _ProgressStrip(match: match),
                            const SizedBox(height: 12),
                            controls,
                            const SizedBox(height: 12),
                            myPanel,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                children: [
                  rivalPanel,
                  const SizedBox(height: 10),
                  _ProgressStrip(match: match),
                  Expanded(child: stage),
                  controls,
                  const SizedBox(height: 10),
                  myPanel,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Twelve pips showing how far through the auction we are.
class _ProgressStrip extends StatelessWidget {
  final AuctionMatchState match;
  const _ProgressStrip({required this.match});

  @override
  Widget build(BuildContext context) {
    final done = match.lotsResolved;
    final current = match.lot?.number;
    return Row(
      children: [
        for (var i = 0; i < match.totalLots; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: AnimatedContainer(
              duration: AppDurations.medium,
              height: 5,
              decoration: BoxDecoration(
                borderRadius: AppRadii.pillAll,
                color: i < done
                    ? AppColors.electricYellow
                    : (current != null && i == current - 1)
                    ? AppColors.mysticPurple
                    : Colors.white.withValues(alpha: 0.12),
                boxShadow: (current != null && i == current - 1)
                    ? [
                        BoxShadow(
                          color: AppColors.mysticPurple.withValues(alpha: 0.8),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

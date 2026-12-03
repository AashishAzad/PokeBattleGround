import 'dart:async';

import 'package:flutter_riverpod/legacy.dart';

import '../../../user/data/models/app_user.dart';
import '../../data/models/auction_models.dart';
import '../../data/poke_auction_socket_provider.dart';
import '../../data/poke_auction_socket_service.dart';

enum AuctionScreenPhase { idle, queued, preparing, inMatch }

class PokeAuctionState {
  final AuctionScreenPhase phase;
  final String? opponentName;
  final AuctionMatchState? match;

  /// Local wall-clock deadline of the current lot's timer. Derived from the
  /// server's "ms remaining" at the moment each snapshot arrives, so client
  /// and server clocks never need to agree.
  final DateTime? lotDeadline;

  final String? errorMessage;

  /// Bumped on every error so the UI can show the same message twice.
  final int errorTick;

  const PokeAuctionState({
    this.phase = AuctionScreenPhase.idle,
    this.opponentName,
    this.match,
    this.lotDeadline,
    this.errorMessage,
    this.errorTick = 0,
  });

  PokeAuctionState copyWith({
    AuctionScreenPhase? phase,
    String? opponentName,
    AuctionMatchState? match,
    DateTime? lotDeadline,
    bool clearDeadline = false,
    bool clearMatch = false,
    String? errorMessage,
    int? errorTick,
  }) {
    return PokeAuctionState(
      phase: phase ?? this.phase,
      opponentName: opponentName ?? this.opponentName,
      match: clearMatch ? null : (match ?? this.match),
      lotDeadline: clearDeadline ? null : (lotDeadline ?? this.lotDeadline),
      errorMessage: errorMessage ?? this.errorMessage,
      errorTick: errorTick ?? this.errorTick,
    );
  }
}

class PokeAuctionNotifier extends StateNotifier<PokeAuctionState> {
  final PokeAuctionSocketService _socket;
  final List<StreamSubscription> _subs = [];

  PokeAuctionNotifier(this._socket) : super(const PokeAuctionState()) {
    _subs.add(
      _socket.queueUpdates.listen((waiting) {
        // A queue update never interrupts a match that's already running.
        if (state.phase == AuctionScreenPhase.inMatch) return;
        state = state.copyWith(
          phase: waiting ? AuctionScreenPhase.queued : AuctionScreenPhase.idle,
        );
      }),
    );
    _subs.add(
      _socket.preparing.listen((opponent) {
        state = state.copyWith(
          phase: AuctionScreenPhase.preparing,
          opponentName: opponent,
          clearMatch: true,
        );
      }),
    );
    _subs.add(_socket.matchStates.listen(_onMatchState));
    _subs.add(
      _socket.errors.listen((message) {
        state = state.copyWith(
          errorMessage: message,
          errorTick: state.errorTick + 1,
        );
      }),
    );
  }

  void _onMatchState(AuctionMatchState match) {
    final lot = match.lot;
    state = state.copyWith(
      phase: AuctionScreenPhase.inMatch,
      match: match,
      lotDeadline: lot == null
          ? null
          : DateTime.now().add(Duration(milliseconds: lot.timerMs)),
      clearDeadline: lot == null,
    );
  }

  void findMatch() {
    state = state.copyWith(phase: AuctionScreenPhase.queued, clearMatch: true);
    _socket.joinQueue();
  }

  void cancelSearch() {
    _socket.leaveQueue();
    state = state.copyWith(phase: AuctionScreenPhase.idle);
  }

  void bid(int amount) => _socket.bid(amount);

  void keep() => _socket.decide(keep: true);

  void throwToOpponent() => _socket.decide(keep: false);

  /// Back to the lobby screen after a finished or aborted match.
  void leaveMatch() {
    state = PokeAuctionState(errorTick: state.errorTick);
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }
}

final pokeAuctionProvider = StateNotifierProvider.autoDispose
    .family<PokeAuctionNotifier, PokeAuctionState, AppUser>((ref, user) {
      // `user` only scopes the state per signed-in user; the server
      // identifies the player from the socket's token.
      return PokeAuctionNotifier(ref.watch(pokeAuctionSocketServiceProvider));
    });

/// Client-side mirrors of the Poké Auction server snapshot
/// (`auction:state`). The server is authoritative: the client never
/// computes coins, teams or winners itself, it only renders these.
library;

enum AuctionTier { legendary, mythical, pseudo, starter, evolved, wildcard }

AuctionTier _tierFrom(String? raw) => AuctionTier.values.firstWhere(
  (t) => t.name == raw,
  orElse: () => AuctionTier.wildcard,
);

class RevealedPokemon {
  final int id;
  final String name;
  final String spriteUrl;
  final List<String> types;
  final AuctionTier tier;
  final int baseStatTotal;
  final List<String> moves;

  const RevealedPokemon({
    required this.id,
    required this.name,
    required this.spriteUrl,
    required this.types,
    required this.tier,
    required this.baseStatTotal,
    required this.moves,
  });

  factory RevealedPokemon.fromJson(Map<String, dynamic> json) {
    return RevealedPokemon(
      id: json['id'] as int,
      name: json['name'] as String,
      spriteUrl: json['spriteUrl'] as String,
      types: (json['types'] as List).cast<String>(),
      tier: _tierFrom(json['tier'] as String?),
      baseStatTotal: json['baseStatTotal'] as int? ?? 0,
      moves: (json['moves'] as List? ?? const []).cast<String>(),
    );
  }
}

class AuctionPlayer {
  final String userId;
  final String username;
  final int coins;
  final List<RevealedPokemon> team;

  const AuctionPlayer({
    required this.userId,
    required this.username,
    required this.coins,
    required this.team,
  });

  factory AuctionPlayer.fromJson(Map<String, dynamic> json) {
    return AuctionPlayer(
      userId: json['userId'] as String,
      username: json['username'] as String,
      coins: json['coins'] as int,
      team: (json['team'] as List)
          .map((e) => RevealedPokemon.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

enum LotMode { bid, decide, auto }

class AuctionLot {
  final int number;
  final List<String> clues;
  final LotMode mode;
  final String turnUserId;
  final int highestBid;
  final String? leaderUserId;
  final String? deciderUserId;
  final int timerMs;
  final int timerTotalMs;

  const AuctionLot({
    required this.number,
    required this.clues,
    required this.mode,
    required this.turnUserId,
    required this.highestBid,
    required this.leaderUserId,
    required this.deciderUserId,
    required this.timerMs,
    required this.timerTotalMs,
  });

  factory AuctionLot.fromJson(Map<String, dynamic> json) {
    return AuctionLot(
      number: json['number'] as int,
      clues: (json['clues'] as List).cast<String>(),
      mode: LotMode.values.firstWhere(
        (m) => m.name == json['mode'],
        orElse: () => LotMode.bid,
      ),
      turnUserId: json['turnUserId'] as String,
      highestBid: json['highestBid'] as int,
      leaderUserId: json['leaderUserId'] as String?,
      deciderUserId: json['deciderUserId'] as String?,
      timerMs: json['timerMs'] as int,
      timerTotalMs: json['timerTotalMs'] as int,
    );
  }
}

enum AcquiredHow { bid, kept, thrown, auto }

class AuctionReveal {
  final int lotNumber;
  final RevealedPokemon pokemon;
  final String winnerUserId;
  final int price;
  final AcquiredHow how;

  const AuctionReveal({
    required this.lotNumber,
    required this.pokemon,
    required this.winnerUserId,
    required this.price,
    required this.how,
  });

  factory AuctionReveal.fromJson(Map<String, dynamic> json) {
    return AuctionReveal(
      lotNumber: json['lotNumber'] as int,
      pokemon: RevealedPokemon.fromJson(
        json['pokemon'] as Map<String, dynamic>,
      ),
      winnerUserId: json['winnerUserId'] as String,
      price: json['price'] as int,
      how: AcquiredHow.values.firstWhere(
        (h) => h.name == json['how'],
        orElse: () => AcquiredHow.bid,
      ),
    );
  }
}

class BidLogEntry {
  final String userId;
  final String username;
  final int raise;
  final int total;

  const BidLogEntry({
    required this.userId,
    required this.username,
    required this.raise,
    required this.total,
  });

  factory BidLogEntry.fromJson(Map<String, dynamic> json) {
    return BidLogEntry(
      userId: json['userId'] as String,
      username: json['username'] as String,
      raise: json['raise'] as int,
      total: json['total'] as int,
    );
  }
}

enum BattleEventKind { sendOut, attack, miss, immune, faint, info }

class BattleEvent {
  final BattleEventKind kind;
  final String text;

  /// 0 or 1 — index into the match's `players`; null for neutral lines.
  final int? side;
  final List<int> active;
  final List<List<int>> hp;
  final int? damage;
  final double? effectiveness;
  final bool critical;

  const BattleEvent({
    required this.kind,
    required this.text,
    required this.side,
    required this.active,
    required this.hp,
    this.damage,
    this.effectiveness,
    this.critical = false,
  });

  static const _kinds = {
    'send_out': BattleEventKind.sendOut,
    'attack': BattleEventKind.attack,
    'miss': BattleEventKind.miss,
    'immune': BattleEventKind.immune,
    'faint': BattleEventKind.faint,
    'info': BattleEventKind.info,
  };

  factory BattleEvent.fromJson(Map<String, dynamic> json) {
    return BattleEvent(
      kind: _kinds[json['kind']] ?? BattleEventKind.info,
      text: json['text'] as String,
      side: json['side'] as int?,
      active: (json['active'] as List).cast<int>(),
      hp: (json['hp'] as List)
          .map((side) => (side as List).cast<int>())
          .toList(),
      damage: json['damage'] as int?,
      effectiveness: (json['effectiveness'] as num?)?.toDouble(),
      critical: json['critical'] as bool? ?? false,
    );
  }
}

class BattleOutcome {
  final List<BattleEvent> log;
  final String winnerUserId;
  final List<int> survivors;
  final int pointsAwarded;

  const BattleOutcome({
    required this.log,
    required this.winnerUserId,
    required this.survivors,
    required this.pointsAwarded,
  });

  factory BattleOutcome.fromJson(Map<String, dynamic> json) {
    return BattleOutcome(
      log: (json['log'] as List)
          .map((e) => BattleEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      winnerUserId: json['winnerUserId'] as String,
      survivors: (json['survivors'] as List).cast<int>(),
      pointsAwarded: json['pointsAwarded'] as int,
    );
  }
}

enum MatchPhase { intro, bidding, reveal, battle, finished, aborted }

class AuctionMatchState {
  final String matchId;
  final MatchPhase phase;
  final List<AuctionPlayer> players;
  final int totalLots;
  final int teamSize;
  final int startingCoins;
  final AuctionLot? lot;
  final AuctionReveal? reveal;
  final List<BidLogEntry> bidLog;
  final BattleOutcome? battle;
  final String? message;

  const AuctionMatchState({
    required this.matchId,
    required this.phase,
    required this.players,
    required this.totalLots,
    required this.teamSize,
    required this.startingCoins,
    required this.lot,
    required this.reveal,
    required this.bidLog,
    required this.battle,
    required this.message,
  });

  factory AuctionMatchState.fromJson(Map<String, dynamic> json) {
    return AuctionMatchState(
      matchId: json['matchId'] as String,
      phase: MatchPhase.values.firstWhere(
        (p) => p.name == json['phase'],
        orElse: () => MatchPhase.intro,
      ),
      players: (json['players'] as List)
          .map((e) => AuctionPlayer.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalLots: json['totalLots'] as int,
      teamSize: json['teamSize'] as int,
      startingCoins: json['startingCoins'] as int,
      lot: json['lot'] == null
          ? null
          : AuctionLot.fromJson(json['lot'] as Map<String, dynamic>),
      reveal: json['reveal'] == null
          ? null
          : AuctionReveal.fromJson(json['reveal'] as Map<String, dynamic>),
      bidLog: (json['bidLog'] as List? ?? const [])
          .map((e) => BidLogEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      battle: json['battle'] == null
          ? null
          : BattleOutcome.fromJson(json['battle'] as Map<String, dynamic>),
      message: json['message'] as String?,
    );
  }

  int indexOf(String userId) => players.indexWhere((p) => p.userId == userId);

  /// How many lots have been handed out so far.
  int get lotsResolved => players[0].team.length + players[1].team.length;
}

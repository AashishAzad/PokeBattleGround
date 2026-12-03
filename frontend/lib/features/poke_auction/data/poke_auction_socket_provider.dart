import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_token_storage_provider.dart';
import 'poke_auction_socket_service.dart';

/// One socket while the player is on the Poké Auction screen; closed as
/// soon as they leave it (which also forfeits any running match).
final pokeAuctionSocketServiceProvider =
    Provider.autoDispose<PokeAuctionSocketService>((ref) {
      final service = PokeAuctionSocketService(
        ref.watch(authTokenStorageProvider),
      );
      service.connect();
      ref.onDispose(service.dispose);
      return service;
    });

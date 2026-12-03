import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as socket_io;

import '../../../core/config/app_config.dart';
import '../../../core/storage/auth_token_storage.dart';
import 'models/auction_models.dart';

/// Socket.IO wrapper for Poké Auction, following the same pattern as the
/// other live games: the token goes in the handshake, identity is never
/// sent again, and widgets only see typed streams.
class PokeAuctionSocketService {
  final AuthTokenStorage _tokenStorage;
  socket_io.Socket? _socket;
  bool _disposed = false;
  final Completer<void> _ready = Completer<void>();

  PokeAuctionSocketService(this._tokenStorage);

  final _queueController = StreamController<bool>.broadcast();
  final _preparingController = StreamController<String>.broadcast();
  final _stateController = StreamController<AuctionMatchState>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  /// true = waiting in the queue, false = left (or was removed from) it.
  Stream<bool> get queueUpdates => _queueController.stream;

  /// Emits the opponent's name once a match is being prepared.
  Stream<String> get preparing => _preparingController.stream;
  Stream<AuctionMatchState> get matchStates => _stateController.stream;
  Stream<String> get errors => _errorController.stream;

  Future<void> connect() async {
    if (_socket != null || _disposed) return;
    final token = await _tokenStorage.read();
    if (_disposed) return;

    _socket = socket_io.io(
      AppConfig.apiBaseUrl,
      socket_io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .build(),
    );

    _socket!.on('auction:queueUpdate', (data) {
      _add(_queueController, (data as Map)['waiting'] == true);
    });
    _socket!.on('auction:preparing', (data) {
      _add(_preparingController, (data as Map)['opponent'] as String? ?? '');
    });
    _socket!.on('auction:state', (data) {
      try {
        _add(
          _stateController,
          AuctionMatchState.fromJson(Map<String, dynamic>.from(data as Map)),
        );
      } catch (e) {
        _add(_errorController, 'Could not read the match update ($e)');
      }
    });
    _socket!.on('auction:error', (data) {
      _add(
        _errorController,
        (data as Map)['message'] as String? ?? 'Unknown error',
      );
    });
    _socket!.onDisconnect((reason) {
      if (reason == 'io server disconnect') {
        _add(
          _errorController,
          'The server closed your connection. Try logging out and back in.',
        );
      }
    });

    _socket!.connect();
    _ready.complete();
  }

  void _add<T>(StreamController<T> controller, T value) {
    if (!controller.isClosed) controller.add(value);
  }

  Future<void> joinQueue() async {
    await _ready.future;
    _socket?.emit('auction:joinQueue');
  }

  void leaveQueue() => _socket?.emit('auction:leaveQueue');

  void bid(int amount) => _socket?.emit('auction:bid', {'amount': amount});

  void decide({required bool keep}) =>
      // The server still calls "Give" 'throw', so older builds keep working.
      _socket?.emit('auction:decide', {'choice': keep ? 'keep' : 'throw'});

  void dispose() {
    _disposed = true;
    _socket?.dispose();
    _socket = null;
    _queueController.close();
    _preparingController.close();
    _stateController.close();
    _errorController.close();
  }
}

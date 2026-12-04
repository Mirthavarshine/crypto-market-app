import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants/api_constants.dart';

enum SocketStatus { connecting, connected, disconnected }

/// One Binance WebSocket stream with automatic reconnection.
///
/// REST vs WebSocket:
/// - REST = we ask, the server answers once (pull).
/// - WebSocket = one connection stays open and the server PUSHES updates
///   (e.g. every second), with no repeated requests from us.
///
/// Connections can drop (network change, app in background, and Binance
/// closes every connection after 24h), so on error/close we retry with
/// exponential backoff: 1s, 2s, 4s, … up to 30s.
class BinanceSocket {
  BinanceSocket(
    this.streamName, {
    WebSocketChannel Function(Uri uri)? connector,
  }) : _connector = connector ?? WebSocketChannel.connect;

  /// e.g. "!miniTicker@arr" or "btcusdt@miniTicker"
  final String streamName;
  final WebSocketChannel Function(Uri uri) _connector;

  final _events = StreamController<dynamic>.broadcast();
  final _status = StreamController<SocketStatus>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  int _attempt = 0;
  bool _closed = false;

  /// Decoded JSON messages.
  Stream<dynamic> get events => _events.stream;
  Stream<SocketStatus> get status => _status.stream;

  Uri get _uri => Uri.parse('${ApiConstants.wsBaseUrl}/ws/$streamName');

  Future<void> connect() async {
    if (_closed) return;
    _cleanupConnection();
    _status.add(SocketStatus.connecting);
    try {
      final channel = _connector(_uri);
      _channel = channel;
      await channel.ready; // throws if the handshake fails
      if (_closed) return;
      _attempt = 0;
      _status.add(SocketStatus.connected);
      _subscription = channel.stream.listen(
        (message) {
          try {
            _events.add(jsonDecode(message as String));
          } on FormatException {
            // Ignore a malformed message; keep the stream alive.
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
    } on Object {
      _scheduleReconnect();
    }
  }

  /// Retry right now (e.g. user taps "Retry" or the app comes to foreground).
  void reconnectNow() {
    _retryTimer?.cancel();
    _attempt = 0;
    connect();
  }

  void _scheduleReconnect() {
    if (_closed) return;
    _cleanupConnection();
    _status.add(SocketStatus.disconnected);
    final seconds = math.min(30, math.pow(2, _attempt).toInt());
    _attempt++;
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: seconds), connect);
  }

  void _cleanupConnection() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  /// Must be called when the owner (a Cubit) closes, to avoid leaking an
  /// open connection, a timer and two stream controllers.
  Future<void> close() async {
    _closed = true;
    _retryTimer?.cancel();
    _cleanupConnection();
    await _events.close();
    await _status.close();
  }
}

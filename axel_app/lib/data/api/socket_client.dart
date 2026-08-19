import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../config.dart';

/// Wraps a single WebSocket connection to the axel_backend `/ws` gateway.
/// Exposes decoded JSON frames as a broadcast stream and a [send] for outgoing
/// frames. The token is passed as a query parameter (verified on upgrade).
class SocketClient {
  WebSocketChannel? _channel;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();

  /// Decoded server frames, e.g. { "type": "message", "message": {...} }.
  Stream<Map<String, dynamic>> get stream => _controller.stream;

  void connect(String token) {
    final uri = Uri.parse('${ApiConfig.wsUrl}?token=${Uri.encodeComponent(token)}');
    _channel = WebSocketChannel.connect(uri);
    _channel!.stream.listen(
      (data) {
        try {
          _controller.add(jsonDecode(data as String) as Map<String, dynamic>);
        } catch (_) {
          // ignore malformed frames
        }
      },
      onError: (Object err) => _controller.addError(err),
      onDone: () {
        if (!_controller.isClosed) _controller.close();
      },
    );
  }

  void send(Map<String, dynamic> frame) => _channel?.sink.add(jsonEncode(frame));

  void dispose() {
    _channel?.sink.close();
    if (!_controller.isClosed) _controller.close();
  }
}

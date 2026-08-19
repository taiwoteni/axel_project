import '../../models/chat_message.dart';
import '../api/api_client.dart';
import '../api/socket_client.dart';

/// Chat data access for a single conversation with [friendUid].
///
/// History comes over REST; live delivery over the WebSocket gateway. This
/// replaces the direct `FirebaseDatabase.ref("chats")` access the chat screen
/// used to do — the widget no longer touches Firebase.
class ChatRepository {
  final String friendUid;
  final SocketClient _socket = SocketClient();

  ChatRepository(this.friendUid);

  /// Full message history, oldest first (GET /api/chats/:friendUid/messages).
  Future<List<ChatMessage>> history() async {
    final data = await ApiClient.instance.getJson('/api/chats/$friendUid/messages');
    final list = (data['messages'] as List?) ?? const [];
    return list
        .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m as Map)))
        .toList();
  }

  /// Live messages for this conversation. Connects the socket, joins the room on
  /// the `connected` handshake frame, and emits every delivered message (including
  /// the echo of messages this client sends — dedupe by [ChatMessage.key]).
  Stream<ChatMessage> liveMessages() {
    final token = ApiClient.instance.token;
    if (token == null) {
      throw StateError('No auth token; call AuthRepository.ensureToken() first');
    }
    _socket.connect(token);
    return _socket.stream.expand<ChatMessage>((frame) {
      switch (frame['type']) {
        case 'connected':
          _socket.send({'type': 'join', 'friendUid': friendUid});
          return const [];
        case 'message':
          final m = frame['message'];
          if (m is Map) {
            return [ChatMessage.fromJson(Map<String, dynamic>.from(m))];
          }
          return const [];
        default:
          return const [];
      }
    });
  }

  /// Send a message over the socket (server persists it + broadcasts to the room).
  void send(String text) =>
      _socket.send({'type': 'message', 'to': friendUid, 'text': text});

  /// Mark a message read on both ends (POST /api/chats/:friendUid/read).
  Future<void> markRead(String key) =>
      ApiClient.instance.postJson('/api/chats/$friendUid/read', {'key': key});

  void dispose() => _socket.dispose();
}

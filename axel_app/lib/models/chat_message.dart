/// A single chat message. Mirrors the shape stored in Realtime Database (and now
/// served by axel_backend). `toMap()` reproduces the exact untyped map the existing
/// chat UI consumes, so the model can be introduced without rewriting the widgets.
class ChatMessage {
  final String key;
  final String uid;
  final String name;
  final String message;
  final String type;
  final String time;
  final String? profile;
  final String? verified;
  final String? seen;

  ChatMessage({
    required this.key,
    required this.uid,
    required this.name,
    required this.message,
    required this.type,
    required this.time,
    this.profile,
    this.verified,
    this.seen,
  });

  bool get isSeen => seen != null;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        key: json['key']?.toString() ?? '',
        uid: json['uid']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        type: json['type']?.toString() ?? 'text',
        time: json['time']?.toString() ?? '',
        profile: json['profile']?.toString(),
        verified: json['verified']?.toString(),
        seen: json['seen']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'uid': uid,
        'name': name,
        'message': message,
        'type': type,
        'time': time,
        if (profile != null) 'profile': profile,
        if (verified != null) 'verified': verified,
        if (seen != null) 'seen': seen,
      };

  /// The untyped map form the legacy chat widgets expect (same keys as RTDB).
  Map<dynamic, dynamic> toMap() => toJson();
}

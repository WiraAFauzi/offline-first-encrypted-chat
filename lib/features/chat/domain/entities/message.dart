class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String content; // ✅ Plain text only
  final int logicalClock;
  final String deviceId;
  final DateTime localTimestamp;
  final DateTime? serverTimestamp;
  final bool synced;
  final String status;

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.logicalClock,
    required this.deviceId,
    required this.localTimestamp,
    this.serverTimestamp,
    required this.synced,
    required this.status,
  });
}

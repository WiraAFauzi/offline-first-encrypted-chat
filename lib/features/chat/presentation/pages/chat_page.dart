import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/message.dart' as domain;

class ChatPage extends StatefulWidget {
  final ChatRepositoryImpl repository;

  const ChatPage({
    super.key,
    required this.repository,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatRepositoryImpl repository;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();

  final String currentUser = "user_1";

  bool _isNearBottom = true;

  @override
  void initState() {
    super.initState();
    repository = widget.repository;

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;

      final maxScroll = _scrollController.position.maxScrollExtent;
      final current = _scrollController.offset;

      _isNearBottom = (maxScroll - current) < 200;
    });
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();

    final message = domain.Message(
      id: const Uuid().v4(), //change this back to const Uuid().v4()
      chatId: "chat_1",
      senderId: currentUser,
      content: text,
      logicalClock: 1,
      deviceId: "device_A",
      localTimestamp: DateTime.now(),
      serverTimestamp: null,
      synced: false,
      status: "pending",
    );

    await repository.sendMessage(message);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (!_isNearBottom) return;

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildStatusIcon(domain.Message msg) {
    if (!msg.synced) {
      return const Icon(Icons.access_time, size: 14, color: Colors.orange);
    }

    // You can later expand this to "delivered" / "read"
    return const Icon(Icons.done_all, size: 16, color: Colors.blue);
  }

  Widget _buildBubble(domain.Message msg) {
    final isMe = msg.senderId == currentUser;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isMe ? Colors.blue[200] : Colors.grey[300],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe
                ? const Radius.circular(16)
                : const Radius.circular(4),
            bottomRight: isMe
                ? const Radius.circular(4)
                : const Radius.circular(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                msg.content,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            if (isMe) ...[
              const SizedBox(width: 6),
              _buildStatusIcon(msg),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Offline First Chat"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<domain.Message>>(
              stream: repository.watchMessages("chat_1"),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return _buildBubble(msg);
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      decoration: const InputDecoration(
                        hintText: "Type a message...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sendMessage,
                    icon: const Icon(Icons.send),
                    color: Colors.blue,
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'ai.service.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.createdAt,
  });

  factory ChatMessage.fromDoc(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      text: data['text']?.toString() ?? '',
      isUser: data['isUser'] == true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  // Call this method before logging out
  static Future<void> deleteCurrentUserChatsBeforeLogout() async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final CollectionReference chatRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('chats');

    // Batch delete all messages
    while (true) {
      final snapshot = await chatRef.limit(400).get();
      if (snapshot.docs.isEmpty) break;

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < 400) break;
    }
  }

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  bool _chatClosed = false;
  bool _deleteStarted = false;
  String? _uid;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  void dispose() {
    _chatClosed = true;
    _deleteChatsOnce();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _deleteChatsOnce() async {
    if (_deleteStarted) return;
    _deleteStarted = true;

    if (_uid == null) return;
    try {
      await ChatBotScreen.deleteCurrentUserChatsBeforeLogout();
    } catch (e) {
      debugPrint("Delete Chat History Error: $e");
    }
  }

  Stream<List<ChatMessage>> _chatStream() {
    if (_uid == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('chats')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => ChatMessage.fromDoc(doc)).toList(),
        );
  }

  Future<String> _getBotReply(String message) async {
    try {
      final reply = await AIService.getReply(message);
      return reply;
    } catch (e) {
      debugPrint("ChatGPT Exception: $e");
      return "Error: Unable to connect to AI. Check internet.";
    }
  }

  Future<void> _sendMessage() async {
    final String text = _textController.text.trim();
    if (text.isEmpty || _uid == null || _isSending || _chatClosed) return;

    setState(() {
      _isSending = true;
      _textController.clear();
    });

    try {
      final chatRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('chats');

      await chatRef.add({
        'text': text,
        'isUser': true,
        'createdAt': Timestamp.now(),
      });

      _scrollToBottom();

      final reply = await _getBotReply(text);
      if (_chatClosed) return;

      await chatRef.add({
        'text': reply,
        'isUser': false,
        'createdAt': Timestamp.now(),
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint("Send Message Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Message error: $e")));
      }
    } finally {
      if (mounted && !_chatClosed) setState(() => _isSending = false);
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _messageBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: msg.isUser ? Colors.orange : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isUser ? Colors.white : Colors.black,
            fontSize: 15,
            height: 1.35,
          ),
        ),
      ),
    );
  }

  Widget _inputBox() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: "Ask anything...",
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send, size: 30),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _handleBackPressed() async {
    _chatClosed = true;
    await _deleteChatsOnce();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _uid != null;

    return WillPopScope(
      onWillPop: _handleBackPressed,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF7FF),
        appBar: AppBar(
          title: const Text("AI Chatbot"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 1,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              _chatClosed = true;
              await _deleteChatsOnce();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: !isLoggedIn
                  ? const Center(child: Text("Please login first"))
                  : StreamBuilder<List<ChatMessage>>(
                      stream: _chatStream(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Text("Firestore error: ${snapshot.error}"),
                          );
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final messages = snapshot.data ?? [];
                        if (messages.isEmpty) {
                          return const Center(
                            child: Text("Ask anything about food..."),
                          );
                        }

                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(12),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            return _messageBubble(messages[index]);
                          },
                        );
                      },
                    ),
            ),
            _inputBox(),
          ],
        ),
      ),
    );
  }
}

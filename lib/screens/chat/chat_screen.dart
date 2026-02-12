
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../services/user_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/message_bubble.dart';
import '../../core/constants.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final UserModel otherUser;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.otherUser,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  final UserService _userService = UserService();
  final ScrollController _scrollController = ScrollController();
  File? _imageFile;
  bool _isUploading = false;
  Timer? _typingTimer;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTextChanged);
    _messageController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  void _onTextChanged() {
    final currentUser = Provider.of<AuthProvider>(context, listen: false).user;
    if (currentUser == null) return;

    if (_messageController.text.isNotEmpty && !_isTyping) {
      _isTyping = true;
      _chatService.setTypingStatus(widget.roomId, currentUser.uid, true);
    }

    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 1000), () {
      if (_isTyping) {
        _isTyping = false;
        _chatService.setTypingStatus(widget.roomId, currentUser.uid, false);
      }
    });
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final currentUser = Provider.of<AuthProvider>(context, listen: false).user!;
    final text = _messageController.text.trim();
    _messageController.clear();
    _isTyping = false;
    _chatService.setTypingStatus(widget.roomId, currentUser.uid, false);

    final message = MessageModel(
      senderId: currentUser.uid,
      text: text,
      imageUrl: '',
      type: 'text',
      timestamp: DateTime.now(),
      isSeen: false,
    );

    await _chatService.sendMessage(widget.roomId, message);
    _scrollToBottom();
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _isUploading = true;
      });

      try {
        File file = File(pickedFile.path);
        final currentUser = Provider.of<AuthProvider>(context, listen: false).user!;
        
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        Reference ref = FirebaseStorage.instance
            .ref()
            .child('chat_images')
            .child(widget.roomId)
            .child(fileName);
            
        await ref.putFile(file);
        String imageUrl = await ref.getDownloadURL();

        final message = MessageModel(
          senderId: currentUser.uid,
          text: '📷 Image',
          imageUrl: imageUrl,
          type: 'image',
          timestamp: DateTime.now(),
          isSeen: false,
        );

        await _chatService.sendMessage(widget.roomId, message);
        _scrollToBottom();
      } catch (e) {
        debugPrint('Error sending image: $e');
        if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error sending image: $e')),
            );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0, 
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<UserModel?>(
          stream: _userService.getUserStream(widget.otherUser.uid),
          builder: (context, snapshot) {
            final user = snapshot.data ?? widget.otherUser;
            return Row(
              children: [
                CircleAvatar(
                  backgroundImage: user.photoUrl != null
                      ? NetworkImage(user.photoUrl!)
                      : null,
                  child: user.photoUrl == null
                      ? Text(user.name[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: const TextStyle(fontSize: 16)),
                    Text(
                      user.isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        color: user.isOnline ? Colors.green : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _chatService.getMessages(widget.roomId),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final messages = snapshot.data!;
                
                // Mark messages as seen when loaded
                if (messages.isNotEmpty) {
                    // We need to defer this to avoid build conflicts or use a separate effect
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                        final currentUser = Provider.of<AuthProvider>(context, listen: false).user;
                        if (currentUser != null) {
                             _chatService.markMessagesAsSeen(widget.roomId, currentUser.uid);
                        }
                    });
                }

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  itemCount: messages.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == currentUser?.uid;

                    return MessageBubble(
                      message: msg,
                      isMe: isMe,
                    );
                  },
                );
              },
            ),
          ),
          StreamBuilder<bool>(
            stream: _chatService.getTypingStatus(widget.roomId, widget.otherUser.uid),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data == true) {
                return const Padding(
                  padding: EdgeInsets.only(left: 16, bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Typing...',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          if (_isUploading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.image), 
                  onPressed: _isUploading ? null : _sendImage,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send), 
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

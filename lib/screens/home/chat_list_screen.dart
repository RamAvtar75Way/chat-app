
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_service.dart';
import '../../services/user_service.dart';
import '../../models/chat_room_model.dart';
import '../../models/user_model.dart';
import '../chat/chat_screen.dart';
import '../search/user_search_screen.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../../core/constants.dart';
import '../../widgets/user_avatar.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  final UserService _userService = UserService();

  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const UserSearchScreen()),
              );
            },
          ),
          GestureDetector(
            onTap: () {
               Navigator.of(context).push(
                 MaterialPageRoute(builder: (_) => const ProfileScreen()),
               );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: FutureBuilder<UserModel?>(
                future: _userService.getUser(currentUser?.uid ?? ''),
                builder: (context, snapshot) {
                   final user = snapshot.data;
                   return UserAvatar(
                     photoUrl: user?.photoUrl,
                     userName: user?.name ?? '?',
                     radius: 18,
                   );
                },
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<ChatRoomModel>>(
        stream: _chatService.getUserChats(currentUser!.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final chatRooms = snapshot.data ?? [];
          if (chatRooms.isEmpty) {
            return const Center(
              child: Text('No chats yet. Search for users to start logic!'),
            );
          }

          return ListView.builder(
            itemCount: chatRooms.length,
            itemBuilder: (context, index) {
              final room = chatRooms[index];
              final otherUserId = room.members.firstWhere((id) => id != currentUser.uid);

              return FutureBuilder<UserModel?>(
                future: _userService.getUser(otherUserId),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) return const SizedBox.shrink();

                  final otherUser = userSnapshot.data!;

                  return ListTile(
                    leading: UserAvatar(
                      photoUrl: otherUser.photoUrl,
                      userName: otherUser.name,
                    ),
                    title: Text(otherUser.name),
                    subtitle: Text(
                      room.lastMessage.isNotEmpty ? room.lastMessage : 'Start a conversation',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: room.unreadCounts[currentUser.uid] != null && room.unreadCounts[currentUser.uid] > 0
                             ? FontWeight.bold 
                             : FontWeight.normal,
                      ),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat('hh:mm a').format(room.lastTimestamp),
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        if (room.unreadCounts[currentUser.uid] != null && room.unreadCounts[currentUser.uid] > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${room.unreadCounts[currentUser.uid]}',
                              style: const TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                      ],
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            roomId: room.roomId,
                            otherUser: otherUser,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

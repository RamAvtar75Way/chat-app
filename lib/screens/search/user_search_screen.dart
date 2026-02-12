
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/user_avatar.dart';
import '../chat/chat_screen.dart';

class UserSearchScreen extends StatefulWidget {
  const UserSearchScreen({super.key});

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final UserService _userService = UserService();
  final ChatService _chatService = ChatService();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search by email...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.grey),
          ),
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
          },
        ),
      ),
      body: StreamBuilder<List<UserModel>>(
              stream: _searchQuery.isEmpty 
                  ? _userService.getRecentUsers() 
                  : _userService.searchUsers(_searchQuery),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = snapshot.data ?? [];
                if (users.isEmpty) return const Center(child: Text('No users found'));

                return Column(
                  children: [
                    if (_searchQuery.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Recent Users/Suggestions', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        ),
                      ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = users[index];
                          if (user.uid == currentUser?.uid) return const SizedBox.shrink();

                            return ListTile(
                              leading: UserAvatar(
                                photoUrl: user.photoUrl,
                                userName: user.name,
                              ),
                            title: Text(user.name),
                            subtitle: Text(user.email),
                            onTap: () async {
                              final roomId = await _chatService.createOrGetChatRoom(
                                currentUser!.uid,
                                user.uid,
                              );
                              if (mounted) {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      roomId: roomId,
                                      otherUser: user,
                                    ),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models.dart';

class UsersNotifier extends StateNotifier<List<User>> {
  UsersNotifier() : super([]); // Starts empty as per design.md

  void addUser(User user) {
    state = [...state.where((u) => u.id != user.id), user];
  }

  void removeUser(String userId) {
    state = state.where((u) => u.id != userId).toList();
  }

  void setOnlineStatus(String userId, bool isOnline) {
    state = [
      for (final u in state)
        if (u.id == userId) u.copyWith(isOnline: isOnline) else u
    ];
  }

  void setUsers(List<User> users) {
    state = users;
  }

  void clear() {
    state = [];
  }
}

final usersProvider = StateNotifierProvider<UsersNotifier, List<User>>((ref) {
  return UsersNotifier();
});

/// Account information for the currently signed-in user.
class AppUser {
  final int id;
  final String name;
  final String email;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
  });
}

/// The user who is currently logged in (null if nobody is).
AppUser? currentUser;
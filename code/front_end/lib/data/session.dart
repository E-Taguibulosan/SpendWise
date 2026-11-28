/// TEMPORARY in-memory accounts, so Sign up and Log in work without a database.
/// The Backend dev will replace this with SQLite.
class AppUser {
  final String name;
  final String email;
  final String password;

  const AppUser({
    required this.name,
    required this.email,
    required this.password,
  });
}

/// Starts with one test account: alex@gmail.com / alex123
final List<AppUser> registeredUsers = [
  const AppUser(name: 'E', email: 'efren@gmail.com', password: 'efren123'),
];

/// The user who is currently logged in (null if nobody is).
AppUser? currentUser;
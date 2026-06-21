/// A signed-in user, decoupled from any specific auth provider.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    this.displayName,
  });

  final String id;
  final String email;
  final String? displayName;

  /// First name (or the email prefix) for greetings.
  String get firstName {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim().split(' ').first;
    }
    return email.split('@').first;
  }

  /// Up-to-two-letter initials for avatars.
  String get initials {
    final String base = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()
        : email;
    final List<String> parts =
        base.split(RegExp(r'[\s@._]+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}

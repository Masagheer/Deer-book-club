/// Someone in a bookclub, with the name and picture from their profile.
class ClubMember {
  final String userId;
  final String role; // owner | admin | member
  final String? joinedAt;
  final String username;
  final String? avatarUrl;

  const ClubMember({
    required this.userId,
    required this.role,
    required this.joinedAt,
    required this.username,
    required this.avatarUrl,
  });

  bool get isOwner => role == 'owner';
  int get _rank => isOwner ? 0 : (role == 'admin' ? 1 : 2);

  /// Joins the club's member rows with their profiles: the owner first, then
  /// admins, then everyone else, longest in the club first.
  static List<ClubMember> fromRows(List rows, List profiles) {
    final byId = {for (final p in profiles) p['id']: p as Map};
    return [
      for (final r in rows)
        ClubMember(
          userId: r['user_id'] as String,
          role: r['role'] as String,
          joinedAt: r['joined_at'] as String?,
          username:
              (byId[r['user_id']]?['username'] as String?) ?? 'Unknown User',
          avatarUrl: byId[r['user_id']]?['avatar_url'] as String?,
        ),
    ]..sort((a, b) {
        final byRole = a._rank.compareTo(b._rank);
        return byRole != 0
            ? byRole
            : (a.joinedAt ?? '').compareTo(b.joinedAt ?? '');
      });
  }
}

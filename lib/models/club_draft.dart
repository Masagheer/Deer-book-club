import 'dart:io';

/// Who can find and join a club. Used while creating a club and in settings.
///
///   isPrivate        -> hidden from search and discovery
///   approvalRequired -> an owner or admin accepts each person; otherwise
///                       people join right away
class ClubAccess {
  final bool isPrivate;
  final bool approvalRequired;
  const ClubAccess({required this.isPrivate, required this.approvalRequired});

  ClubAccess copyWith({bool? isPrivate, bool? approvalRequired}) => ClubAccess(
        isPrivate: isPrivate ?? this.isPrivate,
        approvalRequired: approvalRequired ?? this.approvalRequired,
      );

  String get label => isPrivate
      ? (approvalRequired
          ? 'Private, with approval'
          : 'Private, anyone with the link')
      : (approvalRequired
          ? 'Public, with approval'
          : 'Public, open to everyone');

  @override
  bool operator ==(Object other) =>
      other is ClubAccess &&
      other.isPrivate == isPrivate &&
      other.approvalRequired == approvalRequired;

  @override
  int get hashCode => Object.hash(isPrivate, approvalRequired);
}

/// The steps of "Create a bookclub", in order.
enum ClubStep { basics, socials, access, discovery, rules, pastBooks, link, members }

/// Everything typed so far while creating a bookclub. The club
/// row exists from step 1 on, so going back edits it instead of making another.
class ClubDraft {
  String? id;
  String name = '';
  String tagline = '';
  File? image; // picked but not uploaded yet
  String? imageUrl;

  /// null until the user chooses. The club stays private until then.
  ClubAccess? access;

  String language = 'en';
  String? country;
  Set<String> interests = {};
  List<String> rules = [];

  /// true once "Your bookclub is ready!" was reached.
  bool finished = false;

  bool get isPublic => access?.isPrivate == false;

  /// Private clubs can't be discovered, so they skip that step.
  List<ClubStep> get steps => [
        for (final s in ClubStep.values)
          if (s != ClubStep.discovery || isPublic) s,
      ];

  int get total => steps.length;
  int number(ClubStep s) => steps.indexOf(s) + 1;
}

/// A club in search results and discovery.
class ClubPreview {
  final String id;
  final String name;
  final String bio;
  final String? imageUrl;
  final int memberCount;
  final bool isPrivate;
  final bool approvalRequired;
  final List<String> interests;
  final String? language;
  final String? country;
  final String? readingTitle;
  final bool isMember;
  final String? requestStatus;
  final int shared; // interests in common with me

  const ClubPreview({
    required this.id,
    required this.name,
    this.bio = '',
    this.imageUrl,
    this.memberCount = 0,
    this.isPrivate = false,
    this.approvalRequired = true,
    this.interests = const [],
    this.language,
    this.country,
    this.readingTitle,
    this.isMember = false,
    this.requestStatus,
    this.shared = 0,
  });

  factory ClubPreview.fromRow(Map m) => ClubPreview(
        id: m['id'] as String,
        name: (m['name'] as String?) ?? '',
        bio: ((m['bio'] as String?) ?? '').trim(),
        imageUrl: m['image_url'] as String?,
        memberCount: (m['member_count'] as num?)?.toInt() ?? 0,
        isPrivate: m['is_private'] == true,
        approvalRequired: m['approval_required'] != false,
        interests: List<String>.from((m['interests'] as List?) ?? const []),
        language: m['language'] as String?,
        country: m['country'] as String?,
        readingTitle: m['reading_title'] as String?,
        isMember: m['is_member'] == true,
        requestStatus: m['request_status'] as String?,
        shared: (m['shared'] as num?)?.toInt() ?? 0,
      );

  bool get isPending => !isMember && requestStatus == 'pending';
}

/// A person in the "add by username" search.
class ReaderResult {
  final String id;
  final String username;
  final String? avatarUrl;
  final String state; // 'none' | 'member' | 'invited'
  final int shared;

  const ReaderResult({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.state = 'none',
    this.shared = 0,
  });

  factory ReaderResult.fromRow(Map m) => ReaderResult(
        id: m['id'] as String,
        username: (m['username'] as String?) ?? 'Unknown',
        avatarUrl: m['avatar_url'] as String?,
        state: (m['state'] as String?) ?? 'none',
        shared: (m['shared'] as num?)?.toInt() ?? 0,
      );

  ReaderResult withState(String s) => ReaderResult(
      id: id, username: username, avatarUrl: avatarUrl, state: s, shared: shared);
}

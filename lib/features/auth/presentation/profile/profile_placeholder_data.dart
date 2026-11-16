/// Visual placeholder data for the Profile UI foundation (Task 03).
///
/// NOTHING here talks to the backend — every value exists only so the
/// profile structure can be reviewed and tested before its real feature
/// ships. Later tasks replace these with the actual stats/posts/suggestions
/// data sources; keep them grouped here so the swap is one-file work.
abstract class ProfilePlaceholderData {
  /// Followers/following shown in the identity section. Posts intentionally
  /// matches [placeholderPostCount] so the count and the grid agree.
  static const int followersCount = 186;
  static const int followingCount = 204;

  /// Placeholder tiles rendered in the Posts grid (also shown as the
  /// posts stat).
  static const int placeholderPostCount = 9;

  /// Horizontally scrollable account suggestions (mock). The follow and
  /// dismiss buttons are pure local UI state — no network, no discovery.
  static const List<FluxSuggestedAccount> suggestions = [
    FluxSuggestedAccount(
      name: 'Maya Chen',
      username: 'mayachen',
      mutuals: 'Followed by alex_rivera',
    ),
    FluxSuggestedAccount(
      name: 'Devon Park',
      username: 'devonp',
      mutuals: 'Followed by sam_waves',
    ),
    FluxSuggestedAccount(
      name: 'Aria Lindqvist',
      username: 'aria.l',
      mutuals: 'Followed by mayachen and 2 others',
    ),
    FluxSuggestedAccount(
      name: 'Noah Fields',
      username: 'noahfields',
      mutuals: 'Followed by devonp',
    ),
    FluxSuggestedAccount(
      name: 'Priya Nair',
      username: 'priyanair',
      mutuals: 'Suggested for you',
    ),
  ];
}

/// One suggested-account card in the Discover people rail.
class FluxSuggestedAccount {
  final String name;
  final String username;
  final String mutuals;

  const FluxSuggestedAccount({
    required this.name,
    required this.username,
    required this.mutuals,
  });
}

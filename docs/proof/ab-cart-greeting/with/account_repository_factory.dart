import 'account_repository.dart';

/// Builds an [AccountRepository] for a signed-in customer's access token.
///
/// Account endpoints need an authenticated GraphQL client, which depends on
/// the token, so the repository cannot be a single app-wide instance. The
/// factory is registered once in `lib/main.dart` and injected into the blocs
/// and cubits that need account data.
typedef AccountRepositoryFactory =
    AccountRepository Function(String accessToken);

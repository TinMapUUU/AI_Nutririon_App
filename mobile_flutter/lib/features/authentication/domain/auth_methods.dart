import 'auth_models.dart';

/// Durable UI hint written after Supabase confirms a password login or update.
/// Never used as authentication evidence (`mobile/lib/auth-methods.ts`).
const String kMupyPasswordSetMetadataKey = 'mupy_password_set';

List<String> getSupabaseAuthProviders(AuthSessionSnapshot? session) {
  if (session == null) return const <String>[];

  final result = <String>{...session.providerList};

  final rawProviders = session.appMetadata['providers'];
  if (rawProviders is List<Object?>) {
    for (final provider in rawProviders) {
      if (provider is String && provider.isNotEmpty) {
        result.add(provider);
      }
    }
  }

  final firstProvider = session.appMetadata['provider'];
  if (firstProvider is String && firstProvider.isNotEmpty) {
    result.add(firstProvider);
  }

  return result.toList(growable: false);
}

bool hasMupyPasswordMarker(AuthSessionSnapshot? session) {
  return session?.userMetadata[kMupyPasswordSetMetadataKey] == true;
}

Map<String, Object?> getUserMetadataWithPasswordMarker(
  AuthSessionSnapshot? session,
) {
  return <String, Object?>{
    ...?session?.userMetadata,
    kMupyPasswordSetMetadataKey: true,
  };
}

bool hasPasswordAuthMethod(AuthSessionSnapshot? session) {
  final providers = getSupabaseAuthProviders(session);
  return providers.any((p) => p == 'email' || p == 'password') ||
      hasMupyPasswordMarker(session);
}

bool isGoogleOnlyUser(AuthSessionSnapshot? session) {
  final providers = getSupabaseAuthProviders(session);
  return providers.contains('google') && !hasPasswordAuthMethod(session);
}

/// Only accepts GoTrue's structured error code (`current_password_required`).
bool isCurrentPasswordRequiredError(String? code) {
  return code == 'current_password_required';
}

bool isReauthenticationNeededError({String? code, String? message}) {
  final normalizedCode = (code ?? '').toLowerCase();
  final normalizedMessage = (message ?? '').toLowerCase();
  return normalizedCode == 'reauthentication_needed' ||
      normalizedCode.contains('reauthenticate') ||
      normalizedMessage.contains('reauthenticate') ||
      normalizedMessage.contains('reauthentication');
}

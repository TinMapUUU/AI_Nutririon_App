/// Normalizes any BCP-47 locale tag to Mupy's supported backend/auth locales.
///
/// Parity with `mobile/lib/locale-helper.ts`: any string starting with `"vi"`
/// resolves to `"vi"`; everything else resolves to `"en"`.
String normalizeAuthLocale(String? rawLocale) {
  final normalized = rawLocale?.trim().toLowerCase() ?? '';
  if (normalized.startsWith('vi')) {
    return 'vi';
  }
  return 'en';
}

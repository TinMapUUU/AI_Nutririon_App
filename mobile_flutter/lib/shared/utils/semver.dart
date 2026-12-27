/// Compares two semantic version strings (`major.minor.patch`).
///
/// Returns `-1` if `a < b`, `0` if `a == b`, and `1` if `a > b`.
/// Leading `v`/`V` and build/prerelease suffixes (`+1`, `-beta.1`) are stripped
/// before numeric comparison.
int compareSemver(String a, String b) {
  final partsA = _parseVersionParts(a);
  final partsB = _parseVersionParts(b);
  final maxLen = partsA.length > partsB.length ? partsA.length : partsB.length;

  for (var i = 0; i < maxLen; i++) {
    final valA = i < partsA.length ? partsA[i] : 0;
    final valB = i < partsB.length ? partsB[i] : 0;
    if (valA != valB) {
      return valA < valB ? -1 : 1;
    }
  }
  return 0;
}

List<int> _parseVersionParts(String version) {
  var cleaned = version.trim();
  if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
    cleaned = cleaned.substring(1);
  }
  cleaned = cleaned.split('+').first.split('-').first;
  if (cleaned.isEmpty) return const <int>[0, 0, 0];

  return cleaned
      .split('.')
      .map((segment) => int.tryParse(segment.trim()) ?? 0)
      .toList(growable: false);
}

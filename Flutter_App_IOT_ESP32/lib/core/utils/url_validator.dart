/// Validates and normalizes HTTP/HTTPS backend URLs.
abstract final class UrlValidator {
  /// Removes whitespace and any trailing slashes from [rawUrl].
  static String normalize(String rawUrl) {
    var trimmed = rawUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Returns an error message if [rawUrl] is invalid, or `null` when valid.
  static String? validate(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return 'Backend URL cannot be empty.';
    }

    final normalized = normalize(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return 'Enter a valid URL (e.g., http://192.168.29.214:3000).';
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return 'URL must start with http:// or https://.';
    }

    if (uri.host.isEmpty) {
      return 'URL must include a valid host or IP address.';
    }

    if (uri.hasQuery || uri.hasFragment) {
      return 'Backend base URL should not contain query parameters or fragments.';
    }

    return null;
  }

  static bool isValid(String? rawUrl) => validate(rawUrl) == null;
}

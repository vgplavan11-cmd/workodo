class ParsedMeetingUrl {
  const ParsedMeetingUrl({
    required this.normalizedUrl,
    required this.platformName,
  });

  final String normalizedUrl;
  final String platformName;
}

/// Normalizes a meeting URL (prepending https:// if protocol is omitted)
/// and detects the conferencing platform from the domain.
ParsedMeetingUrl? parseMeetingUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;

  final withProtocol = RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)
      ? trimmed
      : 'https://$trimmed';

  final uri = Uri.tryParse(withProtocol);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      !uri.host.contains('.')) {
    return null;
  }

  final host = uri.host.toLowerCase();
  String platformName = 'Meeting Link';

  if (host == 'meet.google.com' || host.endsWith('.meet.google.com')) {
    platformName = 'Google Meet';
  } else if (host == 'zoom.us' ||
      host.endsWith('.zoom.us') ||
      host == 'zoom.com' ||
      host.endsWith('.zoom.com')) {
    platformName = 'Zoom';
  } else if (host == 'teams.microsoft.com' ||
      host == 'teams.live.com' ||
      host.endsWith('.teams.microsoft.com')) {
    platformName = 'MS Teams';
  } else if (host == 'discord.gg' ||
      host == 'discord.com' ||
      host.endsWith('.discord.com')) {
    platformName = 'Discord';
  } else if (host == 'meet.jit.si' || host.endsWith('.jit.si')) {
    platformName = 'Jitsi';
  }

  return ParsedMeetingUrl(
    normalizedUrl: uri.toString(),
    platformName: platformName,
  );
}

export interface ParsedMeetingUrl {
  normalizedUrl: string;
  platformName: string;
}

/**
 * Normalizes a meeting URL (prepending https:// if protocol is omitted),
 * validates it as a well-formed HTTP/HTTPS URL, and detects the platform name.
 */
export function parseMeetingUrl(rawUrl: string): ParsedMeetingUrl {
  const trimmed = rawUrl.trim();
  if (!trimmed) {
    throw new Error('Meeting link is required');
  }

  const withProtocol = /^https?:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;

  let parsed: URL;
  try {
    parsed = new URL(withProtocol);
  } catch {
    throw new Error('Meeting link must be a valid URL');
  }

  if (
    (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') ||
    !parsed.hostname.includes('.')
  ) {
    throw new Error('Meeting link must be a valid URL');
  }

  const host = parsed.hostname.toLowerCase();
  let platformName = 'Meeting Link';

  if (host === 'meet.google.com' || host.endsWith('.meet.google.com')) {
    platformName = 'Google Meet';
  } else if (
    host === 'zoom.us' ||
    host.endsWith('.zoom.us') ||
    host === 'zoom.com' ||
    host.endsWith('.zoom.com')
  ) {
    platformName = 'Zoom';
  } else if (
    host === 'teams.microsoft.com' ||
    host === 'teams.live.com' ||
    host.endsWith('.teams.microsoft.com')
  ) {
    platformName = 'MS Teams';
  } else if (host === 'discord.gg' || host === 'discord.com' || host.endsWith('.discord.com')) {
    platformName = 'Discord';
  } else if (host === 'meet.jit.si' || host.endsWith('.jit.si')) {
    platformName = 'Jitsi';
  }

  return {
    normalizedUrl: parsed.toString(),
    platformName,
  };
}

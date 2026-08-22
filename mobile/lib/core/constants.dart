/// App-wide constants for MedMantra.
///
/// Override [kApiBaseUrl] per platform or environment by reading from
/// --dart-define flags or a flavour-specific constants file in a later phase.
library;

/// Backend API base URL.
///
/// Android emulator → 10.0.2.2 maps to host machine localhost.
/// iOS simulator  → localhost works directly.
///
/// Swap this for your staging/prod URL when building release flavours.
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://192.168.29.171:8000/api/v1',
);

/// Application name shown in the UI.
const String kAppName = 'MedMantra';

/// Application version (keep in sync with pubspec.yaml).
const String kAppVersion = '1.0.0';

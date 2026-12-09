/// Base URL of the Django REST Framework backend (the `/api/v1/` root).
///
/// Every API class (core, Challenges, Community, Profile) reads it from here,
/// so there is one place to change. Override it at build time with
/// `--dart-define=CARBON_SENSE_API_URL=http://localhost:8000/api/v1/`
/// (for example to test against a local backend or Flutter Web).
const String apiBaseUrl = String.fromEnvironment(
  'CARBON_SENSE_API_URL',
  defaultValue: 'https://faishal-falih-carbon-sense.pws.cs.ui.ac.id/api/v1/',
);

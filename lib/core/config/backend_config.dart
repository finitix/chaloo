/// Backend configuration for the Chaloo app.
///
/// Only publishable credentials belong in a mobile client. The Supabase
/// secret key and any phone.email server API key must stay on a backend or
/// Edge Function and must never be bundled into the APK.
abstract final class BackendConfig {
  // Supabase project (publishable key is safe to ship in the client).
  static const String supabaseUrl = 'https://vneqnzdlqqcfikhzvlkq.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_o028Rx9yb271yuT57-Hx_g_DkFNIwLm';

  // Private bucket that holds ID documents and selfies.
  static const String kycBucket = 'kyc';

  // phone.email sign-in (https://www.phone.email).
  // submit-login and verify-login are the same endpoints the phone.email
  // verification page uses; only the public client id is required.
  static const String phoneEmailClientId = '12780210936031623514';
  static const String phoneEmailAuthUrl = 'https://auth.phone.email/log-in';
  static const String phoneEmailSubmitUrl =
      'https://auth.phone.email/submit-login';
  static const String phoneEmailVerifyUrl =
      'https://auth.phone.email/verify-login';
  static const String phoneEmailUserInfoUrl =
      'https://eapi.phone.email/getuser';

  // Routing and place search (OpenStreetMap ecosystem).
  static const String osrmRouteUrl =
      'https://router.project-osrm.org/route/v1/driving';
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org';
  static const String httpUserAgent = 'Chaloo/1.0 (com.finitix.chaloo)';
}

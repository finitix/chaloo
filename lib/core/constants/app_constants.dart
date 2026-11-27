/// App-wide constants.
///
/// Mobile OTP verification is handled by phone.email. Profiles and the
/// community features (Airpool, Travel Buddies, Train Friends and Cash
/// Exchange) are stored in Supabase.
abstract final class AppConstants {
  static const String appName = 'Chaloo';
  static const String company = 'FINITIX';
  static const String tagline = "Let's go together.";
  static const String supportEmail = 'support@chaloo.app';

  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String osmAttribution = '© OpenStreetMap contributors';
  static const String userAgentPackageName = 'com.finitix.chaloo';

  static const double chandigarhLat = 30.7333;
  static const double chandigarhLng = 76.7794;

  static const double minExchangeAmount = 100;
  static const double maxExchangeAmount = 5000;

  static const Duration splashDuration = Duration(milliseconds: 2400);

  static const List<String> coachTypes = [
    'General',
    'Sleeper',
    'AC 3 Tier',
    'AC 2 Tier',
    'AC First Class',
    'Chair Car',
  ];

  static const List<String> languages = [
    'English',
    'Hindi',
    'Telugu',
    'Tamil',
    'Kannada',
    'Malayalam',
    'Punjabi',
    'Bengali',
    'Marathi',
    'Other',
  ];

  static const List<String> interests = [
    'Technology',
    'Music',
    'Movies',
    'Gaming',
    'Sports',
    'Travel',
    'Education',
    'Business',
    'General conversation',
  ];
}

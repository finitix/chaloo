import '../../data/models/models.dart';

/// On-device compatibility heuristics. These are estimates, not verified matches,
/// and make no claims about identity or safety.
abstract final class MatchService {
  static int airpoolCompatibility(AirpoolRequest mine, AirpoolRequest other) {
    if (mine.id == other.id) return 0;
    var score = 40;
    if (mine.flightNumber.toUpperCase() == other.flightNumber.toUpperCase()) {
      score += 24;
    }
    if (mine.airport == other.airport) score += 8;
    if (mine.finalDestination == other.finalDestination) {
      score += 16;
    } else if (mine.nearbyArea.toLowerCase() ==
        other.nearbyArea.toLowerCase()) {
      score += 10;
    }
    if (_sameDay(mine.travelDate, other.travelDate)) score += 10;
    final budgetGap = (mine.budget - other.budget).abs();
    if (budgetGap <= mine.budget * 0.2) score += 5;
    return score.clamp(45, 99);
  }

  static int trainCompatibility(TrainProfile? mine, TrainFriend friend) {
    if (mine == null) return friend.compatibility;
    var score = 32;
    if (mine.trainNumber == friend.trainNumber) score += 30;
    if (_sameDay(mine.journeyDate, friend.journeyDate)) score += 14;
    if (mine.language == friend.language) score += 10;
    final shared = mine.interests.toSet().intersection(
          friend.interests.toSet(),
        );
    score += shared.length * 4;
    if (mine.destination == friend.destination) score += 6;
    return score.clamp(40, 99);
  }

  static int sharedInterestCount(List<String> a, List<String> b) =>
      a.toSet().intersection(b.toSet()).length;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

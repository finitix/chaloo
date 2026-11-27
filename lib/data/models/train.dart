class TrainProfile {
  final String trainNumber;
  final String trainName;
  final DateTime journeyDate;
  final String boarding;
  final String destination;
  final String coachType;
  final String seat;
  final String language;
  final List<String> interests;
  final String intro;

  const TrainProfile({
    required this.trainNumber,
    required this.trainName,
    required this.journeyDate,
    required this.boarding,
    required this.destination,
    required this.coachType,
    this.seat = '',
    required this.language,
    required this.interests,
    required this.intro,
  });
}

class TrainFriend {
  final String id;
  final String name;
  final int age;
  final int avatarSeed;
  final String trainNumber;
  final String trainName;
  final DateTime journeyDate;
  final String boarding;
  final String destination;
  final String language;
  final List<String> interests;
  final String intro;
  final int compatibility;

  const TrainFriend({
    required this.id,
    required this.name,
    required this.age,
    this.avatarSeed = 0,
    required this.trainNumber,
    required this.trainName,
    required this.journeyDate,
    required this.boarding,
    required this.destination,
    required this.language,
    required this.interests,
    required this.intro,
    required this.compatibility,
  });
}

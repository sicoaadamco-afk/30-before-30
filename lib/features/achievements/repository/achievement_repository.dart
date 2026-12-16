import '../models/achievement.dart';

abstract class AchievementRepository {
  Future<List<Achievement>> getAchievements();
  Future<Achievement> saveAchievement(Achievement achievement);
  Future<void> deleteAchievement(String id);
}

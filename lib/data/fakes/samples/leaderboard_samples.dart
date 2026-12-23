import '../../models/leaderboard.dart';

/// 132 "Class leaderboard". The fake serves the same rows for every quiz and
/// every scope (Friend / Class / Link).
const List<LeaderboardEntry> sampleLeaderboard = [
  LeaderboardEntry(
    rank: 1,
    name: 'Joshua Rosales',
    duration: Duration(minutes: 4, seconds: 12),
    percent: 100,
    correct: 20,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 2,
    name: 'Big Mac',
    visibility: RankingVisibility.nickname,
    duration: Duration(minutes: 5, seconds: 3),
    percent: 95,
    correct: 19,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 3,
    name: 'Anonymous Hoot',
    visibility: RankingVisibility.anonymous,
    duration: Duration(minutes: 5, seconds: 58),
    percent: 90,
    correct: 18,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 4,
    name: 'Owl_4821',
    visibility: RankingVisibility.nickname,
    duration: Duration(minutes: 6, seconds: 59),
    percent: 80,
    correct: 16,
    total: 20,
    isYou: true,
  ),
];

/// The rest of the class under the design's four rows, for the full
/// leaderboard behind "View all" (GAP-19).
const List<LeaderboardEntry> sampleLeaderboardRest = [
  LeaderboardEntry(
    rank: 5,
    name: 'Ara Dela Cruz',
    duration: Duration(minutes: 7, seconds: 20),
    percent: 75,
    correct: 15,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 6,
    name: 'Night Owl',
    visibility: RankingVisibility.nickname,
    duration: Duration(minutes: 6, seconds: 41),
    percent: 70,
    correct: 14,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 7,
    name: 'Eya Santos',
    duration: Duration(minutes: 8, seconds: 2),
    percent: 70,
    correct: 14,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 8,
    name: 'Anonymous Owl',
    visibility: RankingVisibility.anonymous,
    duration: Duration(minutes: 7, seconds: 55),
    percent: 65,
    correct: 13,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 9,
    name: 'Miguel Tan',
    duration: Duration(minutes: 9, seconds: 14),
    percent: 60,
    correct: 12,
    total: 20,
  ),
  LeaderboardEntry(
    rank: 10,
    name: 'Kim Navarro',
    duration: Duration(minutes: 8, seconds: 48),
    percent: 55,
    correct: 11,
    total: 20,
  ),
];

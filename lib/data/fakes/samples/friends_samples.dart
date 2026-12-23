import '../../models/friends.dart';

/// The student's friend code (CF9 "Your code: @bryan.r"; the sample
/// student is "Bryan", D-27 / INC-42).
const sampleFriendCode = '@bryan';

/// CF8 "Studying now" (Ara, Joshua, Eya), then friends who are away. Eya's
/// line drops the design's "her" (INC-94). Ara is a friend on CF6 too.
const sampleFriends = [
  Friend(
    id: 'ara-dela-cruz',
    name: 'Ara Dela Cruz',
    status: FriendStatus.studying,
    activity: 'Reviewing ITE 13',
    streakDays: 12,
  ),
  Friend(
    id: 'joshua-reyes',
    name: 'Joshua Reyes',
    status: FriendStatus.playing,
    activity: 'Playing Reviewer Quest · Chapter 2',
  ),
  Friend(
    id: 'eya-santos',
    name: 'Eya Santos',
    status: FriendStatus.finished,
    activity: 'Finished the Week 3 topic',
  ),
  Friend(
    id: 'jomar-villanueva',
    name: 'Jomar Villanueva',
    activity: 'Studied yesterday',
  ),
  Friend(id: 'bea-lim', name: 'Bea Lim', activity: 'Studied 3 days ago'),
];

/// CF8 "Friend requests (2) · Mika Ramos, Leo Santos" (CF9 draws the same
/// two as people to add; they asked first, so they are requests, INC-94).
const sampleFriendRequests = [
  FriendRequest(
    id: 'mika-ramos',
    name: 'Mika Ramos',
    caption: 'BSIT 1 · 3 mutual friends',
  ),
  FriendRequest(
    id: 'leo-santos',
    name: 'Leo Santos',
    caption: 'BSCS 1 · same class code',
  ),
];

/// Every student the search and the codes know who is not a friend:
/// ITE 13 classmates from CF6 (Kim, Miguel, Paolo), the two who sent
/// requests, and one student from another class.
const samplePeople = [
  PersonSuggestion(
    id: 'kim-navarro',
    name: 'Kim Navarro',
    username: '@kim.n',
    caption: 'BSIT 2A · 3 mutual friends',
  ),
  PersonSuggestion(
    id: 'miguel-tan',
    name: 'Miguel Tan',
    username: '@miguel.t',
    caption: 'BSIT 2A · same class code',
  ),
  PersonSuggestion(
    id: 'paolo-reyes',
    name: 'Paolo Reyes',
    username: '@paolo.r',
    caption: 'BSIT 2A · 1 mutual friend',
  ),
  PersonSuggestion(
    id: 'mika-ramos',
    name: 'Mika Ramos',
    username: '@mika.r',
    caption: 'BSIT 1 · 3 mutual friends',
  ),
  PersonSuggestion(
    id: 'leo-santos',
    name: 'Leo Santos',
    username: '@leo.s',
    caption: 'BSCS 1 · same class code',
  ),
  PersonSuggestion(
    id: 'carla-mendoza',
    name: 'Carla Mendoza',
    username: '@carla.m',
    caption: 'BSCS 2B',
  ),
];

/// CF9 "From your class (ITE 13)": the first two classmates to add.
const suggestedPeopleIds = ['kim-navarro', 'miguel-tan'];

/// The class CF9's suggestions come from.
const suggestionsClassTitle = 'ITE 13';

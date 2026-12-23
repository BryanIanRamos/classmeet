import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/comment_samples.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// D-46: the student's name and program come from the profile fake, so a
/// change saved in Edit profile shows wherever another fake names them.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
    addTearDown(container.dispose);
  });

  Future<void> rename() async {
    final profile = container.read(profileRepositoryProvider);
    final me = await profile.fetchProfile();
    await profile.saveProfile(
      me.copyWith(username: 'Ian Cruz', programLabel: 'BSCS 3B'),
    );
  }

  test('question comments read the new name and program', () async {
    final comments = container.read(commentRepositoryProvider);
    await rename();
    final mine = (await comments.fetchComments(
      sampleQuestionId,
    )).where((c) => c.authorId == sampleMeId);
    expect(mine, isNotEmpty);
    for (final c in mine) {
      expect((c.authorName, c.authorMeta), ('Ian Cruz', 'BSCS 3B'));
    }
    final posted = await comments.postComment(sampleQuestionId, 'New one');
    expect(posted.authorName, 'Ian Cruz');
  });

  test('the public profile reads the new name and program', () async {
    await rename();
    final me = await container
        .read(peopleRepositoryProvider)
        .fetchPerson(sampleUser.id);
    expect(me.person.name, 'Ian Cruz');
    expect(me.person.isMe, isTrue);
    expect(me.programLabel, 'BSCS 3B');
    final followers = await container
        .read(peopleRepositoryProvider)
        .fetchFollowers('ara-dela-cruz');
    expect(followers.first.name, 'Ian Cruz');
  });

  test('shares and their links name the new author', () async {
    await rename();
    final sharing = container.read(sharingRepositoryProvider);
    final settings = await sharing.fetchShareSettings(sampleQuizId);
    expect(settings.author, 'Ian Cruz');
    final preview = await sharing.fetchLinkPreview(sampleShareCode);
    expect(preview.owner.name, 'Ian Cruz');
    expect(preview.topPlayers.map((p) => p.name), contains('Ian Cruz'));
    expect(
      preview.topPlayers.map((p) => p.name),
      isNot(contains(sampleUser.username)),
    );
  });

  test('a comment on shared work names the new author', () async {
    await rename();
    final code = sampleSharedWorks.first.code;
    final feedback = container.read(workFeedbackRepositoryProvider);
    final posted = await feedback.postComment(code, 'Thanks!');
    expect(posted.author.name, 'Ian Cruz');
    final all = await feedback.fetchComments(code);
    for (final c in all.where((c) => c.author.isMe)) {
      expect(c.author.name, 'Ian Cruz');
    }
  });

  test('a new room seats the student under the new name', () async {
    await rename();
    final room = await container
        .read(rushRoomRepositoryProvider)
        .createRoom(
          quizId: sampleQuizId,
          quizTitle: 'Quiz',
          length: RushLength.quick,
        );
    expect(room.seats.firstWhere((s) => s.isMe).name, 'Ian Cruz');
  });
}

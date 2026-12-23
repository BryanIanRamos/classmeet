import '../../models/mascot.dart';
import 'people_samples.dart';

/// The student's owl at the start (D-44): the starter look, with two vibes
/// and a motto picked.
const sampleMyMascot = Mascot(
  vibes: [StudyVibe.quizGrinder, StudyVibe.noteTaker],
  motto: 'Small steps, every day.',
  favouriteSubject: 'Introduction to Computing',
);

/// Other people's owls, by person id. Anyone not here has the starter owl
/// and says nothing.
const Map<String, Mascot> sampleMascots = {
  'ara-dela-cruz': Mascot(
    look: OwlLook(
      feathers: OwlFeathers.forest,
      accent: OwlAccent.sky,
      hat: OwlHat.beanie,
      glasses: OwlGlasses.square,
      neckwear: OwlNeckwear.scarf,
    ),
    vibes: [StudyVibe.nightOwl, StudyVibe.noteTaker, StudyVibe.teamPlayer],
    motto: 'Notes first, panic never.',
    favouriteSubject: 'Database Management Systems',
    traits: [StudyTrait.streakKeeper, StudyTrait.sharer],
  ),
  'joshua-reyes': Mascot(
    look: OwlLook(
      feathers: OwlFeathers.sunset,
      accent: OwlAccent.ember,
      hat: OwlHat.none,
      glasses: OwlGlasses.none,
      neckwear: OwlNeckwear.bowTie,
    ),
    vibes: [StudyVibe.quizGrinder, StudyVibe.calmUnderPressure],
    motto: 'One more quiz, then sleep.',
    favouriteSubject: 'Database Management Systems',
  ),
  'eya-santos': Mascot(
    look: OwlLook(
      feathers: OwlFeathers.rose,
      accent: OwlAccent.violet,
      hat: OwlHat.wizard,
      glasses: OwlGlasses.starShades,
      neckwear: OwlNeckwear.medal,
    ),
    vibes: [StudyVibe.earlyBird, StudyVibe.flashcardFan],
    motto: 'Flashcards before coffee.',
    traits: [StudyTrait.streakKeeper],
  ),
  araMatiasId: Mascot(
    look: OwlLook(
      feathers: OwlFeathers.midnight,
      accent: OwlAccent.talon,
      hat: OwlHat.crown,
      neckwear: OwlNeckwear.medal,
    ),
    vibes: [StudyVibe.deepDiver, StudyVibe.noteTaker, StudyVibe.nightOwl],
    motto: 'Read it twice, teach it once.',
    favouriteSubject: 'Visual Computing Fundamentals',
    traits: [StudyTrait.streakKeeper, StudyTrait.helper, StudyTrait.sharer],
  ),
  joshuaBeteId: Mascot(
    look: OwlLook(
      feathers: OwlFeathers.slate,
      accent: OwlAccent.sky,
      glasses: OwlGlasses.square,
    ),
    vibes: [StudyVibe.teamPlayer],
    traits: [StudyTrait.streakKeeper, StudyTrait.sharer],
  ),
};

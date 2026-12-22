import '../models/profile.dart';
import 'samples/profile_samples.dart';

/// Who is signed in, read on each call (D-46). The app wires the profile
/// fake's student here, so a name or program changed in Edit profile shows
/// wherever a fake prints the student (comments, shares, public profile,
/// rooms, new materials). A fake built alone reads [sampleMe].
typedef MeOf = UserProfile Function();

/// The sample student ([sampleUser]).
UserProfile sampleMe() => sampleUser;

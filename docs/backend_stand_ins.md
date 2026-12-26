# Backend stand-ins

ClassMeet has no backend yet. Everything below exists only to stand in for one, so the app runs and tests without a server. When the backend is connected, work through this list: remove what is under **Remove**, edit what is under **Change**, and decide what is under **Decide**.

**Keep this list complete.** Anything new that only stands in for the backend goes here in the same commit: a fake repository, sample data, a fake's test, a demo-only button or link, a placeholder image. Put it under its section, and also add a row to [Added later](#added-later). `dart run tool/check_stand_ins.dart` fails when a file in `lib/data/fakes/` or `test/data/fakes/` is missing from this list, or when a listed path no longer exists.

## Remove

### Fake repositories (`lib/data/fakes/`, 30 files)

Each one implements a repository interface from `lib/data/repositories/` with in-memory data. The real backend replaces it with a remote repository behind the same interface.

| Fake repository | Its sample data (`lib/data/fakes/samples/`) | Its test (`test/data/fakes/`) |
|---|---|---|
| `fake_ai_repository.dart` | `reader_samples.dart` | `fake_ai_repository_test.dart` |
| `fake_attempt_repository.dart` | `quiz_samples.dart`, `reader_samples.dart` | `fake_attempt_repository_test.dart` |
| `fake_auth_repository.dart` | `profile_samples.dart` | `fake_auth_repository_test.dart` |
| `fake_catalog_repository.dart` | `catalog_samples.dart` | `fake_catalog_repository_test.dart` |
| `fake_class_repository.dart` | `class_samples.dart` | `fake_class_repository_test.dart` |
| `fake_classroom_repository.dart` | `class_samples.dart`, `classroom_samples.dart` | `fake_classroom_repository_test.dart` |
| `fake_comment_repository.dart` | `comment_samples.dart` | `fake_comment_repository_test.dart` |
| `fake_create_repository.dart` | `create_samples.dart`, `flashcard_samples.dart` | `fake_create_repository_test.dart` |
| `fake_download_repository.dart` | `download_samples.dart` | `fake_download_repository_test.dart` |
| `fake_flashcard_repository.dart` | `flashcard_samples.dart` | `fake_flashcard_repository_test.dart` |
| `fake_friends_repository.dart` | `friends_samples.dart` | `fake_friends_and_groups_test.dart` |
| `fake_game_repository.dart` | none (best score inline) | none |
| `fake_group_repository.dart` | `group_samples.dart` | `fake_friends_and_groups_test.dart` |
| `fake_leaderboard_repository.dart` | `leaderboard_samples.dart`, `profile_samples.dart` | `fake_leaderboard_repository_test.dart` |
| `fake_mascot_repository.dart` | `mascot_samples.dart`, `people_samples.dart`, `profile_samples.dart` | `fake_mascot_repository_test.dart` |
| `fake_material_repository.dart` | `material_samples.dart` | `fake_material_repository_test.dart` |
| `fake_mistake_repository.dart` | `mistake_samples.dart` | `fake_mistake_repository_test.dart` |
| `fake_notification_repository.dart` | `notification_samples.dart` | `fake_notification_repository_test.dart` |
| `fake_people_repository.dart` | `people_samples.dart`, `profile_samples.dart` | `fake_people_repository_test.dart` |
| `fake_profile_repository.dart` | `profile_samples.dart` | `fake_profile_repository_test.dart` |
| `fake_quest_repository.dart` | `quest_samples.dart` | `fake_quest_repository_test.dart` |
| `fake_quiz_repository.dart` | `quiz_samples.dart` | `fake_quiz_repository_test.dart` |
| `fake_reader_repository.dart` | `reader_samples.dart` | `fake_reader_repository_test.dart` |
| `fake_review_center_repository.dart` | `review_center_samples.dart` | `fake_review_center_repository_test.dart` |
| `fake_rush_room_repository.dart` | `rush_samples.dart`, `people_samples.dart`, `profile_samples.dart` | `fake_rush_room_repository_test.dart` |
| `fake_search_repository.dart` | `search_samples.dart` | `fake_search_repository_test.dart` |
| `fake_sharing_repository.dart` | `sharing_samples.dart`, `people_samples.dart`, `profile_samples.dart` | `fake_sharing_repository_test.dart` |
| `fake_study_plan_repository.dart` | `study_plan_samples.dart` | `fake_study_plan_repository_test.dart` |
| `fake_wallet_repository.dart` | `wallet_samples.dart` | `fake_wallet_repository_test.dart` |
| `fake_work_feedback_repository.dart` | `work_feedback_samples.dart`, `people_samples.dart`, `profile_samples.dart` | `fake_work_feedback_repository_test.dart` |

### Fake helpers (`lib/data/fakes/`, 4 files)

| File | What it does | Its test |
|---|---|---|
| `fake_config.dart` | The `default` / `empty` / `error` scenario and the fake latency | `fake_config_test.dart` |
| `fake_me.dart` | The signed-in sample student | none |
| `fake_study_log.dart` | Remembers what the student answered while the app runs | none |
| `live_progress.dart` | Moves the sample study history by those answers (D-46) | none |

### Sample data used by several fakes

`people_samples.dart` and `profile_samples.dart` (the sample students and the signed-in student's profile) feed most of the fakes above. In all, `lib/data/fakes/samples/` holds 26 files, and each one appears in the table.

**Totals:** 60 files in `lib/data/fakes/` (about 9,300 lines) and 29 tests in `test/data/fakes/` (about 6,100 lines).

## Change (edit, don't delete)

| Where | Today | With the backend |
|---|---|---|
| `lib/data/providers.dart` | Every repository provider is bound to its fake (33 fake constructors). `sampleClassCodeProvider` gives the sample class code. | Bind the remote repositories here; this is the only swap point. Remove `sampleClassCodeProvider` with the demo buttons below. |
| `lib/core/env.dart` | `FAKE_SCENARIO`, `FAKE_LATENCY_MS`, and `DATA_SOURCE` (default `fake`) | `DATA_SOURCE=remote` becomes the default; keep or drop the fake flags depending on the decision about tests below. |
| `lib/features/home/presentation/screens/scan_class_screen.dart` | "Try sample code" opens the sample class (ITE16-2026) | Remove the button |
| `lib/features/friends/presentation/widgets/friend_code_sheet.dart` | "Try sample code" fills in `@carla.m` | Remove the button |
| `lib/features/friends/presentation/widgets/groups_tab.dart` | "Try sample code" fills in `CIRCLE-2026` | Remove the button |
| `lib/features/play/presentation/widgets/rush_join_sheet.dart` | "Try sample code" fills in room `QZ7M4` | Remove the button |
| `lib/features/study/presentation/screens/add_reviewer_screen.dart` | "Use a sample link" fills in a made-up Google Docs link | Remove the button |
| `lib/features/friends/presentation/widgets/text_entry_sheet.dart` | Shared sheet with the optional `sampleLabel` / `sampleValue` button | Drop those two parameters once nothing passes them |
| `lib/features/home/home_routes.dart` | The scan route reads `?code=` as a pretend scan (useful where there is no camera) | Keep only as a debug shortcut, or remove |
| `lib/core/dev/dev_catalog.dart` | Debug-only catalog routes point at sample IDs (`ITE16-2026`, `NOPE-0000`, `ite13`, …) | Point them at real test data, or leave them debug-only |

## Decide (when the backend comes)

- **Tests that run on the fakes.** 133 test files in `test/` (outside `test/data/fakes/`), 60 render tests in `test_render/` and `integration_test/all_paths_test.dart` build screens on top of the fakes. Deleting `lib/data/fakes/` breaks them all. The usual choice is to keep the fakes as test doubles: move `lib/data/fakes/` to `test/fakes/` and keep them out of the release app.
- **Computer classmates in Rush rooms.** `fake_rush_room_repository.dart` fills empty seats with computer players. The model supports them (`RushSeat.level`), so the real backend can keep them as a feature or drop them.
- **The owl avatar.** `assets/images/common/avatar.webp` is a Figma illustration and stays. It also serves as the sample student's profile photo (`sampleOwlAvatar` in `profile_samples.dart`). Real profile photos replace it in that role only.

## Not stand-ins (these stay)

- `assets/images/**` and `assets/rive/**`: design art exported from Figma.
- `tool/**`: development tools (Figma harvest, asset checks, WebP conversion, screenshots).
- `lib/data/device/**` and `lib/data/local/**`: real phone code (camera, speech, reminders, home-screen widgets, saved settings).
- `lib/data/repositories/**` and `lib/data/models/**`: the interfaces and models the backend implements.
- `test/helpers/fake_code_scanner.dart`: a test double for the camera, not for the backend.

## Added later

New stand-ins, newest last. Add a row in the same commit that adds the file or code, and also list it in its section above.

| Date | Path | What it stands in for |
|---|---|---|
| 2026-12-26 | `lib/data/fakes/samples/reader_samples.dart` | Sample code blocks (`ReaderCode`, D-50) in the data structures reviewers: generated reviewers with code come from the backend |
| 2026-12-26 | `lib/data/fakes/samples/quiz_samples.dart` | "Programming Basics Quiz" (`programmingBasicsQuizId`, D-50): 8 sample questions with code, listed in My quizzes; also its id in `fake_quiz_repository.dart` |

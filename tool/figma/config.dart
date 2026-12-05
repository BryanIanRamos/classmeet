/// Fixed Figma coordinates for "ClassMeet – Official" and local cache paths.
library;

const fileKey = 'NsPDhVmXnmtaCLIvtHaJTp';
const apiBase = 'https://api.figma.com/v1';

/// Section label → section node id (Page 1). The first five are the v1
/// sections (frames numbered in Figma); the rest came with the v2 update of
/// 2026-12-05 (sections labelled NEW and BROUGHT FORWARD).
const sections = {
  'onboarding': '5444:10018',
  'home': '5442:9758',
  'study': '5442:10636',
  'create': '5444:10921',
  'play': '5453:13880',
  'quiz-states': '5555:6066',
  'quiz-feedback': '5560:3784',
  'account-home': '5567:4091',
  'classes-study': '5567:4534',
  'creation-practice': '5567:5223',
  'bf-account-planning': '5567:5928',
  'bf-classes-friends': '5567:6522',
  'bf-profile-play': '5567:7146',
  'quiz-continuation': '5567:8081',
  'reader-quiz-formats': '5567:12078',
  'assigned-quiz': '5574:7408',
  'study-streak': '5583:7238',
  'flashcards-flip': '5586:7346',
};

/// Number prefix for sections whose frames carry names, not numbers (v2):
/// their frames become `<code><n>` in canvas (layer) order, e.g. `QS1`.
const sectionCodes = {
  'quiz-states': 'QS',
  'quiz-feedback': 'QF',
  'account-home': 'AH',
  'classes-study': 'CS',
  'creation-practice': 'CP',
  'bf-account-planning': 'AP',
  'bf-classes-friends': 'CF',
  'bf-profile-play': 'PP',
  'quiz-continuation': 'GQ',
  'reader-quiz-formats': 'RQ',
  'assigned-quiz': 'AQ',
  'study-streak': 'SS',
  'flashcards-flip': 'FF',
};

const designSystemPage = '5248:351';
const draftsPage = '5175:159';

/// Local caches (all gitignored under design/).
const figmaDir = 'design/figma';
const nodesDir = '$figmaDir/nodes';
const imagesDir = '$figmaDir/images';
const requestLog = '$figmaDir/requests.log';
const refDir = 'design/ref';
const specsDir = 'design/specs';
const framesCsv = 'design/frames.csv';
const illustrationsCsv = 'design/illustrations.csv';
const inventoryPath = 'design/notes/screen_inventory.md';
const trackerPath = 'DEV_TRACKER.md';

String nodesCachePath(String label) => '$nodesDir/$label.json';
String imageUrlsCachePath(String label, num scale, String format) =>
    '$imagesDir/$label@${scale}x.$format.json';
String imageFilePath(String label, String id, num scale, String format) =>
    '$imagesDir/$label/${safeId(id)}@${scale}x.$format';

/// Node ids contain `:`, which Windows file names can't.
String safeId(String id) => id.replaceAll(':', '-');

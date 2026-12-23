/// A file the student brings in for a reviewer (Add reviewer 86, 10.3).
final class PickedNote {
  const PickedNote({required this.name, required this.sizeBytes, this.path});

  /// The file name shown on its upload row ("IMG_2042.jpg").
  final String name;

  /// Its size, for the "2MB / 2MB" progress.
  final int sizeBytes;

  /// Where the file is on this device, when the platform says (null for the
  /// sample files; a bundled `assets/` image for the sample photos, so a
  /// written reviewer can show them, D-42). Nothing reads the bytes yet: OCR
  /// and the upload come with the backend (12.5, 11.7).
  final String? path;
}

/// The device's camera and file chooser for Add reviewer (86, task 10.3),
/// and the camera and gallery of the reviewer editor's photos (D-42).
///
/// The app uses `DeviceNotePicker` (set in `main`); tests, renders and the
/// dev catalog keep [SampleNotePicker].
abstract interface class NotePicker {
  /// A photo of the student's notes, or null when they backed out.
  Future<PickedNote?> takePhoto();

  /// A document or image from the device, or null when they backed out.
  Future<PickedNote?> chooseFile();

  /// A photo from the device's gallery, or null when they backed out.
  Future<PickedNote?> choosePhoto();
}

/// Hands out the design's sample files without opening anything: photos
/// `IMG_2042.jpg`, `IMG_2043.jpg`, … of 2 MB (frame 86), each showing the
/// bundled [samplePhotoPath] (from the camera or the gallery), and files
/// `Lecture_notes.pdf`, `Lecture_notes_2.pdf`, … of 3 MB. The names count
/// up from the first in each picker, so each Add reviewer screen starts
/// again (`notePickerProvider` is auto-disposed with it).
final class SampleNotePicker implements NotePicker {
  /// Size of a sample photo ("2MB / 2MB" on frame 86).
  static const photoBytes = 2 * 1024 * 1024;

  /// Size of a sample file.
  static const fileBytes = 3 * 1024 * 1024;

  /// The first sample photo is `IMG_2042.jpg` (frame 86).
  static const firstPhotoNumber = 2042;

  /// What a sample photo shows: the splash's board drawing.
  static const samplePhotoPath = 'assets/images/onboarding/splash_board.webp';

  int _photos = 0;
  int _files = 0;

  @override
  Future<PickedNote?> takePhoto() async => PickedNote(
    name: 'IMG_${firstPhotoNumber + _photos++}.jpg',
    sizeBytes: photoBytes,
    path: samplePhotoPath,
  );

  @override
  Future<PickedNote?> choosePhoto() => takePhoto();

  @override
  Future<PickedNote?> chooseFile() async {
    final number = ++_files;
    return PickedNote(
      name: number == 1 ? 'Lecture_notes.pdf' : 'Lecture_notes_$number.pdf',
      sizeBytes: fileBytes,
    );
  }
}

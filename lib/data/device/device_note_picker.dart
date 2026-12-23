import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'note_picker.dart';

/// [NotePicker] on the device (task 10.3): image_picker opens the camera,
/// file_picker the system file chooser.
///
/// Only `main` creates it. Where there is no camera to open (desktop
/// builds, [hasCamera] false) "Take photo" chooses an image file instead.
/// "Upload file" takes notes as documents, slides, text or images
/// ([fileExtensions]; no design names the types, INC-41).
final class DeviceNotePicker implements NotePicker {
  DeviceNotePicker({required this.hasCamera, ImagePicker? camera})
    : _camera = camera ?? ImagePicker();

  /// The device can take a photo (Android and iOS).
  final bool hasCamera;
  final ImagePicker _camera;

  /// What "Upload file" offers.
  static const fileExtensions = [
    'pdf',
    'doc',
    'docx',
    'ppt',
    'pptx',
    'txt',
    'jpg',
    'jpeg',
    'png',
  ];

  @override
  Future<PickedNote?> takePhoto() async {
    if (!hasCamera) return _pick(FileType.image);
    final photo = await _camera.pickImage(source: ImageSource.camera);
    if (photo == null) return null;
    return PickedNote(
      name: photoName(DateTime.now(), photo.name),
      sizeBytes: await photo.length(),
      path: photo.path,
    );
  }

  /// A photo's name as a phone's camera app gives it, from when it was taken
  /// (`IMG_20261208_125830.jpg`), like the design's `IMG_2042.jpg`.
  /// image_picker returns a temporary file with a random name
  /// (`83ad8b72-5db4-….jpg`), which means nothing in the uploads list; its
  /// extension is kept.
  static String photoName(DateTime takenAt, String fileName) {
    String two(int value) => value.toString().padLeft(2, '0');
    final dot = fileName.lastIndexOf('.');
    final extension = dot <= 0 ? '.jpg' : fileName.substring(dot).toLowerCase();
    final date = '${takenAt.year}${two(takenAt.month)}${two(takenAt.day)}';
    final time =
        '${two(takenAt.hour)}${two(takenAt.minute)}${two(takenAt.second)}';
    return 'IMG_${date}_$time$extension';
  }

  /// The gallery on a phone; elsewhere the file chooser, for images.
  @override
  Future<PickedNote?> choosePhoto() async {
    if (!hasCamera) return _pick(FileType.image);
    final photo = await _camera.pickImage(source: ImageSource.gallery);
    if (photo == null) return null;
    return PickedNote(
      name: photo.name,
      sizeBytes: await photo.length(),
      path: photo.path,
    );
  }

  @override
  Future<PickedNote?> chooseFile() =>
      _pick(FileType.custom, extensions: fileExtensions);

  Future<PickedNote?> _pick(FileType type, {List<String>? extensions}) async {
    final file = await FilePicker.pickFile(
      type: type,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    return PickedNote(
      name: file.name,
      sizeBytes: file.lengthSync() ?? await file.length() ?? 0,
      path: file.path,
    );
  }
}

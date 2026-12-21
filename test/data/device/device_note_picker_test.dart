import 'package:classmeet/data/device/device_note_picker.dart';
import 'package:classmeet/data/device/note_picker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeviceNotePicker.photoName', () {
    test('names a photo by when it was taken, as a camera app does', () {
      expect(
        DeviceNotePicker.photoName(
          DateTime(2026, 12, 8, 12, 58, 30),
          '83ad8b72-5db4-4088-94f5-482585adff334894614132253590358.jpg',
        ),
        'IMG_20261208_125830.jpg',
      );
    });

    test('pads single digits', () {
      expect(
        DeviceNotePicker.photoName(DateTime(2027, 1, 2, 3, 4, 5), 'a.jpg'),
        'IMG_20270102_030405.jpg',
      );
    });

    test('keeps the extension, lower-cased', () {
      final at = DateTime(2026, 12, 8, 9);
      expect(
        DeviceNotePicker.photoName(at, 'scan.HEIC'),
        'IMG_20261208_090000.heic',
      );
      expect(
        DeviceNotePicker.photoName(at, 'x.tmp.png'),
        'IMG_20261208_090000.png',
      );
    });

    test('falls back to .jpg without an extension', () {
      final at = DateTime(2026, 12, 8, 9);
      expect(DeviceNotePicker.photoName(at, 'photo'), endsWith('.jpg'));
      expect(DeviceNotePicker.photoName(at, '.hidden'), endsWith('.jpg'));
    });
  });

  group('SampleNotePicker', () {
    test('photos from the camera and the gallery show the sample', () async {
      final picker = SampleNotePicker();
      final taken = await picker.takePhoto();
      final chosen = await picker.choosePhoto();
      expect(taken!.name, 'IMG_2042.jpg');
      expect(chosen!.name, 'IMG_2043.jpg');
      expect(taken.path, SampleNotePicker.samplePhotoPath);
      expect(chosen.path, SampleNotePicker.samplePhotoPath);
      expect((await picker.chooseFile())!.path, isNull);
    });
  });
}

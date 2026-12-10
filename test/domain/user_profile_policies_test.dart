import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/domain/user_profile/policies.dart';

const _photo =
    'gs://wpa-be-app-dev.appspot.com/users/abc123/profile_photo/image.jpg';
const _thumb =
    'gs://wpa-be-app-dev.appspot.com/users/abc123/profile_photo/thumbs/image_200x200.jpg';

void main() {
  group('profileThumbnailLocation', () {
    test('points at the resize extension thumbnail', () {
      expect(profileThumbnailLocation(_photo), _thumb);
    });
  });

  group('profilePhotoLocationForThumbnail', () {
    test('a gs:// thumbnail -> the full-size photo', () {
      expect(profilePhotoLocationForThumbnail(_thumb), _photo);
    });

    test('undoes profileThumbnailLocation for every image type', () {
      for (final ext in ['.jpg', '.jpeg', '.png', '.heic', '.webp']) {
        final photo = 'gs://bucket/users/u1/profile_photo/image$ext';
        expect(
          profilePhotoLocationForThumbnail(profileThumbnailLocation(photo)),
          photo,
        );
      }
    });

    test('a Storage download URL -> the full-size photo', () {
      const url = 'https://firebasestorage.googleapis.com/v0/b/'
          'wpa-be-app-dev.appspot.com/o/'
          'users%2Fabc123%2Fprofile_photo%2Fthumbs%2Fimage_200x200.jpg'
          '?alt=media&token=6c1f0e2a-1111-2222-3333-444455556666';
      expect(profilePhotoLocationForThumbnail(url), _photo);
    });

    test('an emulator download URL -> the full-size photo', () {
      const url = 'http://10.0.2.2:9199/v0/b/demo-bucket/o/'
          'users%2Fu1%2Fprofile_photo%2Fthumbs%2Fimage_200x200.png?alt=media';
      expect(
        profilePhotoLocationForThumbnail(url),
        'gs://demo-bucket/users/u1/profile_photo/image.png',
      );
    });

    test('anything that is not a profile photo thumbnail -> null', () {
      for (final input in [
        '',
        'not a url',
        _photo, // already the full-size photo
        'gs://bucket/users/u1/profile_photo/thumbs/other_200x200.jpg',
        'gs://bucket/users/u1/profile_photo/thumbs/image_400x400.jpg',
        'gs://bucket/media/thumbs/image_200x200.jpg',
        'gs://bucket/users/u1/x/profile_photo/thumbs/image_200x200.jpg',
        // A legacy forum author_image_url: the full photo's download URL.
        'https://firebasestorage.googleapis.com/v0/b/bucket/o/'
            'users%2Fu1%2Fprofile_photo%2Fimage.jpg?alt=media&token=t',
        'https://example.com/users/u1/profile_photo/thumbs/image_200x200.jpg',
        'https://lh3.googleusercontent.com/a/photo=s96-c',
      ]) {
        expect(profilePhotoLocationForThumbnail(input), isNull, reason: input);
      }
    });
  });
}

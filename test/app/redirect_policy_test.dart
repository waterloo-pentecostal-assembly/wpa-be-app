import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/app/router/redirect_policy.dart';
import 'package:wpa_app/application/authentication/authentication_cubit.dart';

void main() {
  late RedirectPolicy policy;

  setUp(() => policy = RedirectPolicy());

  String? redirect(AuthStatus status, String location, {bool admin = false}) =>
      policy.redirect(status: status, isAdmin: admin, location: location);

  group('unknown', () {
    test('stays on splash', () {
      expect(redirect(AuthStatus.unknown, '/splash'), isNull);
    });

    test('sends other locations to splash and remembers them', () {
      expect(redirect(AuthStatus.unknown, '/engage/series/s1'), '/splash');
      expect(policy.pending, '/engage/series/s1');
    });

    test('does not remember auth routes', () {
      redirect(AuthStatus.unknown, '/sign-in');
      expect(policy.pending, isNull);
    });
  });

  group('unauthenticated', () {
    test('sign-in is allowed', () {
      expect(redirect(AuthStatus.unauthenticated, '/sign-in'), isNull);
    });

    test('everything else goes to sign-in', () {
      expect(redirect(AuthStatus.unauthenticated, '/splash'), '/sign-in');
      expect(redirect(AuthStatus.unauthenticated, '/profile'), '/sign-in');
      expect(redirect(AuthStatus.unauthenticated, '/pending'), '/sign-in');
      expect(redirect(AuthStatus.unauthenticated, '/change-email'), '/sign-in');
    });
  });

  group('signed in, not in the app yet', () {
    const waiting = [
      AuthStatus.needsProfile,
      AuthStatus.awaitingApproval,
      AuthStatus.notApproved,
    ];

    test('the pending screen and change email are allowed', () {
      for (final status in waiting) {
        expect(redirect(status, '/pending'), isNull);
        expect(redirect(status, '/change-email'), isNull);
      }
    });

    test('everything else goes to the pending screen', () {
      for (final status in waiting) {
        expect(redirect(status, '/sign-in'), '/pending');
        expect(redirect(status, '/splash'), '/pending');
        expect(redirect(status, '/engage'), '/pending');
        expect(redirect(status, '/admin'), '/pending');
      }
    });

    test('approval opens the app, or the link they opened while waiting', () {
      expect(redirect(AuthStatus.awaitingApproval, '/pending'), isNull);
      expect(redirect(AuthStatus.authenticated, '/pending'), '/engage');

      redirect(AuthStatus.awaitingApproval, '/community/groups/g1');
      expect(redirect(AuthStatus.authenticated, '/pending'),
          '/community/groups/g1');
    });

    test('signing out from the pending screen goes to sign-in', () {
      redirect(AuthStatus.awaitingApproval, '/pending');
      expect(redirect(AuthStatus.unauthenticated, '/pending'), '/sign-in');
    });
  });

  group('authenticated', () {
    test('splash and auth routes go to engage', () {
      expect(redirect(AuthStatus.authenticated, '/splash'), '/engage');
      expect(redirect(AuthStatus.authenticated, '/sign-in'), '/engage');
    });

    test('app routes are allowed', () {
      expect(redirect(AuthStatus.authenticated, '/profile'), isNull);
      expect(
        redirect(AuthStatus.authenticated, '/engage/forums/f/threads/t'),
        isNull,
      );
    });

    test('admin routes require an admin', () {
      expect(
        redirect(AuthStatus.authenticated, '/admin/user-verification'),
        '/engage',
      );
      expect(redirect(AuthStatus.authenticated, '/admin'), '/engage');
      expect(
        redirect(
          AuthStatus.authenticated,
          '/admin/user-verification',
          admin: true,
        ),
        isNull,
      );
    });

    test('/administrator is not an admin route', () {
      expect(redirect(AuthStatus.authenticated, '/administrator'), isNull);
    });

    test('a pending deep link is restored once, after sign-in', () {
      redirect(AuthStatus.unknown, '/engage/testimonies?tab=mine');
      expect(
        redirect(AuthStatus.authenticated, '/splash'),
        '/engage/testimonies?tab=mine',
      );
      expect(policy.pending, isNull);
      expect(redirect(AuthStatus.authenticated, '/sign-in'), '/engage');
    });

    test('pending admin deep links fall back to engage for non-admins', () {
      redirect(AuthStatus.unknown, '/admin/testimony-approval');
      expect(redirect(AuthStatus.authenticated, '/splash'), '/engage');
    });

    test('a link opened while signed out is restored after sign-in', () {
      redirect(AuthStatus.unauthenticated, '/engage/series/s2');
      expect(
          redirect(AuthStatus.authenticated, '/sign-in'), '/engage/series/s2');
    });

    test('signing out does not remember the current page', () {
      expect(redirect(AuthStatus.authenticated, '/profile'), isNull);
      expect(redirect(AuthStatus.unauthenticated, '/profile'), '/sign-in');
      expect(policy.pending, isNull);
      expect(redirect(AuthStatus.unauthenticated, '/sign-in'), isNull);
      expect(redirect(AuthStatus.authenticated, '/sign-in'), '/engage');
    });

    test('a link opened after signing out is still restored', () {
      redirect(AuthStatus.authenticated, '/profile');
      redirect(AuthStatus.unauthenticated, '/profile');
      redirect(AuthStatus.unauthenticated, '/sign-in');
      redirect(AuthStatus.unauthenticated, '/engage/series/s3');
      expect(
          redirect(AuthStatus.authenticated, '/sign-in'), '/engage/series/s3');
    });
  });
}

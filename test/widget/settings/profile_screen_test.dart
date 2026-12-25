import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/app.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/common/user_avatar.dart';
import 'package:yumdoor/features/settings/profile_screen.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';
import 'package:yumdoor/platform/image_picker/image_picker_service.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_image_picker_service.dart';
import '../../fakes/fake_image_processor.dart';
import '../../fakes/fake_user_picture_repository.dart';
import '../../fixtures/images.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeUserPictureRepository pictures;
  late FakeImagePickerService picker;
  late FakeImageProcessor processor;
  late FakeConnectivityService connectivity;

  setUpAll(loadBundledFonts);

  setUp(() {
    pictures = FakeUserPictureRepository();
    picker = FakeImagePickerService();
    processor = FakeImageProcessor();
    connectivity = FakeConnectivityService();
  });

  PickedImage photo({int width = 640, int height = 360}) => PickedImage(
    name: 'ich.png',
    bytes: testPng(width: width, height: height),
    mimeType: 'image/png',
  );

  Future<void> pumpProfile(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phoneSize;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: appOverrides(
          tokenStore: loggedInTokenStore(),
          users: FakeUserRepository(const [
            UserRef(id: 1, name: 'Anna Beispiel', username: 'anna'),
          ]),
          userPictures: pictures,
          imagePicker: picker,
          imageProcessor: processor,
          connectivity: connectivity,
        ),
        child: const YumdoorApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
  }

  /// Decoding an image takes real time.
  Future<void> settleImage(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  bool shown(WidgetTester tester) => tester
      .widgetList<Image>(
        find.descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Image),
        ),
      )
      .isNotEmpty;

  testWidgets('shows the initials without a picture', (tester) async {
    await pumpProfile(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('AB'), findsOneWidget);
    expect(find.text('Foto ändern'), findsOneWidget);
    expect(find.text('Foto entfernen'), findsNothing);
  });

  testWidgets('a photo is cropped to a square and becomes the picture', (
    tester,
  ) async {
    await pumpProfile(tester);
    picker.nextPick = photo();

    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);
    expect(find.text('Zuschneiden'), findsOneWidget);
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();

    final call = processor.calls.single;
    expect(call.maxSide, 512);
    // The middle of a 16:9 photo, as high as it is.
    expect(call.crop!.left, closeTo((1 - 9 / 16) / 2, 0.001));
    expect(call.crop!.width, closeTo(9 / 16, 0.001));
    expect(call.crop!.height, closeTo(1, 0.001));
    expect(pictures.uploads.single.fileName, 'avatar.png');
    expect(shown(tester), isTrue);
    expect(find.text('Foto entfernen'), findsOneWidget);
  });

  testWidgets('moving and zooming choose another part', (tester) async {
    await pumpProfile(tester);
    picker.nextPick = photo();
    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);

    await tester.drag(find.byType(InteractiveViewer), const Offset(500, 0));
    await tester.pumpAndSettle();
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();

    final crop = processor.calls.single.crop!;
    // Moved to the left edge, then zoomed around the middle of that.
    expect(crop.center.dx, closeTo(9 / 32, 0.01));
    expect(crop.height, closeTo(0.5, 0.001));
  });

  testWidgets('cancelling the crop changes nothing', (tester) async {
    await pumpProfile(tester);
    picker.nextPick = photo();
    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(pictures.uploads, isEmpty);
  });

  testWidgets('asks for camera or library where there is a camera', (
    tester,
  ) async {
    picker.canUseCamera = true;
    await pumpProfile(tester);

    await tester.tap(find.text('Foto ändern'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Foto aufnehmen'));
    await tester.pumpAndSettle();

    expect(picker.picks, ['camera']);
  });

  testWidgets('a failed upload keeps the old picture and says so', (
    tester,
  ) async {
    pictures.stored[1] = Uri.parse('https://example.com/old.png');
    await pumpProfile(tester);
    pictures.failure = const ServerFailure(statusCode: 413);
    picker.nextPick = photo();

    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nicht gespeichert.'), findsOneWidget);
    expect(shown(tester), isTrue);
    expect(pictures.stored[1], Uri.parse('https://example.com/old.png'));
  });

  testWidgets('leaving while the picture is sent still shows the new one', (
    tester,
  ) async {
    await pumpProfile(tester);
    final sent = Completer<void>();
    pictures.gate = sent.future;
    picker.nextPick = photo();
    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);
    await tester.tap(find.text('Übernehmen'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byTooltip('Zurück'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ProfileScreen), findsNothing);

    sent.complete();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byTooltip('Profil'),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a photo that cannot be cut is no endless spinner', (
    tester,
  ) async {
    await pumpProfile(tester);
    processor.fails = true;
    picker.nextPick = photo();
    await tester.tap(find.text('Foto ändern'));
    await settleImage(tester);
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nicht gespeichert.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('guests are told that they cannot have a picture', (
    tester,
  ) async {
    pictures.guest = true;
    await pumpProfile(tester);

    expect(find.textContaining('Als Gast'), findsOneWidget);
    await tester.tap(find.text('Foto ändern'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(picker.picks, isEmpty);
  });

  for (final size in const [Size(844, 280), Size(400, 700), Size(393, 852)]) {
    testWidgets('the crop starts in the middle at $size', (tester) async {
      await pumpProfile(tester);
      picker.nextPick = photo(width: 2048, height: 1365);
      await tester.tap(find.text('Foto ändern'));
      await settleImage(tester);
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(processor.calls.single.crop!.center.dx, closeTo(0.5, 0.001));
    });
  }

  testWidgets('removing brings the initials back', (tester) async {
    pictures.stored[1] = Uri.parse('https://example.com/old.png');
    await pumpProfile(tester);

    await tester.tap(find.text('Foto entfernen'));
    await tester.pumpAndSettle();

    expect(shown(tester), isFalse);
    expect(find.text('AB'), findsOneWidget);
  });

  testWidgets('nothing can be changed offline', (tester) async {
    await pumpProfile(tester);
    connectivity.isOnline = false;
    await tester.pumpAndSettle();

    await tester.tap(find.text('Foto ändern'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(picker.picks, isEmpty);
  });

  testWidgets('settings and profile do not pile up', (tester) async {
    await pumpProfile(tester);
    await tester.tap(find.text('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Einstellungen'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(ProfileScreen, skipOffstage: false), findsOneWidget);
  });

  test('initials', () {
    expect(initialsOf('Anna Beispiel'), 'AB');
    expect(initialsOf('anna'), 'A');
    expect(initialsOf('  Anna Maria  von Beispiel '), 'AB');
    expect(initialsOf(''), '');
  });

  group('goldens', skip: goldenSkip, () {
    for (final brightness in Brightness.values) {
      testWidgets('in ${brightness.name}', tags: goldenTags, (tester) async {
        await pumpProfile(tester, brightness: brightness);
        await expectLater(
          find.byType(ProfileScreen),
          matchesGoldenFile('../goldens/profile_${brightness.name}.png'),
        );
        picker.nextPick = photo();
        await tester.tap(find.text('Foto ändern'));
        await settleImage(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/crop_${brightness.name}.png'),
        );
      });
    }
  });
}

import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  var edits = 0;
  setUp(() => edits = 0);

  final avatar = find.byKey(ProfileAvatarHeader.avatarWidgetKey);
  final edit = find.byKey(ProfileAvatarHeader.editButtonKey);

  Future<void> pump(
    WidgetTester tester, {
    String? avatarKey,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => pumpApp(
    tester,
    locale: locale,
    textScale: textScale,
    home: Scaffold(
      body: Center(
        child: ProfileAvatarHeader(avatarKey: avatarKey, onEdit: () => edits++),
      ),
    ),
  );

  testWidgets('draws the avatar at 96', (tester) async {
    await pump(tester, avatarKey: 'preset:01');

    expect(tester.getSize(avatar), const Size.square(96));
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).avatarKey,
      'preset:01',
    );
  });

  testWidgets('the edit button is at least 48 wide and tall', (tester) async {
    await pump(tester);

    final size = tester.getSize(edit);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('the edit button asks to edit', (tester) async {
    await pump(tester);

    await tester.tap(edit);

    expect(edits, 1);
  });

  testWidgets('so does the picture', (tester) async {
    await pump(tester);

    await tester.tap(avatar);

    expect(edits, 1);
  });

  testWidgets('the button sits on the end side of the picture', (tester) async {
    await pump(tester);
    expect(tester.getCenter(edit).dx, greaterThan(tester.getCenter(avatar).dx));

    await pump(tester, locale: const Locale('ar'));
    expect(tester.getCenter(edit).dx, lessThan(tester.getCenter(avatar).dx));
  });

  testWidgets('has no overflow with big text', (tester) async {
    await pump(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
  });
}

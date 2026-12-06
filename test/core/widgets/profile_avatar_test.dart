import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/widgets/avatar_presets.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:evolo/core/widgets/profile_avatar_placeholder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(const Locale('en')),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  group('AvatarPresets', () {
    test('a key points to its file', () {
      expect(
        AvatarPresets.assetOf('preset:01'),
        'assets/avatars/avatar_01.svg',
      );
    });

    test('no key, or one that is not ours, has no file', () {
      expect(AvatarPresets.assetOf(null), isNull);
      expect(AvatarPresets.assetOf('preset:99'), isNull);
      expect(AvatarPresets.assetOf('file:/x.png'), isNull);
    });

    test('there are 12, each with its own file', () {
      expect(AvatarPresets.keys, hasLength(12));
      expect(AvatarPresets.keys.toSet(), hasLength(12));
      expect(
        AvatarPresets.keys.map(AvatarPresets.assetOf).toSet(),
        hasLength(12),
      );
    });

    test('every key has its file in the app', () async {
      for (final key in AvatarPresets.keys) {
        final asset = AvatarPresets.assetOf(key)!;

        final data = await rootBundle.loadString(asset);

        expect(data, startsWith('<svg'), reason: key);
      }
    });
  });

  group('ProfileAvatar', () {
    testWidgets('draws the chosen SVG in a circle of its size', (tester) async {
      await pump(tester, const ProfileAvatar(avatarKey: 'preset:01', size: 96));
      await tester.pump();

      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(ClipOval), findsOneWidget);
      expect(tester.getSize(find.byType(ProfileAvatar)), const Size.square(96));
      expect(tester.takeException(), isNull);
    });

    testWidgets('without a key it is the person icon', (tester) async {
      await pump(tester, const ProfileAvatar(size: 96));

      expect(find.byType(ProfileAvatarPlaceholder), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing);
    });

    testWidgets('an unknown key is the person icon too', (tester) async {
      await pump(tester, const ProfileAvatar(avatarKey: 'preset:99'));

      expect(find.byType(ProfileAvatarPlaceholder), findsOneWidget);
    });

    testWidgets('is hidden from screen readers', (tester) async {
      await pump(tester, const ProfileAvatar(avatarKey: 'preset:01'));
      await tester.pump();

      expect(find.byType(ExcludeSemantics), findsWidgets);
    });
  });
}

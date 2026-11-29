import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/theme/theme_mode_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('starts light', () {
    expect(ThemeModeCubit().state, ThemeMode.light);
  });

  blocTest<ThemeModeCubit, ThemeMode>(
    'setMode emits the new mode',
    build: ThemeModeCubit.new,
    act: (cubit) => cubit.setMode(ThemeMode.dark),
    expect: () => [ThemeMode.dark],
  );

  blocTest<ThemeModeCubit, ThemeMode>(
    'setMode with the same mode emits nothing',
    build: ThemeModeCubit.new,
    act: (cubit) => cubit.setMode(ThemeMode.light),
    expect: () => <ThemeMode>[],
  );

  blocTest<ThemeModeCubit, ThemeMode>(
    'toggle goes to dark and back',
    build: ThemeModeCubit.new,
    act: (cubit) => cubit
      ..toggle()
      ..toggle(),
    expect: () => [ThemeMode.dark, ThemeMode.light],
  );
}

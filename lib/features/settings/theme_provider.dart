import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

final themeProvider =
    NotifierProvider<ThemeSetting, ThemeMode>(ThemeSetting.new);

class ThemeSetting extends Notifier<ThemeMode> {
  Future<File> get _file async =>
      File('${(await getApplicationDocumentsDirectory()).path}/theme.txt');

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final f = await _file;
    if (!await f.exists()) return;
    final name = await f.readAsString();
    state = ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await (await _file).writeAsString(mode.name);
  }
}

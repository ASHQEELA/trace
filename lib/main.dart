import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router.dart';
import 'features/settings/theme_provider.dart';
import 'app/theme/app_theme.dart';

void main() => runApp(const ProviderScope(child: TraceApp()));

class TraceApp extends ConsumerWidget {
  const TraceApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
      title: 'TRACE', theme: traceTheme(Brightness.light),
      darkTheme: traceTheme(Brightness.dark),
      themeMode: ref.watch(themeProvider), routerConfig: router);
}

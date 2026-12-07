import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets.dart';
import '../data/providers.dart';
import 'home_shell.dart';
import 'welcome.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(authStateProvider);
    return a.when(
      data: (u) => u == null ? const WelcomeScreen() : const HomeShell(),
      loading: () => const Scaffold(body: Loading()),
      error: (e, _) => Scaffold(
        body: ErrorBox(
          message: e.toString(),
          onRetry: () => ref.invalidate(authStateProvider),
        ),
      ),
    );
  }
}

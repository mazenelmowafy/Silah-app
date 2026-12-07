import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;

  Future<void> _guest() async {
    final tr = ref.read(trProvider);
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).guest();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${tr('login_error')} (${e.code})')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1630), Color(0xFF1B2F5E), Color(0xFF0A1630)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.nightlight_round, size: 56, color: AppColors.gold),
                const SizedBox(height: 12),
                const Icon(Icons.mosque_rounded, size: 110, color: AppColors.cream),
                const SizedBox(height: 24),
                Text(tr('app_name'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.cream)),
                const SizedBox(height: 8),
                Text(tr('tagline'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: AppColors.mist)),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _guest,
                    child: _busy
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(tr('get_started')),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => const AuthSheet(register: false),
                          ),
                  child: Text(tr('sign_in'),
                      style: const TextStyle(color: AppColors.gold, fontSize: 18)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthSheet extends ConsumerStatefulWidget {
  final bool register;
  const AuthSheet({super.key, required this.register});
  @override
  ConsumerState<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends ConsumerState<AuthSheet> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _register = widget.register;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _forgot() async {
    final tr = ref.read(trProvider);
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() {
        _error = tr('enter_email_first');
        _info = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepoProvider).resetPassword(email);
      if (mounted) setState(() => _info = tr('reset_sent').replaceAll('{e}', email));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = '${tr('reset_error')} (${e.code})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final tr = ref.read(trProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(authRepoProvider);
      if (_register) {
        await repo.register(_email.text, _pass.text);
      } else {
        await repo.signIn(_email.text, _pass.text);
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = '${tr('login_error')} (${e.code})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_register ? tr('sign_up') : tr('sign_in'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
                labelText: tr('email'), border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: InputDecoration(
                labelText: tr('password'), border: const OutlineInputBorder()),
          ),
          if (!_register)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy ? null : _forgot,
                child: Text(tr('forgot_password')),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!, style: const TextStyle(color: AppColors.bad)),
          ],
          if (_info != null) ...[
            const SizedBox(height: 4),
            Text(_info!, style: const TextStyle(color: AppColors.ok)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : _submit,
            child: Text(_register ? tr('sign_up') : tr('sign_in')),
          ),
          TextButton(
            onPressed: _busy ? null : () => setState(() => _register = !_register),
            child: Text(_register ? tr('have_account') : tr('no_account')),
          ),
        ],
      ),
    );
  }
}

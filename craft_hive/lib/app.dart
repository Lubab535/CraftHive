import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'theme/app_theme.dart';

class CraftHiveApp extends StatefulWidget {
  const CraftHiveApp({super.key, this.restoreSession = true});

  final bool restoreSession;

  @override
  State<CraftHiveApp> createState() => _CraftHiveAppState();
}

class _CraftHiveAppState extends State<CraftHiveApp> {
  final CraftHiveApi _api = CraftHiveApi();
  Map<String, dynamic>? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (!widget.restoreSession) {
      setState(() => _loading = false);
      return;
    }

    try {
      final token = await _api.readStoredToken();
      if (token != null && token.isNotEmpty) {
        await _api.saveToken(token);
        final response = await _api.me();
        _user = _asMap(response['data']);
      }
    } on Object {
      await _api.clearToken();
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _onAuthenticated(String token, Map<String, dynamic> user) async {
    await _api.saveToken(token);
    if (mounted) {
      setState(() => _user = user);
    }
  }

  Future<void> _onLogout() async {
    try {
      await _api.logout();
    } on Object {
      // Clearing local credentials still signs the user out if the server is offline.
    }
    await _api.clearToken();
    if (mounted) {
      setState(() => _user = null);
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    return <String, dynamic>{};
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CraftHive',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: _loading
          ? const _LoadingScreen()
          : _user == null
          ? AuthScreen(api: _api, onAuthenticated: _onAuthenticated)
          : HomeScreen(api: _api, user: _user!, onLogout: _onLogout),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

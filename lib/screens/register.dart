import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'tasks.dart';

class RegisterScreen extends StatefulWidget {
  static const routeName = '/register';
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtl = TextEditingController();
  final _passwordCtl = TextEditingController();
  final _confirmCtl = TextEditingController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _loading = false;
  bool _obscure = true;

  // per-field errors
  String? _usernameError;
  String? _passwordError;
  String? _confirmError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _usernameCtl.addListener(() {
      if (_usernameError != null && _usernameCtl.text.isNotEmpty) setState(() => _usernameError = null);
      if (_generalError != null) setState(() => _generalError = null);
    });
    _passwordCtl.addListener(() {
      if (_passwordError != null && _passwordCtl.text.isNotEmpty) setState(() => _passwordError = null);
      if (_generalError != null) setState(() => _generalError = null);
    });
    _confirmCtl.addListener(() {
      if (_confirmError != null && _confirmCtl.text.isNotEmpty) setState(() => _confirmError = null);
      if (_generalError != null) setState(() => _generalError = null);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clearAllErrors();
  }

  void _clearAllErrors() {
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _confirmError = null;
      _generalError = null;
    });
  }

  @override
  void dispose() {
    _usernameCtl.dispose();
    _passwordCtl.dispose();
    _confirmCtl.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool error = false}) {
    final snack = SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.redAccent : Colors.green,
      behavior: SnackBarBehavior.floating,
    );
    ScaffoldMessenger.of(context).showSnackBar(snack);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _confirmError = null;
      _generalError = null;
    });

    final username = _usernameCtl.text.trim();
    final password = _passwordCtl.text;
    final confirm = _confirmCtl.text;

    bool valid = true;
    if (username.isEmpty) {
      setState(() => _usernameError = 'Please enter a username.');
      valid = false;
    } else if (username.length < 3) {
      setState(() => _usernameError = 'Username must be at least 3 characters.');
      valid = false;
    }
    if (password.isEmpty) {
      setState(() => _passwordError = 'Please provide a password.');
      valid = false;
    } else if (password.length < 6) {
      setState(() => _passwordError = 'Use at least 6 characters.');
      valid = false;
    }
    if (confirm.isEmpty) {
      setState(() => _confirmError = 'Please confirm your password.');
      valid = false;
    } else if (confirm != password) {
      setState(() => _confirmError = 'Passwords do not match.');
      valid = false;
    }
    if (!valid) return;

    setState(() => _loading = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    try {
      final res = await auth.register(username, password);
      setState(() => _loading = false);
      if (res['ok'] == true) {
        if (auth.isLoggedIn) {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TasksScreen()));
        } else {
          if (!mounted) return;
          Navigator.of(context).pop();
          _showSnack('Account created successfully. Please sign in.');
        }
      } else {
        final message = (res['message']?.toString() ?? 'Registration failed. Please try again.');
        setState(() => _generalError = message);
        _showSnack(message, error: true);
      }
    } on Exception catch (e) {
      setState(() => _loading = false);
      final msg = 'Unable to reach server. ${e.toString()}';
      setState(() => _generalError = msg);
      _showSnack(msg, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final cardWidth = width > 700 ? 540.0 : width * 0.92;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: SizedBox(
            width: cardWidth,
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 24.0),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: const [
                    CircleAvatar(backgroundColor: Colors.indigo, child: Icon(Icons.app_registration, color: Colors.white)),
                    SizedBox(width: 12),
                    Text('Create Account', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 14),
                  const Text('Register to manage your tasks securely', style: TextStyle(fontSize: 15)),
                  const SizedBox(height: 16),
                  if (_generalError != null) ...[
                    Row(children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_generalError!, style: const TextStyle(color: Colors.redAccent))),
                    ]),
                    const SizedBox(height: 12),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(children: [
                      TextFormField(
                        controller: _usernameCtl,
                        focusNode: _usernameFocus,
                        decoration: InputDecoration(
                          labelText: 'Choose username',
                          prefixIcon: const Icon(Icons.person_outline),
                          errorText: _usernameError,
                        ),
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtl,
                        focusNode: _passwordFocus,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                          ),
                          errorText: _passwordError,
                        ),
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmCtl,
                        focusNode: _confirmFocus,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: const Icon(Icons.lock),
                          errorText: _confirmError,
                        ),
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(), // submit on Enter
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: _loading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create account'),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Already have an account?'),
                    TextButton(onPressed: () {
                      _clearAllErrors();
                      Navigator.of(context).pop();
                    }, child: const Text('Sign in')),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

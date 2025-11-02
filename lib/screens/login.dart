import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'register.dart';
import 'tasks.dart';

class LoginScreen extends StatefulWidget {
  static const routeName = '/login';
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtl = TextEditingController();
  final _passwordCtl = TextEditingController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _loading = false;
  bool _obscure = true;

  // Per-field error messages
  String? _usernameError;
  String? _passwordError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    // Clear errors when user types in each field
    _usernameCtl.addListener(() {
      if (_usernameError != null && _usernameCtl.text.isNotEmpty) {
        setState(() => _usernameError = null);
      }
      if (_generalError != null) setState(() => _generalError = null);
    });
    _passwordCtl.addListener(() {
      if (_passwordError != null && _passwordCtl.text.isNotEmpty) {
        setState(() => _passwordError = null);
      }
      if (_generalError != null) setState(() => _generalError = null);
    });
  }

  // Ensure errors are cleared when screen is re-entered / route changes
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clearAllErrors();
  }

  void _clearAllErrors() {
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _generalError = null;
    });
  }

  @override
  void dispose() {
    _usernameCtl.dispose();
    _passwordCtl.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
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
      _generalError = null;
    });

    final username = _usernameCtl.text.trim();
    final password = _passwordCtl.text;

    // quick local validation
    bool valid = true;
    if (username.isEmpty) {
      setState(() => _usernameError = 'Please enter your username.');
      valid = false;
    } else if (username.length < 3) {
      setState(() => _usernameError = 'Username must be at least 3 characters.');
      valid = false;
    }
    if (password.isEmpty) {
      setState(() => _passwordError = 'Please enter your password.');
      valid = false;
    } else if (password.length < 6) {
      setState(() => _passwordError = 'Password must be at least 6 characters.');
      valid = false;
    }
    if (!valid) return;

    setState(() => _loading = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    try {
      final res = await auth.login(username, password);
      setState(() => _loading = false);
      if (res['ok'] == true) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TasksScreen()));
      } else {
        final message = (res['message']?.toString() ?? 'Login failed. Please verify credentials.');
        // If backend returns field-specific info, you could parse it here.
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
        title: const Text('Welcome Back'),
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
                    CircleAvatar(backgroundColor: Colors.indigo, child: Icon(Icons.task_alt, color: Colors.white)),
                    SizedBox(width: 12),
                    Text('Task Manager', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 16),
                  const Text('Sign in to your account', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 18),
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
                          labelText: 'Username',
                          prefixIcon: const Icon(Icons.person),
                          errorText: _usernameError,
                        ),
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) {
                          // Enter on username moves focus to password
                          _passwordFocus.requestFocus();
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtl,
                        focusNode: _passwordFocus,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                          ),
                          errorText: _passwordError,
                        ),
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(), // Enter submits from password field
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: _loading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sign in'),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('New here?'),
                    TextButton(
                      onPressed: () {
                        // clear errors before navigating away
                        _clearAllErrors();
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
                      },
                      child: const Text('Create account'),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  const Text('By signing in you agree to our Terms of Service and Privacy Policy.', style: TextStyle(fontSize: 12, color: Colors.black54), textAlign: TextAlign.center),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

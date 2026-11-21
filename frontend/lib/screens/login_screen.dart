import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stay_nest/theme/app_theme.dart';
import '../bloc/auth_bloc.dart';
import '../components/brand_logo.dart';
import 'admin_dashboard_screen.dart';
import 'dashboard_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regConfirmPasswordController = TextEditingController();
  bool _obscureText = true;
  bool _rememberMe = false;
  bool _agreeToTerms = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regConfirmPasswordController.dispose();
    super.dispose();
  }

  void _toggleObscureText() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  void _handleLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    context.read<AuthBloc>().add(
      LoginRequested(
        identifier: _emailController.text.trim(),
        password: _passwordController.text,
        role: 'user',
        rememberMe: _rememberMe,
      ),
    );
  }

  void _handleRegister() {
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must agree to Terms & Conditions to register.')),
      );
      return;
    }
    if (_registerFormKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        RegisterRequested(
          email: _regEmailController.text.trim(),
          password: _regPasswordController.text,
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          rememberMe: _rememberMe,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0F0F11),
                Color(0xFF1A1A1A),
              ],
            ),
          ),
          child: BlocConsumer<AuthBloc, AuthState>(
            listener: (context, state) {
              if (state is AuthAuthenticated) {
                if (state.isAdmin || state.isLandlord) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                  );
                } else {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const DashboardScreen()),
                  );
                }
              } else if (state is AuthError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message)),
                );
              }
            },
            builder: (context, state) {
              final isLoading = state is AuthLoading;

              return SafeArea(
                child: Column(
                  children: [
                    const BrandLogo(
                      isVertical: true,
                      fontSize: 32,
                      iconSize: 60,
                      showTagline: true,
                    ),
                    const SizedBox(height: 48),

                    const TabBar(
                      indicatorColor: Color(0xFF00BFFF),
                      labelColor: Color(0xFF00BFFF),
                      unselectedLabelColor: Colors.white70,
                      tabs: [
                        Tab(text: 'LOGIN'),
                        Tab(text: 'REGISTER'),
                      ],
                    ),
                    const SizedBox(height: 24),

                    Expanded(
                      child: TabBarView(
                        children: [
                          SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  _buildTextField(
                                    controller: _emailController,
                                    label: 'Email',
                                    icon: Icons.email,
                                    validator: (v) => v!.contains('@') ? null : 'Invalid email',
                                  ),
                                  const SizedBox(height: 16),
                                  _buildTextField(
                                    controller: _passwordController,
                                    label: 'Password',
                                    icon: Icons.lock,
                                    obscure: _obscureText,
                                    suffix: IconButton(
                                      icon: Icon(
                                        _obscureText ? Icons.visibility : Icons.visibility_off,
                                        color: Colors.white54,
                                      ),
                                      onPressed: _toggleObscureText,
                                    ),
                                    validator: (v) => v!.length < 6 ? 'Too short' : null,
                                   ),
                                   const SizedBox(height: 8),
                                   Row(
                                     children: [
                                       Checkbox(
                                         value: _rememberMe,
                                         onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                         activeColor: Color(0xFF00BFFF),
                                       ),
                                       const Text(
                                         'Remember me on this device',
                                         style: TextStyle(color: Colors.white70),
                                       ),
                                     ],
                                   ),
                                   const SizedBox(height: 8),
                                   Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                                        );
                                      },
                                      child: const Text(
                                        'Forgot Password?',
                                        style: TextStyle(color: Color(0xFF00BFFF)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                      _buildSubmitButton(isLoading, 'Sign In', _handleLogin),
                                ],
                              ),
                            ),
                          ),
                          SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: Form(
                              key: _registerFormKey,
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          controller: _firstNameController,
                                          label: 'First Name',
                                          icon: Icons.person,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildTextField(
                                          controller: _lastNameController,
                                          label: 'Last Name',
                                          icon: Icons.person_outline,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildTextField(
                                    controller: _regEmailController,
                                    label: 'Email',
                                    icon: Icons.email_outlined,
                                    validator: (v) => v!.contains('@') ? null : 'Invalid email',
                                  ),
                                  const SizedBox(height: 16),
                                  _buildTextField(
                                    controller: _regPasswordController,
                                    label: 'Password',
                                    icon: Icons.lock,
                                    obscure: true,
                                    validator: (v) => v == null || v.length < 8
                                        ? 'Use at least 8 characters'
                                        : null,
                                  ),
                                   const SizedBox(height: 16),
                                   _buildTextField(
                                     controller: _regConfirmPasswordController,
                                     label: 'Confirm Password',
                                     icon: Icons.lock_outline,
                                     obscure: true,
                                     validator: (v) {
                                       final confirm = v ?? '';
                                       if (confirm.isEmpty) return 'Required';
                                       if (confirm != _regPasswordController.text) return 'Passwords do not match';
                                       return null;
                                     },
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _agreeToTerms,
                                          onChanged: (v) => setState(() => _agreeToTerms = v ?? false),
                                          activeColor: Color(0xFF00BFFF),
                                        ),
                                        const Expanded(
                                          child: Text(
                                            'I agree to Terms & Conditions',
                                            style: TextStyle(color: Colors.white70, fontSize: 13),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _rememberMe,
                                          onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                          activeColor: Color(0xFF00BFFF),
                                        ),
                                        const Text(
                                          'Keep me signed in on this device',
                                          style: TextStyle(color: Colors.white70),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    _buildSubmitButton(isLoading, 'Create Account', _handleRegister),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: const Color(0xFF00BFFF)),
        suffixIcon: suffix,
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.white24),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF00BFFF)),
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
      ),
      validator: validator ?? (value) => value == null || value.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildSubmitButton(bool isLoading, String text, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00BFFF),
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 5,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              )
            : Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/utils/app_constants.dart';
import '../../core/widgets/common_widgets.dart';
import 'auth_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _doctorIdController = TextEditingController();
  final _deviceIdController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  UserRole _selectedRole = UserRole.patient;

  bool get _isAdminEmail =>
      _emailController.text.trim().toLowerCase() == AppConstants.adminEmail;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _doctorIdController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final auth = context.read<AuthController>();
    await auth.register(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      requestedRole: _selectedRole,
      doctorId: _doctorIdController.text,
      deviceId: _deviceIdController.text,
    );

    if (!mounted) {
      return;
    }
    final error = auth.errorMessage;
    if (error != null) {
      showAppSnackBar(context, error);
      return;
    }
    await showAppToast('Registration successful');
    if (!mounted) {
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: AppSectionCard(
                title: 'Registration',
                subtitle: 'Role-based onboarding with secure device and doctor linkage.',
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _firstNameController,
                              decoration: const InputDecoration(
                                labelText: 'First Name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (String? value) => (value == null || value.trim().isEmpty)
                                  ? 'First name is required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _lastNameController,
                              decoration: const InputDecoration(
                                labelText: 'Last Name',
                                prefixIcon: Icon(Icons.person_2_outlined),
                              ),
                              validator: (String? value) => (value == null || value.trim().isEmpty)
                                  ? 'Last name is required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (String? value) =>
                            (value == null || value.trim().isEmpty) ? 'Email is required' : null,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                  ),
                                ),
                              ),
                              validator: (String? value) =>
                                  (value == null || value.length < 6) ? 'Minimum 6 characters' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              decoration: InputDecoration(
                                labelText: 'Confirm Password',
                                prefixIcon: const Icon(Icons.lock_person_outlined),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                                  ),
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                  ),
                                ),
                              ),
                              validator: (String? value) {
                                if (value != _passwordController.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (!_isAdminEmail) ...<Widget>[
                        SegmentedButton<UserRole>(
                          segments: const <ButtonSegment<UserRole>>[
                            ButtonSegment<UserRole>(
                              value: UserRole.doctor,
                              label: Text('Doctor'),
                              icon: Icon(Icons.local_hospital_outlined),
                            ),
                            ButtonSegment<UserRole>(
                              value: UserRole.patient,
                              label: Text('User'),
                              icon: Icon(Icons.favorite_border_rounded),
                            ),
                          ],
                          selected: <UserRole>{_selectedRole},
                          onSelectionChanged: (Set<UserRole> values) {
                            setState(() => _selectedRole = values.first);
                          },
                        ),
                        const SizedBox(height: 16),
                        if (_selectedRole == UserRole.doctor)
                          TextFormField(
                            controller: _doctorIdController,
                            decoration: const InputDecoration(
                              labelText: 'Doctor ID',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            validator: (String? value) {
                              if (_selectedRole == UserRole.doctor &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Doctor ID is required';
                              }
                              return null;
                            },
                          ),
                        if (_selectedRole == UserRole.patient)
                          TextFormField(
                            controller: _deviceIdController,
                            decoration: const InputDecoration(
                              labelText: 'Device ID',
                              prefixIcon: Icon(Icons.developer_board_outlined),
                            ),
                            validator: (String? value) {
                              if (_selectedRole == UserRole.patient &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Device ID is required';
                              }
                              return null;
                            },
                          ),
                      ] else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: Theme.of(context).colorScheme.primaryContainer,
                          ),
                          child: Text(
                            'Admin email detected. This account will be created with Admin access automatically.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: auth.busy ? null : _submit,
                          icon: auth.busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.person_add_alt_rounded),
                          label: const Text('Create account'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

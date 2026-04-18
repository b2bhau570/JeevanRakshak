import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../auth/auth_controller.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _ageController;
  late final TextEditingController _emergencyController;
  String? _gender;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _ageController = TextEditingController(text: widget.user.age?.toString() ?? '');
    _emergencyController = TextEditingController(text: widget.user.emergencyContact ?? '');
    _gender = widget.user.gender;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _ageController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final auth = context.read<AuthController>();
    await auth.updateProfile(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      age: int.tryParse(_ageController.text),
      gender: _gender,
      emergencyContact: _emergencyController.text.trim().isEmpty
          ? null
          : _emergencyController.text.trim(),
    );
    if (!mounted) {
      return;
    }
    final error = auth.errorMessage;
    if (error != null) {
      showAppSnackBar(context, error);
      return;
    }
    showAppSnackBar(context, 'Profile updated');
  }

  Future<void> _changePassword() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final auth = context.read<AuthController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
              validator: (String? value) {
                if (value == null || value.length < 6) {
                  return 'Minimum 6 characters';
                }
                return null;
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      controller.dispose();
      return;
    }
    await auth.changePassword(controller.text.trim());
    controller.dispose();
    if (!mounted) {
      return;
    }
    final error = auth.errorMessage;
    showAppSnackBar(context, error ?? 'Password changed successfully');
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthController>().profile ?? widget.user;
    final healthRepository = context.read<HealthRepository>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSectionCard(
            title: 'Profile',
            subtitle: 'Manage personal details, emergency contact, password, and linked device information.',
            child: Row(
              children: <Widget>[
                UserBadge(name: currentUser.fullName),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(currentUser.fullName, style: Theme.of(context).textTheme.titleLarge),
                      Text(currentUser.email),
                      Text(currentUser.role.label),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppSectionCard(
            title: 'Editable Details',
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _firstNameController,
                        decoration: const InputDecoration(labelText: 'First Name'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _lastNameController,
                        decoration: const InputDecoration(labelText: 'Last Name'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Age'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(value: 'Male', child: Text('Male')),
                          DropdownMenuItem<String>(value: 'Female', child: Text('Female')),
                          DropdownMenuItem<String>(value: 'Other', child: Text('Other')),
                        ],
                        onChanged: (String? value) => setState(() => _gender = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _emergencyController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Emergency Contact',
                    prefixIcon: Icon(Icons.phone_in_talk_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppSectionCard(
            title: 'Device Info',
            child: currentUser.deviceId == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Doctor ID: ${currentUser.doctorId ?? 'Not set'}'),
                      Text('Status: ${currentUser.role == UserRole.doctor ? 'Clinical account active' : 'No linked device'}'),
                    ],
                  )
                : StreamBuilder<DeviceModel?>(
                    stream: healthRepository.watchDevice(currentUser.deviceId!),
                    builder: (BuildContext context, AsyncSnapshot<DeviceModel?> snapshot) {
                      final device = snapshot.data;
                      return StreamBuilder<HealthReading?>(
                        stream: healthRepository.watchLatestReading(currentUser.deviceId!),
                        builder: (BuildContext context, AsyncSnapshot<HealthReading?> latestSnapshot) {
                          final latestReading = latestSnapshot.data;
                          final bool liveOnline = latestReading?.isOnline == true;
                          final DateTime? lastSync = latestReading?.timestamp ?? device?.lastUpdated;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Device ID: ${currentUser.deviceId}'),
                              Text(
                                'Status: ${liveOnline ? 'Online' : device?.status.label ?? 'Offline'}',
                              ),
                              Text(
                                'Last sync: ${lastSync == null ? 'Not available' : AppFormatters.dateTime.format(lastSync)}',
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
          ),
          const SizedBox(height: 20),
          AppSectionCard(
            title: 'Account',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _changePassword,
                  icon: const Icon(Icons.lock_reset_rounded),
                  label: const Text('Change Password'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.read<AuthController>().signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

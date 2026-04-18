import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../app/app_controller.dart';
import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_constants.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this.appController,
    required this.authRepository,
    required this.userRepository,
    required this.healthRepository,
  });

  final AppController appController;
  final AuthRepository authRepository;
  final UserRepository userRepository;
  final HealthRepository healthRepository;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<AppUser?>? _profileSubscription;

  User? _firebaseUser;
  AppUser? _profile;
  bool _busy = false;
  String? _errorMessage;

  User? get firebaseUser => _firebaseUser;
  AppUser? get profile => _profile;
  bool get busy => _busy;
  bool get isLoggedIn => _firebaseUser != null && _profile != null;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (!appController.firebaseReady) {
      return;
    }
    _authSubscription ??= authRepository.authStateChanges().listen(_handleAuthChanged);
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _runGuarded(() async {
      await authRepository.signIn(email: email, password: password);
    });
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required UserRole requestedRole,
    String? doctorId,
    String? deviceId,
  }) async {
    await _runGuarded(() async {
      final normalizedEmail = email.trim().toLowerCase();
      final UserRole role = normalizedEmail == AppConstants.adminEmail
          ? UserRole.admin
          : requestedRole;

      if (role == UserRole.doctor) {
        final String enteredDoctorId = doctorId?.trim() ?? '';
        if (enteredDoctorId.isEmpty) {
          throw const AppException('Doctor ID is required for doctor registration.');
        }
        final isApproved = await userRepository.validateDoctorId(enteredDoctorId);
        if (!isApproved) {
          throw const AppException(
            'Doctor ID is not approved yet. Please ask the admin to register it first.',
          );
        }
      }

      if (role == UserRole.patient) {
        final String enteredDeviceId = deviceId?.trim() ?? '';
        if (enteredDeviceId.isEmpty) {
          throw const AppException('Device ID is required for patient registration.');
        }
        final exists = await healthRepository.deviceExists(enteredDeviceId);
        if (!exists) {
          throw const AppException(
            'Device ID is not registered yet. Please ask the admin to add it first.',
          );
        }
      }

      final credential = await authRepository.register(email: normalizedEmail, password: password);
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AppException('Registration completed without a valid user ID.');
      }

      final user = AppUser(
        id: uid,
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: normalizedEmail,
        role: role,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        deviceId: role == UserRole.patient ? deviceId?.trim() : null,
        doctorId: role == UserRole.doctor ? doctorId?.trim() : null,
      );

      await userRepository.saveUser(user);

      if (user.deviceId != null && user.deviceId!.isNotEmpty) {
        await healthRepository.assignDeviceToUser(deviceId: user.deviceId!, userId: uid);
      }

      await healthRepository.logEvent(
        type: 'auth',
        action: 'User registered',
        entityId: uid,
        actorName: user.fullName,
        details: user.role.value,
      );
    });
  }

  Future<void> signOut() async {
    await _runGuarded(() async {
      await authRepository.signOut();
      _profile = null;
    });
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    int? age,
    String? gender,
    String? emergencyContact,
  }) async {
    final current = _profile;
    if (current == null) {
      return;
    }
    await _runGuarded(() async {
      await userRepository.updateProfile(
        uid: current.id,
        firstName: firstName,
        lastName: lastName,
        age: age,
        gender: gender,
        emergencyContact: emergencyContact,
      );
      await healthRepository.logEvent(
        type: 'profile',
        action: 'Profile updated',
        entityId: current.id,
        actorName: '$firstName $lastName',
      );
    });
  }

  Future<void> changePassword(String newPassword) async {
    await _runGuarded(() async {
      await authRepository.changePassword(newPassword);
    });
  }

  Future<void> softDeleteUser(AppUser user) async {
    await _runGuarded(() async {
      await userRepository.softDeleteUser(user.id);
      await healthRepository.logEvent(
        type: 'user_management',
        action: 'User disabled',
        entityId: user.id,
        actorName: profile?.fullName,
        details: user.email,
      );
    });
  }

  Future<void> assignRole(AppUser user, UserRole role) async {
    await _runGuarded(() async {
      await userRepository.assignRole(uid: user.id, role: role);
      await healthRepository.logEvent(
        type: 'user_management',
        action: 'Role assigned',
        entityId: user.id,
        actorName: profile?.fullName,
        details: '${user.email} -> ${role.value}',
      );
    });
  }

  Future<void> assignDoctor({
    required String patientId,
    required String doctorId,
  }) async {
    await _runGuarded(() async {
      await userRepository.assignDoctor(patientId: patientId, doctorId: doctorId);
      await healthRepository.logEvent(
        type: 'user_management',
        action: 'Doctor assigned',
        entityId: patientId,
        actorName: profile?.fullName,
        details: doctorId,
      );
    });
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _runGuarded(Future<void> Function() action) async {
    try {
      _busy = true;
      _errorMessage = null;
      notifyListeners();
      await action();
    } on FirebaseAuthException catch (error) {
      _errorMessage = error.message ?? 'Authentication request failed.';
    } on FirebaseException catch (error) {
      _errorMessage = error.message ?? 'Firebase request failed.';
    } on AppException catch (error) {
      _errorMessage = error.message;
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _handleAuthChanged(User? user) {
    _firebaseUser = user;
    _profileSubscription?.cancel();
    _profile = null;
    notifyListeners();

    if (user == null) {
      return;
    }

    _profileSubscription = userRepository.watchUser(user.uid).listen((AppUser? profile) async {
      if (profile == null) {
        return;
      }
      if (profile.email.toLowerCase() == AppConstants.adminEmail && profile.role != UserRole.admin) {
        await userRepository.assignRole(uid: profile.id, role: UserRole.admin);
      }
      _profile = profile.email.toLowerCase() == AppConstants.adminEmail
          ? profile.copyWith(role: UserRole.admin)
          : profile;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}

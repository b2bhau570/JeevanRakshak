import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_controller.dart';
import '../models/app_models.dart';
import '../utils/app_constants.dart';
import '../utils/app_formatters.dart';

class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this.appController);

  final AppController appController;

  bool get _ready => appController.firebaseReady;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  Stream<User?> authStateChanges() {
    if (!_ready) {
      return Stream<User?>.value(null);
    }
    return _auth.authStateChanges();
  }

  User? get currentUser => _ready ? _auth.currentUser : null;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    _assertReady();
    return _auth.signInWithEmailAndPassword(email: email.trim(), password: password.trim());
  }

  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    _assertReady();
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> signOut() async {
    if (_ready) {
      await _auth.signOut();
    }
  }

  Future<void> changePassword(String newPassword) async {
    _assertReady();
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppException('No authenticated user found.');
    }
    await user.updatePassword(newPassword);
  }

  void _assertReady() {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }
  }
}

class UserRepository {
  UserRepository(this.appController);

  final AppController appController;

  bool get _ready => appController.firebaseReady;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppConstants.usersCollection);
  CollectionReference<Map<String, dynamic>> get _doctorPatients =>
      _firestore.collection(AppConstants.doctorPatientsCollection);

  Stream<AppUser?> watchUser(String uid) {
    if (!_ready || uid.isEmpty) {
      return Stream<AppUser?>.value(null);
    }
    return _users.doc(uid).snapshots().map((DocumentSnapshot<Map<String, dynamic>> doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return AppUser.fromMap(<String, dynamic>{
        ...doc.data()!,
        'id': doc.id,
      });
    });
  }

  Stream<List<AppUser>> watchUsers({
    UserRole? role,
    bool includeArchived = false,
  }) {
    if (!_ready) {
      return Stream<List<AppUser>>.value(const <AppUser>[]);
    }
    return _users.snapshots().map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final users = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
            return AppUser.fromMap(<String, dynamic>{
              ...doc.data(),
              'id': doc.id,
            });
          })
          .where((AppUser user) => includeArchived || !user.isArchived)
          .where((AppUser user) => role == null || user.role == role)
          .toList()
        ..sort((AppUser a, AppUser b) => b.updatedAt.compareTo(a.updatedAt));
      return users;
    });
  }

  Stream<List<AppUser>> watchDoctors() => watchUsers(role: UserRole.doctor);

  Stream<List<AppUser>> watchPatients({String? doctorId}) {
    return watchUsers(role: UserRole.patient).map((List<AppUser> users) {
      if (doctorId == null || doctorId.isEmpty) {
        return users;
      }
      return users
          .where((AppUser user) => user.assignedDoctorId == doctorId)
          .toList();
    });
  }

  Future<void> saveUser(AppUser user) async {
    _assertReady();
    await _users.doc(user.id).set(user.toMap(), SetOptions(merge: true));
  }

  Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
    int? age,
    String? gender,
    String? emergencyContact,
  }) async {
    _assertReady();
    await _users.doc(uid).update(<String, dynamic>{
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'age': age,
      'gender': gender,
      'emergencyContact': emergencyContact,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<void> assignRole({
    required String uid,
    required UserRole role,
  }) async {
    _assertReady();
    await _users.doc(uid).update(<String, dynamic>{
      'role': role.value,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<void> assignDoctor({
    required String patientId,
    required String doctorId,
  }) async {
    _assertReady();
    final batch = _firestore.batch();
    batch.update(_users.doc(patientId), <String, dynamic>{
      'assignedDoctorId': doctorId,
      'updatedAt': Timestamp.now(),
    });
    batch.set(_doctorPatients.doc('${doctorId}_$patientId'), <String, dynamic>{
      'doctorId': doctorId,
      'patientId': patientId,
      'status': 'active',
      'assignedAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> softDeleteUser(String uid) async {
    _assertReady();
    await _users.doc(uid).update(<String, dynamic>{
      'isArchived': true,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<bool> validateDoctorId(String doctorId) async {
    if (!_ready || doctorId.isEmpty) {
      return false;
    }
    final snapshot = await _firestore.collection(AppConstants.logsCollection).get();
    return snapshot.docs.any((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
      final data = doc.data();
      return data['type'] == 'doctor_registry' &&
          data['entityId']?.toString() == doctorId &&
          data['details']?.toString() == 'active';
    });
  }

  void _assertReady() {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }
  }
}

class HealthRepository {
  HealthRepository(this.appController);

  final AppController appController;
  final Uuid _uuid = const Uuid();

  bool get _ready => appController.firebaseReady;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseDatabase get _database => FirebaseDatabase.instance;

  CollectionReference<Map<String, dynamic>> get _devices =>
      _firestore.collection(AppConstants.devicesCollection);
  CollectionReference<Map<String, dynamic>> get _healthLogs =>
      _firestore.collection(AppConstants.healthLogsCollection);
  CollectionReference<Map<String, dynamic>> get _logs =>
      _firestore.collection(AppConstants.logsCollection);

  Stream<DeviceModel?> watchDevice(String deviceId) {
    if (!_ready || deviceId.isEmpty) {
      return Stream<DeviceModel?>.value(null);
    }
    return _devices.doc(deviceId).snapshots().map((DocumentSnapshot<Map<String, dynamic>> doc) {
      if (!doc.exists || doc.data() == null) {
        return DeviceModel(
          id: deviceId,
          status: DeviceStatus.unassigned,
          lastUpdated: DateTime.fromMillisecondsSinceEpoch(0),
        );
      }
      return DeviceModel.fromMap(doc.data()!, fallbackId: doc.id);
    });
  }

  Stream<List<DeviceModel>> watchDevices() {
    if (!_ready) {
      return Stream<List<DeviceModel>>.value(const <DeviceModel>[]);
    }
    return _devices.snapshots().map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final devices = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
            return DeviceModel.fromMap(doc.data(), fallbackId: doc.id);
          })
          .toList()
        ..sort((DeviceModel a, DeviceModel b) => b.lastUpdated.compareTo(a.lastUpdated));
      return devices;
    });
  }

  Future<bool> deviceExists(String deviceId) async {
    if (!_ready || deviceId.isEmpty) {
      return false;
    }
    final doc = await _devices.doc(deviceId).get();
    return doc.exists;
  }

  Stream<HealthReading?> watchLatestReading(String deviceId) {
    if (!_ready || deviceId.isEmpty) {
      return Stream<HealthReading?>.value(null);
    }
    return _database
        .ref('${AppConstants.realtimeDevicesPath}/$deviceId')
        .onValue
        .map((DatabaseEvent event) {
      final value = event.snapshot.value;
      if (value is Map<Object?, Object?>) {
        final map = value.map(
          (Object? key, Object? val) => MapEntry<String, dynamic>(key.toString(), val),
        );
        return HealthReading.fromMap(map);
      }
      if (value is Map<String, dynamic>) {
        return HealthReading.fromMap(value);
      }
      return null;
    });
  }

  Stream<List<HealthReading>> watchHistoricalReadings(
    String deviceId, {
    DateTime? selectedDay,
  }) {
    if (!_ready || deviceId.isEmpty) {
      return Stream<List<HealthReading>>.value(const <HealthReading>[]);
    }
    return _healthLogs
        .where('deviceId', isEqualTo: deviceId)
        .orderBy('timestamp', descending: true)
        .limit(288)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final readings = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) => HealthReading.fromMap(doc.data()))
          .where((HealthReading reading) {
            if (selectedDay == null) {
              return true;
            }
            return reading.timestamp.year == selectedDay.year &&
                reading.timestamp.month == selectedDay.month &&
                reading.timestamp.day == selectedDay.day;
          })
          .toList()
        ..sort((HealthReading a, HealthReading b) => a.timestamp.compareTo(b.timestamp));
      return readings;
    });
  }

  Stream<List<AppLog>> watchLogs() {
    if (!_ready) {
      return Stream<List<AppLog>>.value(const <AppLog>[]);
    }
    return _logs.orderBy('timestamp', descending: true).limit(80).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) {
        return snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
              return AppLog.fromMap(doc.data(), fallbackId: doc.id);
            })
            .toList();
      },
    );
  }

  Stream<AdminStats> watchAdminStats() async* {
    while (true) {
      if (!_ready) {
        yield AdminStats.empty;
      } else {
        yield await fetchAdminStats();
      }
      await Future<void>.delayed(AppConstants.refreshInterval);
    }
  }

  Future<AdminStats> fetchAdminStats() async {
    if (!_ready) {
      return AdminStats.empty;
    }

    final usersSnapshot = await _firestore.collection(AppConstants.usersCollection).get();
    final devicesSnapshot = await _firestore.collection(AppConstants.devicesCollection).get();
    final recordsSnapshot = await _healthLogs.get();

    final DateTime startOfDay = DateTime.now();
    final DateTime todayStart = DateTime(startOfDay.year, startOfDay.month, startOfDay.day);
    final updatesTodaySnapshot = await _healthLogs
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .get();

    final users = usersSnapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          return AppUser.fromMap(<String, dynamic>{
            ...doc.data(),
            'id': doc.id,
          });
        })
        .where((AppUser user) => !user.isArchived)
        .toList();

    final devices = devicesSnapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          return DeviceModel.fromMap(doc.data(), fallbackId: doc.id);
        })
        .toList();

    final int onlineDevices = devices.where((DeviceModel device) => device.isOnline).length;
    return AdminStats(
      totalUsers: users.length,
      totalDevices: devices.length,
      onlineDevices: onlineDevices,
      offlineDevices: devices.length - onlineDevices,
      totalRecords: recordsSnapshot.docs.length,
      updatesToday: updatesTodaySnapshot.docs.length,
      activeUsers: users.where((AppUser user) => (user.deviceId ?? '').isNotEmpty).length,
    );
  }

  Future<void> addDevice({
    required String deviceId,
    String? userId,
  }) async {
    _assertReady();
    await _devices.doc(deviceId).set(
      DeviceModel(
        id: deviceId,
        userId: userId,
        status: DeviceStatus.offline,
        lastUpdated: DateTime.now(),
      ).toMap(),
      SetOptions(merge: true),
    );
    await logEvent(
      type: 'device_registry',
      action: 'Device added',
      entityId: deviceId,
      details: 'Device prepared for patient assignment.',
    );
  }

  Future<void> assignDeviceToUser({
    required String deviceId,
    required String userId,
  }) async {
    _assertReady();
    await _devices.doc(deviceId).set(<String, dynamic>{
      'userId': userId,
      'status': DeviceStatus.offline.name,
      'lastUpdated': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  Future<void> addDoctorRegistry({
    required String doctorId,
    required String actorName,
  }) async {
    _assertReady();
    await logEvent(
      type: 'doctor_registry',
      action: 'Doctor ID approved',
      entityId: doctorId,
      actorName: actorName,
      details: 'active',
    );
  }

  Future<void> logEvent({
    required String type,
    required String action,
    String? entityId,
    String? actorName,
    String? details,
  }) async {
    _assertReady();
    final log = AppLog(
      id: _uuid.v4(),
      type: type,
      action: action,
      timestamp: DateTime.now(),
      entityId: entityId,
      actorName: actorName,
      details: details,
    );
    await _logs.doc(log.id).set(log.toMap());
  }

  Future<String?> uploadReport({
    required String userId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (!_ready) {
      return null;
    }
    final Reference ref = FirebaseStorage.instance.ref('reports/$userId/$fileName');
    await ref.putData(bytes);
    return ref.getDownloadURL();
  }

  String buildHealthHeadline(HealthReading? reading) {
    if (reading == null) {
      return 'Awaiting live vitals from the device.';
    }
    return 'HR ${reading.heartRate.toStringAsFixed(0)} BPM, '
        'SpO2 ${reading.spo2.toStringAsFixed(0)}%, '
        'Temp ${AppFormatters.doubleFixed(reading.temperature)}°C';
  }

  void _assertReady() {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }
  }
}

class ChatRepository {
  ChatRepository(this.appController, this.healthRepository);

  final AppController appController;
  final HealthRepository healthRepository;

  bool get _ready => appController.firebaseReady;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection(AppConstants.chatsCollection);

  Stream<List<ChatRoom>> watchRooms(String userId) {
    if (!_ready || userId.isEmpty) {
      return Stream<List<ChatRoom>>.value(const <ChatRoom>[]);
    }
    return _rooms.where('participantIds', arrayContains: userId).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) {
        final rooms = snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
              return ChatRoom.fromMap(doc.data(), fallbackId: doc.id);
            })
            .toList()
          ..sort((ChatRoom a, ChatRoom b) => b.updatedAt.compareTo(a.updatedAt));
        return rooms;
      },
    );
  }

  Stream<List<ChatMessage>> watchMessages(String roomId) {
    if (!_ready || roomId.isEmpty) {
      return Stream<List<ChatMessage>>.value(const <ChatMessage>[]);
    }
    return _rooms.doc(roomId).collection('messages').orderBy('createdAt').snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snapshot) {
        return snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
              return ChatMessage.fromMap(doc.data(), fallbackId: doc.id);
            })
            .toList();
      },
    );
  }

  Future<String> ensureBotRoom(AppUser user) async {
    return _ensureRoom(
      roomId: 'bot_${user.id}',
      participantIds: <String>[user.id, 'sanjeev_bot'],
      participantNames: <String, String>{
        user.id: user.fullName,
        'sanjeev_bot': 'Sanjeev Bot',
      },
      isBotRoom: true,
    );
  }

  Future<String> ensureDirectRoom({
    required AppUser me,
    required AppUser peer,
  }) async {
    final ids = <String>[me.id, peer.id]..sort();
    return _ensureRoom(
      roomId: 'direct_${ids.join('_')}',
      participantIds: ids,
      participantNames: <String, String>{
        me.id: me.fullName,
        peer.id: peer.fullName,
      },
      isBotRoom: false,
    );
  }

  Future<void> sendMessage({
    required String roomId,
    required AppUser sender,
    required String text,
    required bool isBotRoom,
  }) async {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }

    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final doc = _rooms.doc(roomId).collection('messages').doc();
    final message = ChatMessage(
      id: doc.id,
      roomId: roomId,
      senderId: sender.id,
      senderName: sender.fullName,
      senderRole: sender.role.value,
      text: trimmed,
      createdAt: DateTime.now(),
      isBot: false,
    );
    await doc.set(message.toMap());
    await _rooms.doc(roomId).set(<String, dynamic>{
      'lastMessage': trimmed,
      'updatedAt': Timestamp.now(),
      'isBotRoom': isBotRoom,
    }, SetOptions(merge: true));
  }

  Future<void> sendBotReply({
    required String roomId,
    required String reply,
  }) async {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }

    final trimmed = reply.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final doc = _rooms.doc(roomId).collection('messages').doc();
    final message = ChatMessage(
      id: doc.id,
      roomId: roomId,
      senderId: 'sanjeev_bot',
      senderName: 'Sanjeev Bot',
      senderRole: 'assistant',
      text: trimmed,
      createdAt: DateTime.now(),
      isBot: true,
    );
    await doc.set(message.toMap());
    await _rooms.doc(roomId).set(<String, dynamic>{
      'lastMessage': message.text,
      'updatedAt': Timestamp.now(),
      'isBotRoom': true,
    }, SetOptions(merge: true));
  }

  Future<void> clearRoom(String roomId) async {
    if (!_ready || roomId.isEmpty) {
      return;
    }
    final snapshot = await _rooms.doc(roomId).collection('messages').get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.set(_rooms.doc(roomId), <String, dynamic>{
      'lastMessage': 'Conversation cleared',
      'updatedAt': Timestamp.now(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<String> _ensureRoom({
    required String roomId,
    required List<String> participantIds,
    required Map<String, String> participantNames,
    required bool isBotRoom,
  }) async {
    if (!_ready) {
      throw const AppException('Firebase is not configured yet.');
    }
    await _rooms.doc(roomId).set(
      ChatRoom(
        id: roomId,
        participantIds: participantIds,
        participantNames: participantNames,
        updatedAt: DateTime.now(),
        lastMessage: isBotRoom ? 'Ask Sanjeev Bot anything about the latest vitals.' : 'Conversation started',
        isBotRoom: isBotRoom,
      ).toMap(),
      SetOptions(merge: true),
    );
    return roomId;
  }
}

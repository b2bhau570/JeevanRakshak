import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin,
  doctor,
  patient;

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.doctor:
        return 'Doctor';
      case UserRole.patient:
        return 'Patient';
    }
  }

  String get value {
    switch (this) {
      case UserRole.admin:
        return 'admin';
      case UserRole.doctor:
        return 'doctor';
      case UserRole.patient:
        return 'patient';
    }
  }

  static UserRole fromValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'doctor':
        return UserRole.doctor;
      case 'patient':
      default:
        return UserRole.patient;
    }
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.updatedAt,
    this.age,
    this.gender,
    this.emergencyContact,
    this.deviceId,
    this.doctorId,
    this.assignedDoctorId,
    this.isArchived = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final UserRole role;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? age;
  final String? gender;
  final String? emergencyContact;
  final String? deviceId;
  final String? doctorId;
  final String? assignedDoctorId;
  final bool isArchived;

  String get fullName => '$firstName $lastName'.trim();

  AppUser copyWith({
    String? firstName,
    String? lastName,
    int? age,
    String? gender,
    String? emergencyContact,
    String? deviceId,
    String? doctorId,
    String? assignedDoctorId,
    bool? isArchived,
    UserRole? role,
  }) {
    return AppUser(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email,
      role: role ?? this.role,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      age: age ?? this.age,
      gender: gender ?? this.gender,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      deviceId: deviceId ?? this.deviceId,
      doctorId: doctorId ?? this.doctorId,
      assignedDoctorId: assignedDoctorId ?? this.assignedDoctorId,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'role': role.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'age': age,
      'gender': gender,
      'emergencyContact': emergencyContact,
      'deviceId': deviceId,
      'doctorId': doctorId,
      'assignedDoctorId': assignedDoctorId,
      'isArchived': isArchived,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id']?.toString() ?? '',
      firstName: map['firstName']?.toString() ?? '',
      lastName: map['lastName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: UserRole.fromValue(map['role']?.toString()),
      createdAt: parseTimestamp(map['createdAt']) ?? DateTime.now(),
      updatedAt: parseTimestamp(map['updatedAt']) ?? DateTime.now(),
      age: map['age'] is int ? map['age'] as int : int.tryParse('${map['age']}'),
      gender: map['gender']?.toString(),
      emergencyContact: map['emergencyContact']?.toString(),
      deviceId: map['deviceId']?.toString(),
      doctorId: map['doctorId']?.toString(),
      assignedDoctorId: map['assignedDoctorId']?.toString(),
      isArchived: map['isArchived'] == true,
    );
  }
}

enum DeviceStatus {
  online,
  offline,
  unassigned;

  String get label {
    switch (this) {
      case DeviceStatus.online:
        return 'Online';
      case DeviceStatus.offline:
        return 'Offline';
      case DeviceStatus.unassigned:
        return 'Unassigned';
    }
  }

  static DeviceStatus fromValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'online':
        return DeviceStatus.online;
      case 'offline':
        return DeviceStatus.offline;
      case 'unassigned':
      default:
        return DeviceStatus.unassigned;
    }
  }
}

class DeviceModel {
  const DeviceModel({
    required this.id,
    required this.status,
    required this.lastUpdated,
    this.userId,
    this.locationLabel,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String? userId;
  final DeviceStatus status;
  final DateTime lastUpdated;
  final String? locationLabel;
  final double? latitude;
  final double? longitude;

  bool get isOnline =>
      status == DeviceStatus.online &&
      DateTime.now().difference(lastUpdated).inSeconds <= 30;

  DeviceModel copyWith({
    String? userId,
    DeviceStatus? status,
    DateTime? lastUpdated,
    String? locationLabel,
    double? latitude,
    double? longitude,
  }) {
    return DeviceModel(
      id: id,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      locationLabel: locationLabel ?? this.locationLabel,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'status': status.name,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'locationLabel': locationLabel,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory DeviceModel.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    return DeviceModel(
      id: map['id']?.toString() ?? fallbackId ?? '',
      userId: map['userId']?.toString(),
      status: DeviceStatus.fromValue(map['status']?.toString()),
      lastUpdated: parseTimestamp(map['lastUpdated']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      locationLabel: map['locationLabel']?.toString(),
      latitude: parseDouble(map['latitude']),
      longitude: parseDouble(map['longitude']),
    );
  }
}

class HealthReading {
  const HealthReading({
    required this.timestamp,
    required this.heartRate,
    required this.spo2,
    required this.temperature,
    required this.deviceStatus,
    this.latitude,
    this.longitude,
  });

  final DateTime timestamp;
  final double heartRate;
  final double spo2;
  final double temperature;
  final String deviceStatus;
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;
  bool get isOnline => DateTime.now().difference(timestamp).inSeconds <= 30;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'timestamp': Timestamp.fromDate(timestamp),
      'heartRate': heartRate,
      'spo2': spo2,
      'temperature': temperature,
      'deviceStatus': deviceStatus,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory HealthReading.fromMap(Map<String, dynamic> map) {
    final location = map['location'];
    return HealthReading(
      timestamp: parseTimestamp(map['timestamp']) ??
          parseTimestamp(map['lastUpdated']) ??
          DateTime.now(),
      heartRate: parseDouble(map['heartRate']) ?? 0,
      spo2: parseDouble(map['spo2']) ?? 0,
      temperature: parseDouble(map['temperature']) ?? 0,
      deviceStatus: map['deviceStatus']?.toString() ?? 'offline',
      latitude: parseDouble(map['latitude']) ?? parseDouble(location?['latitude']),
      longitude: parseDouble(map['longitude']) ?? parseDouble(location?['longitude']),
    );
  }
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    required this.updatedAt,
    this.lastMessage,
    this.isBotRoom = false,
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final DateTime updatedAt;
  final String? lastMessage;
  final bool isBotRoom;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'participantIds': participantIds,
      'participantNames': participantNames,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'lastMessage': lastMessage,
      'isBotRoom': isBotRoom,
    };
  }

  factory ChatRoom.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    return ChatRoom(
      id: map['id']?.toString() ?? fallbackId ?? '',
      participantIds: (map['participantIds'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(),
      participantNames: (map['participantNames'] as Map<String, dynamic>? ?? <String, dynamic>{})
          .map((String key, dynamic value) => MapEntry<String, String>(key, value.toString())),
      updatedAt: parseTimestamp(map['updatedAt']) ?? DateTime.now(),
      lastMessage: map['lastMessage']?.toString(),
      isBotRoom: map['isBotRoom'] == true,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.createdAt,
    this.isBot = false,
  });

  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String text;
  final DateTime createdAt;
  final bool isBot;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'roomId': roomId,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'isBot': isBot,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    return ChatMessage(
      id: map['id']?.toString() ?? fallbackId ?? '',
      roomId: map['roomId']?.toString() ?? '',
      senderId: map['senderId']?.toString() ?? '',
      senderName: map['senderName']?.toString() ?? '',
      senderRole: map['senderRole']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      createdAt: parseTimestamp(map['createdAt']) ?? DateTime.now(),
      isBot: map['isBot'] == true,
    );
  }
}

class AppLog {
  const AppLog({
    required this.id,
    required this.type,
    required this.action,
    required this.timestamp,
    this.entityId,
    this.actorName,
    this.details,
  });

  final String id;
  final String type;
  final String action;
  final DateTime timestamp;
  final String? entityId;
  final String? actorName;
  final String? details;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'type': type,
      'action': action,
      'timestamp': Timestamp.fromDate(timestamp),
      'entityId': entityId,
      'actorName': actorName,
      'details': details,
    };
  }

  factory AppLog.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    return AppLog(
      id: map['id']?.toString() ?? fallbackId ?? '',
      type: map['type']?.toString() ?? '',
      action: map['action']?.toString() ?? '',
      timestamp: parseTimestamp(map['timestamp']) ?? DateTime.now(),
      entityId: map['entityId']?.toString(),
      actorName: map['actorName']?.toString(),
      details: map['details']?.toString(),
    );
  }
}

class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.totalDevices,
    required this.onlineDevices,
    required this.offlineDevices,
    required this.totalRecords,
    required this.updatesToday,
    required this.activeUsers,
  });

  final int totalUsers;
  final int totalDevices;
  final int onlineDevices;
  final int offlineDevices;
  final int totalRecords;
  final int updatesToday;
  final int activeUsers;

  static const empty = AdminStats(
    totalUsers: 0,
    totalDevices: 0,
    onlineDevices: 0,
    offlineDevices: 0,
    totalRecords: 0,
    updatesToday: 0,
    activeUsers: 0,
  );
}

DateTime? parseTimestamp(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

double? parseDouble(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is double) {
    return value;
  }
  if (value is int) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}

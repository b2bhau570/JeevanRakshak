# JeevanRakshak

JeevanRakshak is a Flutter + Firebase IoT healthcare application designed around an ESP32 health monitoring device. The mobile app supports role-based dashboards for admin, doctor, and patient users, realtime vitals, chat, PDF reports, and live map updates driven by Firebase.

## Highlights

- Firebase Authentication with strict role-aware onboarding
- Firestore for users, devices, chats, health logs, doctor assignments, alerts, and audit logs
- Realtime Database for the latest ESP32 telemetry stream
- Provider-based MVVM-style architecture
- Admin, doctor, and patient dashboards
- OpenStreetMap live location view fed by ESP32 GPS coordinates
- fl_chart trend visualizations
- PDF report generation and sharing
- Local theme and app preferences persistence
- Backend-driven AI chat via `AI_CHAT_ENDPOINT`

## Final Firebase structure

### Firestore

- `users/{uid}`
- `devices/{deviceId}`
- `health_logs/{logId}`
- `alerts/{alertId}`
- `doctor_patients/{doctorId_patientId}`
- `chats/{roomId}`
- `chats/{roomId}/messages/{messageId}`
- `logs/{logId}`

### Realtime Database

- `devices/{deviceId}`

Suggested live payload:

```json
{
  "heartRate": 78,
  "spo2": 98,
  "temperature": 36.8,
  "deviceStatus": "online",
  "latitude": 22.5726,
  "longitude": 88.3639,
  "lastUpdated": 1765865700000
}
```

Suggested historical Firestore payload:

```json
{
  "deviceId": "ESP32_001",
  "patientId": "firebase-user-id",
  "doctorId": "doctor-user-id",
  "heartRate": 78,
  "spo2": 98,
  "temperature": 36.8,
  "deviceStatus": "online",
  "latitude": 22.5726,
  "longitude": 88.3639,
  "timestamp": "2026-04-17T10:15:00.000Z"
}
```

## Flutter setup

1. Install Flutter and Firebase CLI tools.
2. Run `dart pub global activate flutterfire_cli`.
3. Run `flutterfire configure` from the project root.
4. Replace `lib/firebase_options.dart` with the generated file.
5. Add `android/app/google-services.json`.
6. Add `ios/Runner/GoogleService-Info.plist`.
7. No map API key is required because the app uses OpenStreetMap through `flutter_map`.
8. Deploy the included Firebase rules:
   - `firestore.rules`
   - `firestore.indexes.json`
   - `database.rules.json`
   - `storage.rules`
9. Start the app with the AI endpoint:

```bash
flutter run --dart-define=AI_CHAT_ENDPOINT=https://your-render-service.onrender.com/chat
```

## ESP32 data flow

The ESP32 should keep the latest telemetry in Realtime Database at `devices/{deviceId}` so the mobile UI can refresh live cards and the map immediately. The same reading should also be appended to Firestore `health_logs` for charts, tables, and PDF reports.

## AI chat flow

The Flutter app does not call Sarvam directly. Instead it posts to a backend endpoint defined by `AI_CHAT_ENDPOINT`. The backend holds the Sarvam API key and returns a safe assistant reply:

```json
{
  "reply": "AI response"
}
```

## Admin email

The email `pradhansatyabrata570@gmail.com` is always treated as the admin account.

## Notes

- If Firebase has not been configured yet, the app shows a setup assistance screen instead of crashing.
- The Android project uses Kotlin DSL files: `android/settings.gradle.kts` and `android/app/build.gradle.kts`.
- The current Realtime Database rules require authenticated writes. For production hardware ingestion, use device-scoped auth or a backend writer instead of broad credentials on the ESP32.

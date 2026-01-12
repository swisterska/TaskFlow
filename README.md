Flutter integration example

- Copy `flutter_integration` into your Flutter project or open this folder as a Flutter project.
- Ensure `flutter` is installed and emulators/devices are available.
- Update the server URL in `lib/main.dart` or set `TaskFlowAI(apiUrl: ...)` appropriately.
- Run:

  flutter pub get
  flutter run

Notes:

- The example uses `http` package and a placeholder API key. Replace with secure storage / env.
- If running Android emulator use `http://10.0.2.2:3000` to reach host machine's localhost.

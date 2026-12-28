# Pizza Pete clients and backend

This folder contains the React website and Flutter client. The Spring Boot backend is a separate IntelliJ project in `C:\Users\Pc\Desktop\Pizza Pete Backend`.

## Open in IntelliJ IDEA

1. Open `PizzaPeteWeb` as a project for the website. IntelliJ needs the JavaScript/TypeScript and Node.js plugins. Open the built-in terminal and run `npm install`, then choose the `Pizza Pete Web` run configuration or run `npm run dev`.
2. Open `PizzaPeteMobile` as a project for Flutter. Install/enable the Flutter and Dart plugins and configure the Flutter SDK. Run `flutter pub get`, then choose the `Pizza Pete Mobile` run configuration or run `lib/main.dart` on a selected device.
3. Open `C:\Users\Pc\Desktop\Pizza Pete Backend\pom.xml` as a separate project for Spring Boot. Select the `Pizza Pete Backend` run configuration and run it.

The clients call the backend at `http://localhost:8080/api` by default. For an Android emulator, the Flutter client uses `http://10.0.2.2:8080/api`. To override the URL, run Flutter with `--dart-define=PIZZA_API_BASE_URL=http://HOST:8080/api`.

## Current backend scope

The separate Spring Boot project is the original backend copy. Its existing API supports health checks and authentication. The client also includes menu, order, and profile screens; those endpoints need to exist in the backend before those features can exchange data. The database will only create/update tables when the backend starts and PostgreSQL is reachable.

Website photos and videos are retained under `PizzaPeteWeb/public`. Matching copies are included under `PizzaPeteMobile/assets/images` and `PizzaPeteMobile/assets/videos` so Flutter can package them locally.

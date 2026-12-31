# AutoCompanion — Flutter (Dart) + Python (FastAPI)

Standalone port of **AutoCompanion** preserving the exact cockpit theme, Firebase Firestore schema, Dijkstra shortest-path route finder, and AI endpoints.

> **Note:** The live preview inside AI Studio runs the React/Express version because Flutter/Dart is not installed in the container. Run this folder locally using Flutter and Python below.

## Structure

```
autocompanion-flutter-python/
├── backend/                     # Python 3.11+ FastAPI + google-genai SDK
│   ├── main.py                  # /api/health, /api/trips/plan, /api/documents/extract, /api/assistant/chat, /api/routes/*
│   ├── dijkstra.py              # 15-city South India road graph & Dijkstra shortest path
│   ├── requirements.txt
│   └── .env.example
└── frontend/                    # Flutter 3.22+ (Dart)
    ├── pubspec.yaml
    └── lib/
        ├── main.dart            # Firebase Auth gate + responsive shell
        ├── firebase_options.dart# Mirrors firebase-applet-config.json (db: ai-studio-c805048c-a341-4385-9133-b06e5e2ac387)
        ├── theme.dart           # Exact Emerald/Cyan/Rose Cockpit colors & fonts
        ├── models.dart          # All AutoCompanion models
        ├── services/            # api_service.dart, db_service.dart, date_utils.dart, dijkstra.dart, templates.dart
        └── screens/             # Landing, HomeShell, Dashboard, TripPlanner, TripsLibrary, Documents, Services, Maps, Notifications, Assistant
```

## 1. Run the Python Backend

```bash
cd autocompanion-flutter-python/backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # Add your GEMINI_API_KEY
uvicorn main:app --reload --port 8000
```

Health check: `http://localhost:8000/api/health`

## 2. Run the Flutter Frontend

```bash
cd autocompanion-flutter-python/frontend
flutter pub get
# Web:
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
# Android emulator (maps host localhost to 10.0.2.2):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

## Firebase Notes

- `firebase_options.dart` is pre-filled with the exact public Firebase project config (`vehicle-authentication-acc85`) and Firestore database ID (`ai-studio-c805048c-a341-4385-9133-b06e5e2ac387`) so trips, documents, services, and saved maps share the exact same schema.
- For native Android/iOS builds, run `flutterfire configure` locally to generate platform-specific `google-services.json` / `GoogleService-Info.plist` files.

<div align="center">

# ** AutoCompanion**

**AI-Powered Trip Planner, Smart Vehicle Document Vault & Offline Route Optimizer**

[![Live Demo](https://img.shields.io/badge/Live%20Demo-autocompanion--29d60.web.app-00FEB4?style=for-the-badge&logo=firebase&logoColor=00110C)](https://autocompanion-29d60.web.app/)
[![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-Python%203.11+-009688?style=for-the-badge&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=00110C)](https://firebase.google.com)

**[🚀 Open Live App → https://autocompanion-29d60.web.app/](https://autocompanion-29d60.web.app/)**

</div>

<br />

![AutoCompanion Scenic Hero](./src/assets/images/hero_roadtrip_scenic_1797958195679.jpg)

---

## ✨ Overview

**AutoCompanion** is a full-stack road-trip cockpit that brings together **AI-generated itineraries**, **automated document extraction**, **vehicle maintenance tracking**, and **offline shortest-path navigation (Dijkstra's algorithm)** in one dark emerald cockpit interface.

Every user signs in with **Google Authentication** and gets a private, real-time synced workspace powered by **Cloud Firestore** — covering trips, vehicle documents (RC Book, Insurance, PUC, Driving License), service records, expiry alerts, and offline route packs.

---

## 🔥 Key Features

| Module | What It Does |
| :--- | :--- |
| **AI Trip Planner** | Streams day-by-day itineraries over SSE with EV charging/fuel stops, distance & duration estimates, categorized budget breakdowns, interactive packing/compliance checklists, and road safety tips. |
| **Smart Document Vault** | Upload document images/PDFs or paste text to automatically extract document numbers, holders, issuers, and issue/expiry dates with quick folders for **RC Book**, **Insurance**, **PUC Certificate**, and **Driving License (DL)**. |
| **Service & Maintenance Log** | Tracks oil changes, brakes, filters, odometer readings, costs, and upcoming service due dates with overdue/due-soon KPI cards and full Add/Edit CRUD modals. |
| **Offline Maps & Dijkstra Optimizer** | Interactive animated **15-city South India road network** powered by Dijkstra's shortest-path algorithm — click cities directly to re-route, inspect highway legs, save routes from trips, and copy offline JSON packs. |
| **Expiry & Trip Alerts** | Prioritized alert center surfacing expired/expiring documents, overdue maintenance, and upcoming departures within 7 days (with dismiss/restore persistence). |
| **Context-Aware AI Assistant** | Streaming co-pilot chat with starter prompt chips that reads your saved trips, documents, and service logs to answer renewal, charging, and pre-trip safety questions. |
| **Animated Cockpit UI** | Drifting emerald/cyan/rose aurora backdrop, spinning compass orbit, animated glowing route curves with traveling beacons, circular readiness gauge, and AI audio waveform indicator. |

---

## 📸 Screenshots

| Cockpit Dashboard | AI Trip Planner |
| :---: | :---: |
| ![Cockpit Dashboard](./src/assets/images/readme_cockpit_dashboard_1798052641395.jpg) | ![AI Trip Planner](./src/assets/images/readme_cockpit_planner_1798052644502.jpg) |

| Smart Document Vault | Offline Maps & Dijkstra Network |
| :---: | :---: |
| ![Document Vault](./src/assets/images/readme_cockpit_vault_1798052643122.jpg) | ![Offline Maps](./src/assets/images/readme_cockpit_maps_1798052642748.jpg) |

---

## 🏗️ Architecture

```text
┌──────────────────────────────────────────────────────────┐
│                  Frontend (Flutter / Dart)               │
│   Hosted on Firebase Hosting · autocompanion-29d60       │
│   Screens: Dashboard · Planner · Trips · Vault · Maps    │
│            Services · Alerts · AI Assistant              │
└──────────────────┬───────────────────────┬───────────────┘
                   │ HTTPS / SSE           │ Firebase SDK
                   ▼                       ▼
┌──────────────────────────────┐  ┌────────────────────────┐
│   Backend (Python FastAPI)   │  │   Firebase Services    │
│   Hosted on Render           │  │   • Google Auth        │
│   • /api/trips/plan (SSE)    │  │   • Cloud Firestore    │
│   • /api/documents/extract   │  │     (per-user isolation│
│   • /api/assistant/chat (SSE)│  │      & security rules) │
│   • /api/routes/* (Dijkstra) │  └────────────────────────┘
└──────────────┬───────────────┘
               │ google-genai SDK
               ▼
┌──────────────────────────────┐
│   Gemini API (Server-Side)   │
│   Model: gemini-3.5-flash-lite│
└──────────────────────────────┘
```

---

## 🛠️ Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Primary Frontend** | Flutter (Dart), Material 3, Google Fonts (`Outfit`, `DM Sans`, `JetBrains Mono`), CustomPainter animations, `flutter_markdown`, `file_picker` |
| **Primary Backend** | Python 3.11+, FastAPI, Uvicorn, Pydantic, `python-dotenv`, `google-genai` SDK |
| **Alternative Web App (root)** | React, TypeScript, Vite, Tailwind CSS, Node.js / Express (`server.ts`) |
| **Auth & Database** | Firebase Authentication (Google Sign-In), Cloud Firestore (multi-collection per-user rules) |
| **Routing Engine** | Custom Dijkstra Shortest-Path Graph (implemented identically in Python & Dart) |
| **Deployment** | Firebase Hosting (Flutter Web) + Render (FastAPI Backend) |

---

## 📁 Project Structure

```text
.
├── autocompanion-flutter-python/     # Production Flutter + Python stack
│   ├── backend/
│   │   ├── main.py                   # FastAPI server + Gemini SSE/JSON endpoints
│   │   ├── dijkstra.py               # 15-city highway graph & shortest path engine
│   │   ├── requirements.txt          # Python dependencies
│   │   └── .env.example              # Environment template (no secrets)
│   └── frontend/
│       ├── pubspec.yaml              # Flutter packages & bundled image assets
│       ├── assets/images/            # Bundled scenic hero & destination photos
│       └── lib/
│           ├── main.dart             # App entry point & Firebase Auth gate
│           ├── firebase_options.dart # Firebase web project configuration
│           ├── theme.dart            # Emerald / Cyan / Rose cockpit theme
│           ├── models.dart           # Strongly typed data models
│           ├── widgets/
│           │   └── cockpit_graphics.dart  # Aurora, compass, route, gauge, waveform, Dijkstra map
│           ├── services/             # API client, Firestore service, Dijkstra, dates, templates
│           └── screens/              # Landing, HomeShell, Dashboard, Planner, Trips, Documents, Services, Maps, Alerts, Assistant
├── src/                              # React + TypeScript web workspace
├── server.ts                         # Node.js / Express server entry point
├── firestore.rules                   # Per-user Firestore security rules
└── README.md
```

---

## 🔌 API Endpoints

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/health` | Health check returning `{ ok, keyConfigured, model }`. |
| `GET` | `/api/routes/network` | Returns the 15-city road network nodes and highway edges. |
| `GET` | `/api/routes/shortest?origin=...&destination=...` | Computes the Dijkstra shortest route and total travel time. |
| `POST` | `/api/trips/plan` | Generates a structured AI itinerary (supports live SSE streaming with `stream: true`). |
| `POST` | `/api/documents/extract` | Extracts structured fields and expiry dates from uploaded image/PDF base64 or pasted text. |
| `POST` | `/api/assistant/chat` | Context-aware AI travel & compliance assistant (supports live SSE streaming). |

---

## 🚀 Getting Started Locally

### Option 1: Flutter (Dart) + Python (FastAPI)

#### 1. Start the Python Backend
```powershell
cd autocompanion-flutter-python\backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1       # macOS/Linux: source .venv/bin/activate
python -m pip install -r requirements.txt
copy .env.example .env             # macOS/Linux: cp .env.example .env
# Edit .env and add your real GEMINI_API_KEY
python -m uvicorn main:app --reload --port 8000
```
Verify at `http://localhost:8000/api/health`.

#### 2. Run the Flutter Frontend
```powershell
cd autocompanion-flutter-python\frontend
flutter pub get
flutter create . --platforms=web   # Only needed once on a fresh clone
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

### Option 2: React + Express Web Workspace (Root)
```bash
npm install
# Add GEMINI_API_KEY in .env
npm run dev
```

---

## 🌐 Production Deployment

- **Backend (Render):** Create a Web Service with Root Directory `autocompanion-flutter-python/backend`, Build Command `pip install -r requirements.txt`, Start Command `uvicorn main:app --host 0.0.0.0 --port $PORT`, and environment variables `GEMINI_API_KEY` + `ALLOWED_ORIGINS`.
- **Frontend (Firebase Hosting):**
  ```powershell
  cd autocompanion-flutter-python\frontend
  flutter build web --release --dart-define=API_BASE_URL=https://YOUR-BACKEND-URL
  firebase deploy --only hosting
  ```
- **Firebase Auth:** Add your live hosting domain under **Firebase Console → Authentication → Settings → Authorized domains**.

---

## 🔐 Environment Variables

Create `autocompanion-flutter-python/backend/.env` locally (never commit `.env` to GitHub):

| Variable | Description |
| :--- | :--- |
| `GEMINI_API_KEY` | Server-side Gemini API key from [Google AI Studio](https://aistudio.google.com/apikey) |
| `ALLOWED_ORIGINS` | Allowed CORS origins (`*` for local dev, or your deployed frontend URL in production) |
| `PORT` | Server port (defaults to `8000`) |

---

## 🛡️ Security & Privacy

- All Gemini API calls run **server-side** — the API key is never shipped to the Flutter or web client.
- User trips, documents, service logs, and saved maps are isolated per user via Firebase Authentication and `firestore.rules`.
- `.env` is excluded from version control; only `.env.example` is tracked.
- Note: Free-tier backend hosts may sleep after inactivity, so the first AI request after idle time may take ~30–50 seconds to wake up.

---

<div align="center">

Built with Flutter, Python FastAPI, Firebase & Gemini · **[Live App](https://autocompanion-29d60.web.app/)**

</div>

# AutoCompanion — AI Trip Planner & Smart Document Manager

An AI-powered road-trip planner and private vehicle/travel document vault with expiry alerts, maintenance logs, offline shortest-path routing (Dijkstra), and a context-aware travel assistant.

![AutoCompanion Hero](./src/assets/images/hero_roadtrip_scenic_1797958195679.jpg)

## Features

- **AI Trip Planner** — Generates day-by-day itineraries with EV charging/fuel stops, realistic budget breakdowns, packing/compliance checklists, and safety tips streamed live over SSE.
- **Smart Document Vault** — Upload images/PDFs (or paste text) to automatically extract document numbers, issuers, issue dates, and expiry dates with status badges.
- **Vehicle Service & Maintenance Log** — Track odometer readings, service costs, and upcoming service due dates.
- **Offline Maps & Dijkstra Route Finder** — Shortest-path route calculation across the 15-city road network with saved offline routes.
- **Expiry & Trip Alerts** — Prioritized notifications for expired/expiring documents, due services, and upcoming trips.
- **Context-Aware AI Assistant** — Streaming Q&A that references your saved trips, documents, and service records.
- **Firebase Authentication & Firestore** — Private per-user data synced securely in real time.

## Screenshots

| Cockpit Dashboard | AI Trip Planner |
| --- | --- |
| ![Dashboard](./src/assets/images/readme_cockpit_dashboard_1798052641395.jpg) | ![Planner](./src/assets/images/readme_cockpit_planner_1798052644502.jpg) |

| Document Vault | Offline Maps & Routes |
| --- | --- |
| ![Vault](./src/assets/images/readme_cockpit_vault_1798052643122.jpg) | ![Maps](./src/assets/images/readme_cockpit_maps_1798052642748.jpg) |

## Repository Layout

- **Live Web App (root):** React + TypeScript + Vite frontend with Node.js/Express backend (`server.ts`) and Firebase Firestore persistence.
- **Flutter/Dart + Python Export (`autocompanion-flutter-python/`):** Standalone port matching the same design, screens, Firestore schema (`ai-studio-c805048c-a341-4385-9133-b06e5e2ac387`), Dijkstra algorithm, and FastAPI Gemini endpoints. See [`autocompanion-flutter-python/README.md`](./autocompanion-flutter-python/README.md) to run it locally.

## Running the Web App Locally

```bash
npm install
# Add GEMINI_API_KEY in .env
npm run dev
```

Build for production:

```bash
npm run build
npm start
```

<div align="center">

# 🧯 TSA Pemeliharaan Mobile

**Scan a QR code, inspect the fire extinguisher, send the report. Done.**

A Flutter app for managing and inspecting fire-protection equipment (APAR & Hydrant).
Final project at Politeknik Caltex Riau, still being developed further.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.8-0175C2?logo=dart&logoColor=white)
![Backend](https://img.shields.io/badge/backend-Laravel_API-FF2D20?logo=laravel&logoColor=white)
![Status](https://img.shields.io/badge/status-in_development-F5A623)

</div>

---

## 📌 What it does

Fire extinguishers (**APAR**) and hydrants need regular checks, and paper checklists get lost. This app moves the whole routine to the phone:

1. **Scan** the QR code stuck on the equipment
2. **Preview** the item and see whether an inspection is due
3. **Fill in** the inspection form, with fields specific to APAR or Hydrant, plus a photo
4. **Submit** and the report goes straight to the backend

## ✨ Features

| Area | Features |
|---|---|
| 🔐 **Auth** | First-run onboarding, login with auto-expiring session, two-step company registration (company → supervisor) |
| 📊 **Dashboard** | Equipment totals with APAR / Hydrant breakdown, quick actions, news |
| 📦 **Inventory** | Equipment list & detail, add new items, full-screen photo viewer |
| 🔍 **Inspection** | QR scanner, due-date check, APAR & Hydrant report forms with photo upload |
| 📖 **SOP guide** | Step-by-step maintenance procedures for APAR and Hydrant |
| 👤 **Account** | Manage accounts, edit profile, company info, notifications |

## 🛠️ Tech stack

- **Flutter** (Dart 3.8) with Material Design
- **http** for the REST API (Laravel backend, separate repo)
- **mobile_scanner** for QR codes, **image_picker** for photos
- **shared_preferences** for the session, **flutter_dotenv** for config
- **lottie** animations on onboarding

## 📁 Project structure

```
lib/
├── auth/           # Onboarding, login, registration
├── utama/          # Signed-in app: dashboard, inventory, account, notifications
├── pemeliharaan/   # QR scan, inspection forms, SOP modules, add item
├── model/          # JSON models (User, InventoryItem, Barang, Ringkasan)
├── config/         # Backend URL from .env
├── core/           # Colors & date helpers
└── widgets/        # Shared UI components
```

## 🚀 Getting started

**Requirements:** Flutter SDK (Dart ≥ 3.8), Android Studio with an emulator, and the Laravel backend running.

```bash
git clone https://github.com/zuralazu/TSA-Pemeliharaan-Mobile.git
cd TSA-Pemeliharaan-Mobile
cp .env.example .env      # then set LOCAL_SERVER to your backend URL
flutter pub get
flutter run
```

> 💡 Running the backend on the same laptop? From the Android emulator, use `LOCAL_SERVER=http://10.0.2.2:8000`.

**Checks** (analyzer + tests):

```bash
flutter analyze
flutter test
```

## 📚 Documentation

More detailed guides live in [`docs/`](docs/README.md): how to run the app, project structure, environment config, domain model, and app flows. To contribute, see [CONTRIBUTING.md](CONTRIBUTING.md).

---

<div align="center">

Built by **[Azzura](https://github.com/zuralazu)** · Politeknik Caltex Riau

</div>

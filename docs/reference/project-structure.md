# Project structure

The app is a Flutter project. `lib/main.dart` loads configuration, checks the saved login session, and creates the root app.

| Path | Responsibility |
|---|---|
| `lib/auth/` | Onboarding, login, and registration screens. |
| `lib/utama/` | Signed-in dashboard, inventory, notifications, account pages, and company information. |
| `lib/pemeliharaan/` | SOP pages, QR scanning, and inspection reports. |
| `lib/supervisor/` | Supervisor umum screens: barang form and QR dialog, inspektor accounts, report validation, company identity, and their shared form widgets. |
| `lib/pemeliharaan/widgets/` | Inspection preview, scanner overlay, and APAR/Hydrant form fields. |
| `lib/model/` | JSON-backed user, inventory, item, and dashboard summary models. |
| `lib/config/` | Environment access through `Env.baseUrl`. |
| `lib/core/` | `Api` HTTP client, `Session` storage, date formatting, the app theme (`theme.dart`), and motion components (`motion.dart`). |
| `lib/widgets/common/` | Shared information dialog and gradient button. |
| `test/` | Flutter widget tests. |
| `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` | Flutter platform runners and native project settings. |

Feature screens own most of their HTTP requests and loading/error state. Shared presentation widgets live beside their feature or under `lib/widgets/common/`.

## Visual style

The app follows a clean iOS-like style. `temaAplikasi()` in `lib/core/theme.dart` sets the palette (`Warna`), text styles (`Teks`), Plus Jakarta Sans from `assets/fonts/`, Cupertino page transitions, and no Android ripple. `ScrollIos` gives bouncing scroll on every platform. `lib/core/motion.dart` holds the reusable motion and layout pieces:

| Component | Use |
|---|---|
| `Tekan` | Scale down and haptic tick on press, in place of a ripple. |
| `Muncul` | Fade and slide in; give list items an increasing `urutan` for a staggered entrance. |
| `AngkaNaik` | Number that counts up from 0. |
| `GantiHalus` | Fade-through when swapping content, such as dashboard tabs. |
| `KartuIos`, `IkonKotak` | White rounded card with a soft shadow, and a tinted icon tile. |
| `NavKaca` | Floating blurred tab bar with a sliding active pill. |
| `JudulBesar`, `JudulBagian` | Large page title and section header. |

Open pages with `CupertinoPageRoute` so they slide in and support swipe-back.

# Project structure

The app is a Flutter project. `lib/main.dart` loads configuration, checks the saved login session, and creates the root app.

| Path | Responsibility |
|---|---|
| `lib/auth/` | Onboarding, login, and registration screens. |
| `lib/utama/` | Signed-in dashboard, inventory, notifications, account pages, and company information. |
| `lib/pemeliharaan/` | Modul tab and SOP checklists, QR scanning, and inspection reports. |
| `lib/supervisor/` | Supervisor umum screens: barang form and QR sheet, inspektor accounts, report validation, company identity, and maintenance tickets (`pemeliharaan_page.dart` for the list, the request sheet, and shared ticket widgets; `tiket_page.dart` for one ticket). |
| `lib/pemeliharaan/widgets/` | Inspection preview and scanner overlay. |
| `lib/model/` | JSON-backed user, inventory, item, and dashboard summary models. |
| `lib/config/` | Environment access through `Env.baseUrl` and `Env.devKunci`. |
| `lib/dev/` | Debug-only tools: the quick account switch (`ganti_akun_dev.dart`). |
| `lib/core/` | `Api` HTTP client, `Session` storage, local phone notifications (`notif_lokal.dart`), date formatting, the app theme (`theme.dart`), motion components (`motion.dart`), and shared UI components (`ui.dart`). |
| `lib/widgets/common/` | `InfoDialog` alerts used by the scanner. |
| `test/` | Flutter widget tests. |
| `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` | Flutter platform runners and native project settings. |

Feature screens own most of their HTTP requests and loading/error state. Shared presentation widgets live in `lib/core/ui.dart`, beside their feature, or under `lib/widgets/common/`.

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

`lib/core/ui.dart` holds shared screen pieces:

| Component | Use |
|---|---|
| `showPesan`, `jalankan`, `konfirmasi` | Toast at the top of the root overlay (visible above sheets and dialogs), API call with error handling, and Cupertino confirm dialog. |
| `dekorasiInput`, `Isian`, `IsianSandi`, `validasiSandiBaru` | Text fields, password field with show/hide, and the 8-character rule. |
| `TombolSimpan`, `TombolSekunder` | Primary button with loading state, and outlined secondary button. |
| `GrupIos`, `BarisMenu`, `BarisInfo` | Grouped settings-style list, tappable row, and label/value row. |
| `PilihanPil` | Single-choice pills, optionally colored per option (for example `Warna.kondisi`). |
| `KartuInfo`, `AvatarInisial`, `KeadaanKosong` | Hint card, initials avatar, and empty or error state. |

Open pages with `CupertinoPageRoute` so they slide in and support swipe-back.

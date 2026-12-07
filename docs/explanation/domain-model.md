# App domain and data model

APK Tracker manages fire-protection equipment and its inspection reports. APAR and Hydrant equipment share inventory and inspection flows, with type-specific fields in the report form.

## Feature areas

| Area | What it owns |
|---|---|
| `auth` | Onboarding, login, and account registration. Login stores the returned user and token in `SharedPreferences`. |
| `utama` | The signed-in app: dashboard summary, inventory list and detail, notifications, account management, and company information. |
| `pemeliharaan` | Static SOP guidance, QR-based item lookup, due-date preview, inspection reports, and adding inventory. |
| `supervisor` | Supervisor umum screens: barang form with QR, inspektor accounts, report validation, and company identity. |
| `model` | JSON conversions for `User` (with its `Perusahaan`), `InventoryItem`, `Barang`, `RingkasanDashboard`, and its type subtotals. |
| `config` | `Env.baseUrl`, read from the `LOCAL_SERVER` dotenv key. |
| `core` | `Api` (shared HTTP client that adds the base URL and token and raises `ApiException`), `Session` (stored login), colors, and date formatting. |
| `widgets` | Common section heading, information dialog, and gradient button. |

`lib/main.dart` owns app startup and the initial session check. A stored session opens the dashboard if its login timestamp is less than 15 minutes old. Otherwise, startup clears expired session data and shows onboarding.

## Equipment and inspections

The QR flow reads an equipment identifier and requests its item data. APAR and Hydrant items open a preview. The user can continue only when the backend marks the inspection as due. The report form loads the last report, then submits shared fields and equipment-specific fields. It can also attach a photo.

`InventoryItem` represents rows in the inventory list. `Barang` maps a wider equipment record. `RingkasanDashboard` represents the dashboard totals and optional APAR and Hydrant subtotals. These are JSON models, not a local database schema.

## Session and API access

New and refactored screens call the backend through `Api` in `lib/core/api.dart`, which reads the bearer token, builds `${Env.baseUrl}/api/...` URLs, and turns failed responses into `ApiException` with a user-facing message. Some older inspection screens still call `http` directly. `Session` in `lib/core/session.dart` stores and reads the logged-in user.

Report photos, company logos, and QR images are files on the backend's public disk, served from `${Env.baseUrl}/storage/...`. The API returns ready-to-use `foto_url`, `foto_instansi_url`, and `qr_code_url` fields.

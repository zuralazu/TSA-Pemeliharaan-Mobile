# App flows

## Startup and login

`main()` loads `.env` and starts `AplikasiSaya`. The root widget reads `user_data` and `login_timestamp` from `SharedPreferences`. A session younger than 15 minutes opens `DasborHalaman`; otherwise, the app clears expired session keys and checks `intro_seen`. A new unauthenticated installation sees a four-page introduction with a local Lottie fire and QR scan animation, equipment inventory, QR inspections, and inspection reports. The last page offers Register and Login. Choosing either action or skipping the intro stores `intro_seen`; later unauthenticated launches open the Register/Login entry page directly. Register collects the company's identity and logo in the first step, then supervisor credentials in the second, and submits multipart data (`nama_instansi`, `lokasi_instansi`, `no_hp`, `nama_kontak`, `foto_instansi`) to `${Env.baseUrl}/api/register`. The backend always creates a `supervisor_umum` account. A successful registration returns to Login. Login and Register each link to the other. Login posts credentials to `/api/login-android`, stores the returned user (including its `perusahaan` identity) and token through `Session`, and opens the dashboard. Only `supervisor_umum` and `inspektor` accounts can log in to the app.

## Roles and company data

The app is sold to outside companies. A company registers as one `supervisor_umum` account, then creates `inspektor` accounts for its staff. The backend limits every barang, QR code, report, and notification to the logged-in user's company. Internal PT Tunas Siak Anugrah inspectors have no company; they see PT TSA equipment, and the TSA web validates their reports.

| Role | Bottom navigation | Can do |
|---|---|---|
| `supervisor_umum` | Beranda, Inventory, Laporan, Inspektor, Profil | Add, edit, and delete APAR/HYDRANT barang with the same fields as the TSA web (jenis, media, merek, ukuran, berat, jumlah, satuan, kondisi) plus lokasi; the backend generates one QR per unit (`{id_barang}-001`, `-002`, ...), manage inspektor accounts, edit the company identity, view reports and accept or reject pending ones. Cannot inspect. |
| `inspektor` | Beranda, Inventory, Scan, Modul, Profil | Scan QR codes and submit inspection reports. |

Inventory lists one card per QR unit. Inspection status and the last report are tracked per unit, while kondisi belongs to the barang. Older TSA data stores APAR/HYDRANT in `tipe_barang` instead of `tipe_barang_kategori`; the backend reads both.

Hydrant inspection options must match the backend rules: tekanan air `Good`/`Low`/`Bad`, katup `Good`/`Bad`/`Stuck`, selang `Good`/`Bad`/`Crack`.

Supervisor umum screens live in `lib/supervisor/`. "Tentang Perusahaan" shows the company's own identity from `/api/user`; for internal TSA inspectors it shows the PT TSA profile.

## Dashboard and inventory

The dashboard loads the saved user and requests the equipment summary. Its quick actions depend on the role. Its bottom navigation switches between the dashboard, inventory, and account views. Other navigation slots open QR scanning and the SOP module pages. The inventory list requests `/api/barangs`, filters by name or identification number, and opens an item detail page. The detail page loads equipment data and the latest inspection.

## QR inspection

The scanner reads an equipment identifier, checks the saved role, and requests the matching item. The preview offers inspection only when the backend says the inspection is due. The report form loads the latest report and submits the common report fields, APAR or Hydrant fields, and an optional photo as multipart data. On success, it returns to the dashboard.

The SOP module pages are a separate reference flow. They show hard-coded APAR or Hydrant steps and do not submit inspection reports.

## Development-only transport behavior

`lib/main.dart` accepts invalid TLS certificates through `MyHttpOverrides` only in debug builds. Profile and release builds use the normal certificate checks.

# App flows

## Startup and login

`main()` loads `.env` and starts `AplikasiSaya`. The root widget reads `user_data` and `login_timestamp` from `SharedPreferences`. A session younger than 15 minutes opens `DasborHalaman`; otherwise, the app clears expired session keys and checks `intro_seen`. A new unauthenticated installation sees a four-page introduction with a local Lottie fire and QR scan animation, equipment inventory, QR inspections, and inspection reports. The last page offers Register and Login. Choosing either action or skipping the intro stores `intro_seen`; later unauthenticated launches open the Register/Login entry page directly. Register collects the company's identity and logo in the first step, then the supervisor's password in the second (the company email is the login; the backend derives the display username from it), and submits multipart data (`nama_instansi`, `lokasi_instansi`, `no_hp`, `nama_kontak`, `foto_instansi`) to `${Env.baseUrl}/api/register`. The backend always creates a `supervisor_umum` account. A successful registration returns to Login. Login and Register each link to the other. Login posts the email and password to `/api/login-android`, stores the returned user (including its `perusahaan` identity) and token through `Session`, and opens the dashboard. Only `supervisor_umum` and `inspektor` accounts can log in to the app.

New passwords (registration, inspektor accounts, password change) need at least 8 characters; the backend enforces this through `User::PASSWORD_RULES`. Changing a password from Profil sends the current password as `current_password`. Logout calls `Session.keluar()`, which revokes the token through `/api/logout` and removes only the session keys, so the intro does not show again.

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

The dashboard loads the saved user and requests the equipment summary. Its quick actions depend on the role. Its bottom navigation switches between tabs; for an inspektor, Scan opens the QR scanner and Modul is a tab with SOP checklists. The inventory list requests `/api/barangs`, filters by name or identification number, and opens an item detail page. The detail page loads equipment data and the latest inspection.

## QR inspection

The scanner reads an equipment identifier, checks the saved role, and requests the matching item. The preview offers inspection only when the backend says the inspection is due; a unit whose latest report was rejected is due again. The report form shows the latest report as a reference only, with the supervisor's rejection note when it was rejected; it does not prefill answers, so every inspection is checked again. It tracks how many required fields are filled and submits the common report fields, APAR or Hydrant component fields, and an optional photo as multipart data. On success, it returns to the dashboard.

A unit with an open maintenance ticket is never due. The preview says the unit is being maintained, and the backend rejects a report for it. When the ticket finishes, the unit becomes due again for a re-inspection.

The Modul tab is a separate reference flow. It shows hard-coded APAR or Hydrant steps as a checklist that resets when closed, and does not submit inspection reports.

## Maintenance

Maintenance covers refill (Isi Ulang), replacement (Ganti), and repair (Perbaikan) of one unit. Each unit has at most one open ticket. A ticket is created in two ways:

- From an accepted report. Accepting a report is verification only. When its action is Isi Ulang, Ganti, Repair, or Broken, the unit becomes Perlu tindakan and the app offers to request maintenance right away. The supervisor umum can also do it later from the Perlu diajukan tab of `PemeliharaanPage`, the report sheet, or the unit's detail page. The request sheet takes the work type from the report and asks who does it, Mandiri or TSA.
- Manually: the supervisor umum taps Ajukan Pemeliharaan on a unit's detail page, for example after an expiry reminder.

The work follows one of two paths:

- **Mandiri:** the company does the work. The supervisor umum opens the ticket, taps Tandai Selesai, and attaches a proof photo. Isi Ulang also needs the refill and expiry dates.
- **TSA:** PT TSA schedules, starts, and finishes the ticket on the web page `/supervisor/tiket-pemeliharaan`. The supervisor umum then confirms the result or files a complaint, which sends the ticket back to TSA.

Switching rules: Mandiri to TSA is allowed while the company is working on it, with a required reason picked from quick choices (Alat/bahan kurang, Tidak aman dikerjakan sendiri) or typed under Lainnya. TSA to Mandiri is direct only while the ticket is `Menunggu TSA`. Once TSA has scheduled it, the supervisor umum can only send a cancellation request with a reason; TSA approves it (the ticket moves to Mandiri) or rejects it with a note on the web, and cannot start the ticket until it answers. A finished ticket sets the unit's condition to `baik` and stores its refill and expiry dates. The backend sends an expiry reminder 30 days before the expiry date.

The dashboard's Pemeliharaan card opens `PemeliharaanPage`, which lists units waiting for a request, open tickets, and finished tickets; `TiketPage` shows one ticket and its actions. The inventory list shows a unit's status (Perlu tindakan or Dalam pemeliharaan) in place of its equipment type, and the detail page shows the open ticket.

## Pending report badge and notification

For the supervisor umum, `DasborHalaman` polls `GET /supervisor-umum/laporan/menunggu` every 30 seconds and when the app resumes. The count shows as a red badge on the Laporan tab. When a newer pending report appears, `NotifLokal` (`lib/core/notif_lokal.dart`, flutter_local_notifications) shows a phone notification; tapping it opens the Laporan tab. There is no Firebase yet, so notifications appear only while the app process is alive (foreground or background), not after Android kills it.

## Development-only account switch

Debug builds whose `.env` has `DEV_MASUK_KUNCI` show "Masuk cepat (dev)" on Login and "Ganti akun (dev)" on Profil (`lib/dev/ganti_akun_dev.dart`). It lists every supervisor umum and inspektor account and logs in as one without a password through the backend's local-only `/api/dev/...` routes. Release builds never show it.

## Development-only transport behavior

`lib/main.dart` accepts invalid TLS certificates through `MyHttpOverrides` only in debug builds. Profile and release builds use the normal certificate checks.

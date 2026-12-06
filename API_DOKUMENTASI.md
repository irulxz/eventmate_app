# Dokumentasi Lengkap REST API — EventMate

Dokumentasi ini disusun berdasarkan implementasi aktual pada `routes/api.php`, Controller, Model, Middleware, dan Seeder di proyek **EventMate REST API** (Laravel 12 + MySQL + Laravel Sanctum).

- **Base URL (Lokal):** `http://localhost:8000` (atau `http://127.0.0.1:8000`)
- **Prefix API:** `/api`
- **Header Wajib yang Disarankan:**
  - `Accept: application/json` (agar Laravel selalu mengembalikan respons JSON termasuk saat validasi gagal)
  - `Content-Type: application/json` (untuk request JSON; gunakan `multipart/form-data` untuk endpoint yang mengunggah file `avatar` atau `poster`)

---

## 1. Cara Autentikasi

API ini menggunakan **Laravel Sanctum (Personal Access Token)** dengan mekanisme **Bearer Token**:

1. Lakukan request ke `POST /api/register` atau `POST /api/login` menggunakan `email` dan `password`.
2. Server akan mengembalikan `data.token` (string token Sanctum) dan `data.token_type` (`"Bearer"`).
3. Untuk mengakses endpoint yang terproteksi (`auth:sanctum`), kirim token tersebut pada HTTP Request Header:
   ```http
   Authorization: Bearer <token>
   Accept: application/json
   ```
4. Untuk mengakhiri sesi, panggil `POST /api/logout` yang akan menghapus `currentAccessToken` yang sedang digunakan.
5. **Hak Akses (Role):**
   - **Publik:** Dapat diakses tanpa token (`register`, `login`, `GET /api/categories`, `GET /api/categories/{category}`, `GET /api/items`, `GET /api/items/{item}`).
   - **Authenticated (User & Admin):** Wajib mengirim token Bearer valid.
   - **Admin Only:** Wajib mengirim token Bearer milik user dengan `role === 'admin'` (diverifikasi oleh `AdminMiddleware` alias `admin`). Jika user dengan `role === 'user'` mengakses endpoint `/api/admin/*`, server mengembalikan status `403 Forbidden`.

---

## 2. Akun Percobaan (DatabaseSeeder)

Berdasarkan `database/seeders/DatabaseSeeder.php`, berikut akun bawaan hasil seeding:

| Role | Nama | Email | Password | NIM | Phone |
|---|---|---|---|---|---|
| `admin` | Admin EventMate | `admin@eventmate.test` | `password123` | `null` | `081234567890` |
| `user` | Muhammad Nurul Mudzakkir | `mudzakkir@eventmate.test` | `password123` | `2495114014` | `082111222333` |
| `user` | Mochamad Basa | `basa@eventmate.test` | `password123` | `2495114005` | `082222333444` |
| `user` | Bowie Al-Ghoffar | `bowie@eventmate.test` | `password123` | `2495114011` | `082333444555` |

---

## 3. Format Umum Respons

### A. Respons Sukses
Hampir seluruh endpoint mengembalikan struktur JSON standar berikut:
```json
{
  "success": true,
  "message": "Pesan deskriptif hasil operasi",
  "data": {}
}
```
> **Catatan khusus:**
> - Endpoint tanpa payload `data` (`POST /api/logout`, `DELETE /api/admin/categories/{category}`, `DELETE /api/admin/items/{item}`, `POST /api/notifications/read-all`) hanya mengembalikan `success` dan `message`.
> - Endpoint `POST /api/admin/notifications/broadcast` (jika mengirim ke peserta event atau semua user) mengembalikan `success`, `message`, dan `recipient_count`.

### B. Respons Error Standar

1. **401 Unauthorized (Belum Login / Token Tidak Valid)** — dari `bootstrap/app.php`:
   ```json
   {
     "success": false,
     "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
   }
   ```
2. **403 Forbidden (Bukan Admin)** — dari `AdminMiddleware`:
   ```json
   {
     "success": false,
     "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin."
   }
   ```
   *(Catatan: Untuk kepemilikan resource pada `TransactionController` dan `NotificationController`, pesan 403-nya adalah `"Akses ditolak"`).*
3. **422 Unprocessable Entity (Validasi Input Laravel `$request->validate`)**:
   ```json
   {
     "message": "The email has already been taken.",
     "errors": {
       "email": [
         "The email has already been taken."
       ]
     }
   }
   ```
4. **422 Unprocessable Entity (Validasi Logika Bisnis Custom)**:
   ```json
   {
     "success": false,
     "message": "Pesan alasan penolakan bisnis"
   }
   ```
5. **404 Not Found (Route Model Binding tidak ditemukan)**:
   ```json
   {
     "message": "No query results for model [App\\Models\\Item] 999"
   }
   ```

---

## 4. Daftar Endpoint

### Ringkasan Rute (`routes/api.php`)
- **Auth & Profil:** `POST /api/register`, `POST /api/login`, `POST /api/logout`, `GET /api/profile`, `POST /api/profile`
- **Dashboard:** `GET /api/dashboard`
- **Kategori:** `GET /api/categories`, `GET /api/categories/{category}`, `POST /api/admin/categories`, `PUT /api/admin/categories/{category}`, `DELETE /api/admin/categories/{category}`
- **Kegiatan (Items):** `GET /api/items`, `GET /api/items/{item}`, `POST /api/admin/items`, `POST /api/admin/items/{item}`, `PUT /api/admin/items/{item}`, `DELETE /api/admin/items/{item}`
- **Transaksi Pendaftaran & Kehadiran:** `GET /api/transactions`, `POST /api/transactions`, `GET /api/transactions/{transaction}`, `POST /api/transactions/{transaction}/cancel`, `POST /api/admin/transactions/{transaction}/verify`, `PATCH /api/admin/transaction-details/{detail}/attendance`
- **Notifikasi:** `GET /api/notifications`, `PATCH /api/notifications/{notification}/read`, `POST /api/notifications/read-all`, `POST /api/admin/notifications/broadcast`

---

### A. Auth & Profil

#### 1. Register Akun Baru
- **Method & Path:** `POST /api/register`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `name` | `required\|string\|max:100` | Nama lengkap peserta |
  | `email` | `required\|string\|email\|max:100\|unique:users,email` | Email unik |
  | `password` | `required\|string\|min:6` | Password minimal 6 karakter |
  | `phone` | `nullable\|string\|max:20` | Nomor HP/WhatsApp (opsional) |
  | `nim` | `nullable\|string\|max:30` | NIM mahasiswa (opsional) |
  *(Role otomatis diset menjadi `"user"` oleh server).*

- **Contoh Respons Sukses (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Registrasi berhasil",
    "data": {
      "user": {
        "name": "Budi Santoso",
        "email": "budi@eventmate.test",
        "phone": "081234567890",
        "nim": "2495114020",
        "role": "user",
        "updated_at": "2026-12-02T08:00:00.000000Z",
        "created_at": "2026-12-02T08:00:00.000000Z",
        "id": 5
      },
      "token": "1|xYzAbCdEfGhIjKlMnOpQrStUvWxYz1234567890",
      "token_type": "Bearer"
    }
  }
  ```
- **Contoh Respons Error (`422 Unprocessable Entity`):**
  ```json
  {
    "message": "The email has already been taken. (and 1 more error)",
    "errors": {
      "email": ["The email has already been taken."],
      "password": ["The password field must be at least 6 characters."]
    }
  }
  ```

---

#### 2. Login Pengguna
- **Method & Path:** `POST /api/login`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `email` | `required\|string\|email` | Email terdaftar |
  | `password` | `required\|string` | Password akun |

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Login berhasil",
    "data": {
      "user": {
        "id": 1,
        "name": "Admin EventMate",
        "email": "admin@eventmate.test",
        "phone": "081234567890",
        "nim": null,
        "role": "admin",
        "avatar": null,
        "created_at": "2026-11-29T03:41:24.000000Z",
        "updated_at": "2026-11-29T03:41:24.000000Z"
      },
      "token": "2|AbCdEfGhIjKlMnOpQrStUvWxYz0987654321",
      "token_type": "Bearer"
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized` - Kredensial Salah):**
  ```json
  {
    "success": false,
    "message": "Email atau password salah"
  }
  ```
- **Contoh Respons Error (`422 Unprocessable Entity` - Format Input Salah):**
  ```json
  {
    "message": "The email field must be a valid email address.",
    "errors": {
      "email": ["The email field must be a valid email address."]
    }
  }
  ```

---

#### 3. Logout Pengguna
- **Method & Path:** `POST /api/logout`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Parameter / Body:** Tidak ada.

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Logout berhasil"
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

#### 4. Lihat Profil Pengguna
- **Method & Path:** `GET /api/profile`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Parameter / Body:** Tidak ada.

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Detail profil berhasil dimuat",
    "data": {
      "id": 2,
      "name": "Muhammad Nurul Mudzakkir",
      "email": "mudzakkir@eventmate.test",
      "phone": "082111222333",
      "nim": "2495114014",
      "role": "user",
      "avatar": null,
      "created_at": "2026-11-29T03:41:24.000000Z",
      "updated_at": "2026-11-29T03:41:24.000000Z"
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

#### 5. Perbarui Profil & Upload Avatar
- **Method & Path:** `POST /api/profile`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Body Request (`multipart/form-data` atau `application/json` jika tanpa file):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `name` | `sometimes\|required\|string\|max:100` | Nama baru (jika dikirim, tidak boleh kosong) |
  | `phone` | `nullable\|string\|max:20` | Nomor telepon baru |
  | `nim` | `nullable\|string\|max:30` | NIM baru |
  | `password` | `nullable\|string\|min:6` | Password baru (minimal 6 karakter) |
  | `avatar` | `nullable\|image\|mimes:jpeg,png,jpg,webp\|max:2048` | File foto profil (maksimal 2MB / 2048 KB), disimpan ke disk `public` folder `avatars` |

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Profil berhasil diperbarui",
    "data": {
      "id": 2,
      "name": "Muhammad Nurul Mudzakkir",
      "email": "mudzakkir@eventmate.test",
      "phone": "08999999999",
      "nim": "2495114014",
      "role": "user",
      "avatar": "avatars/AbCdEf123456.jpg",
      "created_at": "2026-11-29T03:41:24.000000Z",
      "updated_at": "2026-12-02T08:15:00.000000Z"
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized` & `422 Unprocessable Entity`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `422`:
    ```json
    {
      "message": "The avatar field must be an image.",
      "errors": {
        "avatar": ["The avatar field must be an image."]
      }
    }
    ```

---

### B. Dashboard

#### 6. Ringkasan Dashboard (Menyesuaikan Role)
- **Method & Path:** `GET /api/dashboard`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Parameter / Body:** Tidak ada.

- **Contoh Respons Sukses untuk Role `admin` (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Dashboard admin berhasil dimuat",
    "data": {
      "role": "admin",
      "statistics": {
        "total_events": 3,
        "pending_registrations": 1,
        "approved_registrations": 1,
        "open_events": 3,
        "finished_events": 0,
        "total_participants": 3
      },
      "recent_registrations": [
        {
          "id": 2,
          "user_id": 3,
          "verified_by": null,
          "registration_code": "EVT-WKS002",
          "registered_at": "2026-11-28T22:41:24.000000Z",
          "status": "pending",
          "notes": "Sudah menginstall Flutter SDK di laptop.",
          "admin_note": null,
          "verified_at": null,
          "user": { "id": 3, "name": "Mochamad Basa", "email": "basa@eventmate.test" },
          "details": [
            {
              "id": 2,
              "transaction_id": 2,
              "item_id": 2,
              "attendance_status": "belum_hadir",
              "checkin_at": null,
              "item": { "id": 2, "title": "Workshop Hands-on Flutter & REST API Laravel" }
            }
          ]
        }
      ],
      "upcoming_events": [
        {
          "id": 1,
          "category_id": 1,
          "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
          "event_date": "2026-12-09T00:00:00.000000Z",
          "status": "open",
          "category": { "id": 1, "name": "Seminar" }
        }
      ]
    }
  }
  ```

- **Contoh Respons Sukses untuk Role `user` (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Dashboard pengguna berhasil dimuat",
    "data": {
      "role": "user",
      "unread_notifications": 1,
      "categories": [
        {
          "id": 1,
          "name": "Seminar",
          "description": "Kegiatan seminar akademik, teknologi, dan kewirausahaan.",
          "items_count": 1
        }
      ],
      "upcoming_events": [
        {
          "id": 1,
          "category_id": 1,
          "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
          "event_date": "2026-12-09T00:00:00.000000Z",
          "quota": 100,
          "remaining_quota": 99,
          "status": "open",
          "category": { "id": 1, "name": "Seminar" }
        }
      ],
      "active_registrations": [
        {
          "id": 1,
          "user_id": 2,
          "registration_code": "EVT-SEM001",
          "status": "approved",
          "details": [
            {
              "id": 1,
              "transaction_id": 1,
              "item_id": 1,
              "attendance_status": "belum_hadir",
              "item": {
                "id": 1,
                "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
                "category": { "id": 1, "name": "Seminar" }
              }
            }
          ]
        }
      ]
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

### C. Kategori Kegiatan (`categories`)

#### 7. Daftar Semua Kategori
- **Method & Path:** `GET /api/categories`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Pagination / Search / Filter:** Tidak menggunakan pagination (mengembalikan seluruh array kategori dengan `items_count`).
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Daftar kategori berhasil dimuat",
    "data": [
      {
        "id": 1,
        "name": "Seminar",
        "description": "Kegiatan seminar akademik, teknologi, dan kewirausahaan.",
        "created_at": "2026-11-29T03:41:24.000000Z",
        "updated_at": "2026-11-29T03:41:24.000000Z",
        "items_count": 1
      }
    ]
  }
  ```

---

#### 8. Detail Kategori Beserta Kegiatannya
- **Method & Path:** `GET /api/categories/{category}`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Path Parameter:** `{category}` — ID kategori (integer).
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Detail kategori berhasil dimuat",
    "data": {
      "id": 1,
      "name": "Seminar",
      "description": "Kegiatan seminar akademik, teknologi, dan kewirausahaan.",
      "created_at": "2026-11-29T03:41:24.000000Z",
      "updated_at": "2026-11-29T03:41:24.000000Z",
      "items": [
        {
          "id": 1,
          "category_id": 1,
          "created_by": 1,
          "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
          "location": "Auditorium Gedung Terpadu Lt. 3",
          "event_date": "2026-12-09T00:00:00.000000Z",
          "start_time": "09:00:00",
          "end_time": "12:00:00",
          "quota": 100,
          "registration_deadline": "2026-12-07T00:00:00.000000Z",
          "poster": null,
          "status": "open"
        }
      ]
    }
  }
  ```
- **Contoh Respons Error (`404 Not Found`):**
  ```json
  {
    "message": "No query results for model [App\\Models\\Category] 999"
  }
  ```

---

#### 9. Tambah Kategori Baru (Admin)
- **Method & Path:** `POST /api/admin/categories`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `name` | `required\|string\|max:100\|unique:categories,name` | Nama kategori unik |
  | `description` | `nullable\|string` | Deskripsi kategori (opsional) |

- **Contoh Respons Sukses (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Kategori berhasil ditambahkan",
    "data": {
      "name": "Webinar & Talkshow",
      "description": "Kegiatan webinar daring dan bincang santai.",
      "updated_at": "2026-12-02T08:20:00.000000Z",
      "created_at": "2026-12-02T08:20:00.000000Z",
      "id": 4
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin." }`
  - `422`:
    ```json
    {
      "message": "The name has already been taken.",
      "errors": {
        "name": ["The name has already been taken."]
      }
    }
    ```

---

#### 10. Perbarui Kategori (Admin)
- **Method & Path:** `PUT /api/admin/categories/{category}`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{category}` — ID kategori.
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `name` | `required\|string\|max:100\|unique:categories,name,{id}` | Nama kategori (wajib, unik kecuali milik sendiri) |
  | `description` | `nullable\|string` | Deskripsi kategori |

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Kategori berhasil diperbarui",
    "data": {
      "id": 4,
      "name": "Webinar & Workshop",
      "description": "Deskripsi baru",
      "created_at": "2026-12-02T08:20:00.000000Z",
      "updated_at": "2026-12-02T08:25:00.000000Z"
    }
  }
  ```
- **Contoh Respons Error:** `401`, `403`, `422` (validasi `name`), `404` (ID tidak ada).

---

#### 11. Hapus Kategori (Admin)
- **Method & Path:** `DELETE /api/admin/categories/{category}`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{category}` — ID kategori.
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Kategori berhasil dihapus"
  }
  ```
- **Contoh Respons Error:** `401`, `403`, `404`.

---

### D. Kegiatan Kampus (`items`)

#### 12. Daftar Kegiatan (Search, Filter, Sort, & Pagination)
- **Method & Path:** `GET /api/items`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Query Parameter (Semua Opsional):**
  | Parameter | Tipe | Keterangan |
  |---|---|---|
  | `search` | string | Mencari pada kolom `title`, `speaker`, atau `location` (`LIKE %search%`) |
  | `category_id` | integer | Filter berdasarkan ID kategori |
  | `status` | string | Filter status: `draft`, `open`, `closed`, `finished`, `cancelled` |
  | `event_date` | date (`YYYY-MM-DD`) | Filter tanggal pelaksanaan (`whereDate('event_date', ...)`) |
  | `sort_by` | string | Kolom pengurutan (default: `event_date`) |
  | `sort_order` | string | Arah pengurutan: `asc` atau `desc` (default: `asc`) |
  | `per_page` | integer | Jumlah data per halaman (default: `10`) |
  | `page` | integer | Nomor halaman (default: `1`) |

- **Format Pagination & Contoh Respons Sukses (`200 OK`):**
  Menggunakan paginator standar Laravel (`->paginate($perPage)`), dengan tambahan field computed `approved_count` dan `remaining_quota` pada setiap objek item:
  ```json
  {
    "success": true,
    "message": "Daftar kegiatan berhasil dimuat",
    "data": {
      "current_page": 1,
      "data": [
        {
          "id": 2,
          "category_id": 2,
          "created_by": 1,
          "title": "Workshop Hands-on Flutter & REST API Laravel",
          "description": "Praktik langsung integrasi REST API Laravel dengan frontend Flutter.",
          "speaker": "Rian Pratama, S.Kom. (Senior Mobile Engineer)",
          "location": "Lab Komputer 2",
          "event_date": "2026-12-13T00:00:00.000000Z",
          "start_time": "13:00:00",
          "end_time": "16:30:00",
          "quota": 40,
          "registration_deadline": "2026-12-11T00:00:00.000000Z",
          "poster": null,
          "status": "open",
          "created_at": "2026-11-29T03:41:24.000000Z",
          "updated_at": "2026-11-29T03:41:24.000000Z",
          "approved_count": 0,
          "remaining_quota": 40,
          "category": {
            "id": 2,
            "name": "Workshop",
            "description": "Pelatihan dan lokakarya teknis hands-on."
          },
          "creator": {
            "id": 1,
            "name": "Admin EventMate",
            "email": "admin@eventmate.test",
            "role": "admin"
          }
        }
      ],
      "first_page_url": "http://localhost:8000/api/items?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/items?page=1",
      "links": [
        { "url": null, "label": "&laquo; Previous", "active": false },
        { "url": "http://localhost:8000/api/items?page=1", "label": "1", "active": true },
        { "url": null, "label": "Next &raquo;", "active": false }
      ],
      "next_page_url": null,
      "path": "http://localhost:8000/api/items",
      "per_page": 10,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
  ```

---

#### 13. Detail Kegiatan
- **Method & Path:** `GET /api/items/{item}`
- **Akses:** Publik (Tidak perlu header `Authorization`)
- **Path Parameter:** `{item}` — ID kegiatan.
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Detail kegiatan berhasil dimuat",
    "data": {
      "id": 1,
      "category_id": 1,
      "created_by": 1,
      "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
      "description": "Membahas tren terkini pemanfaatan Artificial Intelligence pada ekosistem aplikasi mobile.",
      "speaker": "Dr. Eng. Hendra Wijaya, M.Kom.",
      "location": "Auditorium Gedung Terpadu Lt. 3",
      "event_date": "2026-12-09T00:00:00.000000Z",
      "start_time": "09:00:00",
      "end_time": "12:00:00",
      "quota": 100,
      "registration_deadline": "2026-12-07T00:00:00.000000Z",
      "poster": null,
      "status": "open",
      "approved_count": 1,
      "remaining_quota": 99,
      "category": { "id": 1, "name": "Seminar" },
      "creator": { "id": 1, "name": "Admin EventMate", "email": "admin@eventmate.test", "role": "admin" }
    }
  }
  ```
- **Contoh Respons Error (`404 Not Found`):**
  ```json
  {
    "message": "No query results for model [App\\Models\\Item] 999"
  }
  ```

---

#### 14. Tambah Kegiatan Baru + Upload Poster (Admin)
- **Method & Path:** `POST /api/admin/items`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Body Request (`multipart/form-data` untuk upload poster, atau `application/json` jika tanpa poster):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `category_id` | `required\|exists:categories,id` | ID kategori yang valid |
  | `title` | `required\|string\|max:150` | Judul kegiatan |
  | `description` | `nullable\|string` | Deskripsi kegiatan |
  | `speaker` | `nullable\|string\|max:100` | Nama pembicara / narasumber |
  | `location` | `required\|string\|max:150` | Lokasi pelaksanaan |
  | `event_date` | `required\|date` | Tanggal acara (`YYYY-MM-DD`) |
  | `start_time` | `required` | Jam mulai (mis. `09:00` atau `09:00:00`) |
  | `end_time` | `nullable` | Jam selesai |
  | `quota` | `required\|integer\|min:1` | Kuota maksimal peserta (minimal 1) |
  | `registration_deadline` | `required\|date\|before_or_equal:event_date` | Batas akhir pendaftaran (tidak boleh melebihi `event_date`) |
  | `status` | `nullable\|in:draft,open,closed,finished,cancelled` | Default otomatis `'open'` jika tidak dikirim |
  | **`poster`** | `nullable\|image\|mimes:jpeg,png,jpg,webp\|max:2048` | **Nama field upload file poster** (maks 2MB, disimpan di `storage/app/public/posters`) |

- **Contoh Respons Sukses (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Kegiatan berhasil dibuat",
    "data": {
      "category_id": "1",
      "title": "Seminar Nasional Cybersecurity 2026",
      "description": "Pembahasan mendalam tentang keamanan siber kampus",
      "speaker": "Ir. Budi Rahardjo",
      "location": "Gedung Graha Dewantara",
      "event_date": "2026-12-15T00:00:00.000000Z",
      "start_time": "08:30",
      "end_time": "12:00",
      "quota": 150,
      "registration_deadline": "2026-12-10T00:00:00.000000Z",
      "poster": "posters/XyZ123456.jpg",
      "created_by": 1,
      "status": "open",
      "id": 4,
      "category": { "id": 1, "name": "Seminar" },
      "creator": { "id": 1, "name": "Admin EventMate" }
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin." }`
  - `422`:
    ```json
    {
      "message": "The registration deadline field must be a date before or equal to event date.",
      "errors": {
        "registration_deadline": [
          "The registration deadline field must be a date before or equal to event date."
        ]
      }
    }
    ```

---

#### 15. Perbarui Kegiatan & Poster (Admin)
- **Method & Path:**
  - `POST /api/admin/items/{item}` *(direkomendasikan saat mengirim `multipart/form-data` + file `poster` dari Flutter/mobile karena PHP tidak mem-parsing file pada method `PUT` secara native)*
  - `PUT /api/admin/items/{item}` *(untuk update JSON tanpa upload file)*
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{item}` — ID kegiatan.
- **Body Request:**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `category_id` | `sometimes\|required\|exists:categories,id` | ID kategori |
  | `title` | `sometimes\|required\|string\|max:150` | Judul kegiatan |
  | `description` | `nullable\|string` | Deskripsi |
  | `speaker` | `nullable\|string\|max:100` | Pembicara |
  | `location` | `sometimes\|required\|string\|max:150` | Lokasi |
  | `event_date` | `sometimes\|required\|date` | Tanggal acara |
  | `start_time` | `sometimes\|required` | Jam mulai |
  | `end_time` | `nullable` | Jam selesai |
  | `quota` | `sometimes\|required\|integer\|min:1` | Kuota |
  | `registration_deadline` | `sometimes\|required\|date` | Batas pendaftaran |
  | `status` | `nullable\|in:draft,open,closed,finished,cancelled` | Status kegiatan |
  | **`poster`** | `nullable\|image\|mimes:jpeg,png,jpg,webp\|max:2048` | **Nama field upload file poster baru** (file poster lama otomatis dihapus jika ada) |

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Kegiatan berhasil diperbarui",
    "data": {
      "id": 4,
      "title": "Seminar AI Updated",
      "quota": 200,
      "poster": "posters/NewPoster999.png",
      "approved_count": 0,
      "remaining_quota": 200,
      "category": { "id": 1, "name": "Seminar" },
      "creator": { "id": 1, "name": "Admin EventMate" }
    }
  }
  ```
- **Contoh Respons Error:** `401`, `403`, `404`, `422`.

---

#### 16. Hapus Kegiatan (Admin)
- **Method & Path:** `DELETE /api/admin/items/{item}`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{item}` — ID kegiatan. (File `poster` terkait ikut dihapus dari disk `public`).
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Kegiatan berhasil dihapus"
  }
  ```
- **Contoh Respons Error:** `401`, `403`, `404`.

---

### E. Transaksi Pendaftaran & Kehadiran (`transactions` & `transaction_details`)

#### 17. Daftar & Riwayat Pendaftaran Kegiatan
- **Method & Path:** `GET /api/transactions`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
  - Jika **User**: hanya melihat transaksi milik sendiri (`user_id = $user->id`).
  - Jika **Admin**: melihat seluruh transaksi peserta, dan dapat memfilter berdasarkan `user_id`.
- **Query Parameter (Semua Opsional):**
  | Parameter | Tipe | Keterangan |
  |---|---|---|
  | `user_id` | integer | *(Khusus Admin)* Filter berdasarkan ID peserta |
  | `status` | string | Filter status pendaftaran (`pending`, `approved`, `rejected`, `cancelled`) |
  | `registration_code` | string | Pencarian kode pendaftaran (`LIKE %kode%`) |
  | `item_id` | integer | Filter berdasarkan ID kegiatan pada `details` |
  | `per_page` | integer | Jumlah data per halaman (default: `10`) |
  | `page` | integer | Nomor halaman |
  *(Diurutkan dari `registered_at` terbaru / `latest('registered_at')`)*.

- **Format Pagination & Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Daftar transaksi pendaftaran berhasil dimuat",
    "data": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "user_id": 2,
          "verified_by": 1,
          "registration_code": "EVT-SEM001",
          "registered_at": "2026-11-27T03:41:24.000000Z",
          "status": "approved",
          "notes": "Sangat tertarik dengan topik AI pada Flutter.",
          "admin_note": "Pendaftaran memenuhi syarat dan diverifikasi.",
          "verified_at": "2026-11-28T03:41:24.000000Z",
          "user": { "id": 2, "name": "Muhammad Nurul Mudzakkir", "nim": "2495114014" },
          "verifier": { "id": 1, "name": "Admin EventMate" },
          "details": [
            {
              "id": 1,
              "transaction_id": 1,
              "item_id": 1,
              "attendance_status": "belum_hadir",
              "checkin_at": null,
              "item": {
                "id": 1,
                "title": "Seminar Nasional: Perkembangan AI dan Mobile Development",
                "category": { "id": 1, "name": "Seminar" }
              }
            }
          ]
        }
      ],
      "first_page_url": "http://localhost:8000/api/transactions?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/transactions?page=1",
      "links": [],
      "next_page_url": null,
      "path": "http://localhost:8000/api/transactions",
      "per_page": 10,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

#### 18. Ajukan Pendaftaran Kegiatan
- **Method & Path:** `POST /api/transactions`
- **Akses:** User & Admin terautentikasi (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `item_id` | `required\|exists:items,id` | ID kegiatan yang didaftarkan |
  | `notes` | `nullable\|string` | Catatan dari peserta (opsional) |

- **Validasi Bisnis Otomatis di Server:**
  1. Status kegiatan (`items.status`) harus `'open'`.
  2. Tanggal hari ini tidak boleh melewati `registration_deadline`.
  3. User tidak boleh sudah memiliki pendaftaran berstatus `'pending'` atau `'approved'` pada `item_id` yang sama.
  4. `remaining_quota` kegiatan harus `> 0`.
  5. Otomatis membuat `Transaction` (`status: 'pending'`, kode `EVT-XXXXXXXX`), `TransactionDetail` (`attendance_status: 'belum_hadir'`), dan `Notification` (`type: 'status_pendaftaran'`).

- **Contoh Respons Sukses (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Pendaftaran berhasil diajukan",
    "data": {
      "user_id": 2,
      "registration_code": "EVT-A1B2C3D4",
      "registered_at": "2026-12-02T08:30:00.000000Z",
      "status": "pending",
      "notes": "Catatan motivasi mengikuti kegiatan",
      "id": 3,
      "details": [
        {
          "id": 3,
          "transaction_id": 3,
          "item_id": 2,
          "attendance_status": "belum_hadir",
          "item": {
            "id": 2,
            "title": "Workshop Hands-on Flutter & REST API Laravel",
            "category": { "id": 2, "name": "Workshop" }
          }
        }
      ],
      "user": { "id": 2, "name": "Muhammad Nurul Mudzakkir" }
    }
  }
  ```
- **Contoh Respons Error (`401` & `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `422` (Validasi field):
    ```json
    {
      "message": "The selected item id is invalid.",
      "errors": { "item_id": ["The selected item id is invalid."] }
    }
    ```
  - `422` (Salah satu aturan bisnis gagal):
    ```json
    {
      "success": false,
      "message": "Anda sudah mendaftar pada kegiatan ini."
    }
    ```
    *(Pesan `422` lainnya: `"Pendaftaran untuk kegiatan ini sedang tidak dibuka."`, `"Batas waktu pendaftaran untuk kegiatan ini sudah berakhir."`, `"Kuota peserta untuk kegiatan ini sudah habis."`)*

---

#### 19. Detail Pendaftaran
- **Method & Path:** `GET /api/transactions/{transaction}`
- **Akses:** Pemilik Transaksi atau Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{transaction}` — ID transaksi.
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Detail pendaftaran berhasil dimuat",
    "data": {
      "id": 1,
      "user_id": 2,
      "verified_by": 1,
      "registration_code": "EVT-SEM001",
      "registered_at": "2026-11-27T03:41:24.000000Z",
      "status": "approved",
      "notes": "Sangat tertarik dengan topik AI pada Flutter.",
      "admin_note": "Pendaftaran memenuhi syarat dan diverifikasi.",
      "verified_at": "2026-11-28T03:41:24.000000Z",
      "user": { "id": 2, "name": "Muhammad Nurul Mudzakkir" },
      "verifier": { "id": 1, "name": "Admin EventMate" },
      "details": [
        {
          "id": 1,
          "transaction_id": 1,
          "item_id": 1,
          "attendance_status": "belum_hadir",
          "checkin_at": null,
          "item": { "id": 1, "title": "Seminar Nasional: Perkembangan AI dan Mobile Development" }
        }
      ]
    }
  }
  ```
- **Contoh Respons Error (`401` & `403`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403` (User mencoba melihat transaksi user lain):
    ```json
    {
      "success": false,
      "message": "Akses ditolak"
    }
    ```

---

#### 20. Batalkan Pendaftaran (Peserta)
- **Method & Path:** `POST /api/transactions/{transaction}/cancel`
- **Akses:** Pemilik Transaksi (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{transaction}` — ID transaksi.
- **Aturan Bisnis:**
  - Hanya pemilik transaksi (`$transaction->user_id === $user->id`) yang boleh membatalkan.
  - Status tidak boleh sudah `'rejected'` atau `'cancelled'`.
  - Tanggal hari ini tidak boleh melewati `event_date` kegiatan.

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Pendaftaran berhasil dibatalkan",
    "data": {
      "id": 3,
      "user_id": 2,
      "registration_code": "EVT-A1B2C3D4",
      "status": "cancelled"
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak" }`
  - `422`:
    ```json
    {
      "success": false,
      "message": "Pendaftaran tidak dapat dibatalkan karena kegiatan sudah lewat atau dimulai."
    }
    ```

---

#### 21. Verifikasi Pendaftaran — Approve / Reject (Admin)
- **Method & Path:** `POST /api/admin/transactions/{transaction}/verify`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{transaction}` — ID transaksi.
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `status` | `required\|in:approved,rejected` | Keputusan verifikasi |
  | `admin_note` | `nullable\|string` | **Wajib diisi secara logika bisnis jika `status === 'rejected'`** |
  *(Hanya transaksi berstatus `'pending'` yang bisa diverifikasi; jika `'approved'`, server mengecek ulang `remaining_quota > 0`. Sistem otomatis membuat notifikasi ke peserta).*

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Pendaftaran berhasil di-verifikasi menjadi approved",
    "data": {
      "id": 2,
      "user_id": 3,
      "verified_by": 1,
      "registration_code": "EVT-WKS002",
      "status": "approved",
      "admin_note": "Pendaftaran telah diverifikasi dan disetujui.",
      "verified_at": "2026-12-02T08:35:00.000000Z",
      "user": { "id": 3, "name": "Mochamad Basa" },
      "verifier": { "id": 1, "name": "Admin EventMate" },
      "details": [
        { "id": 2, "transaction_id": 2, "item_id": 2, "attendance_status": "belum_hadir" }
      ]
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin." }`
  - `422` (Alasan penolakan kosong saat `rejected`):
    ```json
    {
      "success": false,
      "message": "Alasan penolakan wajib diisi jika pendaftaran ditolak."
    }
    ```
  - *(Pesan `422` lainnya: `"Hanya pendaftaran berstatus pending yang dapat diverifikasi."`, `"Tidak dapat menyetujui, kuota kegiatan sudah habis."`)*

---

#### 22. Update Status Kehadiran Peserta (Admin)
- **Method & Path:** `PATCH /api/admin/transaction-details/{detail}/attendance`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{detail}` — ID record pada tabel `transaction_details`.
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `attendance_status` | `required\|in:belum_hadir,hadir,tidak_hadir` | Status kehadiran peserta |
  *(Hanya bisa diubah jika transaksi induknya berstatus `'approved'`. Jika `'hadir'`, `checkin_at` diisi waktu saat ini; selain itu diset `null`).*

- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Status kehadiran berhasil diperbarui",
    "data": {
      "id": 1,
      "transaction_id": 1,
      "item_id": 1,
      "attendance_status": "hadir",
      "checkin_at": "2026-12-02T08:40:00.000000Z",
      "item": { "id": 1, "title": "Seminar Nasional: Perkembangan AI dan Mobile Development" },
      "transaction": {
        "id": 1,
        "registration_code": "EVT-SEM001",
        "status": "approved",
        "user": { "id": 2, "name": "Muhammad Nurul Mudzakkir" }
      }
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin." }`
  - `422`:
    ```json
    {
      "success": false,
      "message": "Status kehadiran hanya dapat diubah untuk pendaftaran yang sudah disetujui (approved)."
    }
    ```

---

### F. Notifikasi (`notifications`)

#### 23. Daftar Notifikasi Pengguna
- **Method & Path:** `GET /api/notifications`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Query Parameter (Semua Opsional):**
  | Parameter | Tipe | Keterangan |
  |---|---|---|
  | `is_read` | boolean / `0` atau `1` | Filter status baca (`0` = belum dibaca, `1` = sudah dibaca) |
  | `per_page` | integer | Jumlah data per halaman (default: `15`) |
  | `page` | integer | Nomor halaman |
  *(Diurutkan terbaru dahulu berdasarkan `created_at`)*.

- **Format Pagination & Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Daftar notifikasi berhasil dimuat",
    "data": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "user_id": 2,
          "item_id": 1,
          "transaction_id": 1,
          "title": "Pendaftaran Disetujui",
          "message": "Selamat, pendaftaran Anda untuk kegiatan Seminar Nasional telah disetujui panitia.",
          "type": "status_pendaftaran",
          "is_read": false,
          "created_at": "2026-11-29T03:41:24.000000Z",
          "updated_at": "2026-11-29T03:41:24.000000Z",
          "item": { "id": 1, "title": "Seminar Nasional: Perkembangan AI dan Mobile Development" },
          "transaction": { "id": 1, "registration_code": "EVT-SEM001", "status": "approved" }
        }
      ],
      "first_page_url": "http://localhost:8000/api/notifications?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/notifications?page=1",
      "links": [],
      "next_page_url": null,
      "path": "http://localhost:8000/api/notifications",
      "per_page": 15,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

#### 24. Tandai Satu Notifikasi Sudah Dibaca
- **Method & Path:** `PATCH /api/notifications/{notification}/read`
- **Akses:** Pemilik Notifikasi (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Path Parameter:** `{notification}` — ID notifikasi.
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Notifikasi telah ditandai dibaca",
    "data": {
      "id": 1,
      "user_id": 2,
      "title": "Pendaftaran Disetujui",
      "is_read": true
    }
  }
  ```
- **Contoh Respons Error (`401`, `403`, `404`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403` (Notifikasi milik user lain):
    ```json
    {
      "success": false,
      "message": "Akses ditolak"
    }
    ```

---

#### 25. Tandai Semua Notifikasi Sudah Dibaca
- **Method & Path:** `POST /api/notifications/read-all`
- **Akses:** User & Admin (`auth:sanctum`) — **Wajib header `Authorization: Bearer <token>`**
- **Parameter / Body:** Tidak ada.
- **Contoh Respons Sukses (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Semua notifikasi telah ditandai dibaca"
  }
  ```
- **Contoh Respons Error (`401 Unauthorized`):**
  ```json
  {
    "success": false,
    "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu."
  }
  ```

---

#### 26. Broadcast / Kirim Notifikasi Informasi Kegiatan (Admin)
- **Method & Path:** `POST /api/admin/notifications/broadcast`
- **Akses:** Admin Only (`auth:sanctum` + `admin`) — **Wajib header `Authorization: Bearer <token>`**
- **Body Request (`application/json`):**
  | Field | Aturan Validasi | Keterangan |
  |---|---|---|
  | `title` | `required\|string\|max:150` | Judul notifikasi |
  | `message` | `required\|string` | Isi pesan pengumuman |
  | `item_id` | `nullable\|exists:items,id` | Jika diisi (tanpa `user_id`), dikirim ke semua peserta yang pernah mendaftar di event tersebut |
  | `user_id` | `nullable\|exists:users,id` | Jika diisi, dikirim ke 1 user spesifik |
  *(Jika `user_id` dan `item_id` keduanya kosong, notifikasi disiarkan ke seluruh user dengan `role = 'user'`.)*

- **Contoh Respons Sukses jika `user_id` diisi (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Notifikasi berhasil dikirim ke pengguna",
    "data": {
      "user_id": 2,
      "item_id": 1,
      "title": "Perubahan Ruangan Seminar AI",
      "message": "Seminar dipindahkan ke Aula Utama Gedung Rektorat Lt. 2.",
      "type": "info_kegiatan",
      "id": 3
    }
  }
  ```
- **Contoh Respons Sukses jika `item_id` diisi (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Notifikasi berhasil disiarkan ke seluruh peserta kegiatan",
    "recipient_count": 2
  }
  ```
- **Contoh Respons Sukses jika Broadcast ke Semua User (`201 Created`):**
  ```json
  {
    "success": true,
    "message": "Notifikasi berhasil disiarkan ke seluruh pengguna",
    "recipient_count": 3
  }
  ```
- **Contoh Respons Error (`401`, `403`, `422`):**
  - `401`: `{ "success": false, "message": "Unauthenticated. Token Bearer tidak ditemukan atau tidak valid. Silakan login terlebih dahulu." }`
  - `403`: `{ "success": false, "message": "Akses ditolak. Endpoint ini hanya dapat diakses oleh Admin." }`
  - `422`:
    ```json
    {
      "message": "The title field is required.",
      "errors": {
        "title": ["The title field is required."]
      }
    }
    ```

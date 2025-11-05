# EA Asisten MT5

Expert Advisor (EA) untuk MetaTrader 5 yang menganalisis pasar secara berkala, menghitung TP/SL berbasis risk/reward, dan mengirimkan sinyal ke Telegram. Opsional: integrasi OpenAPI untuk rekomendasi berbasis pengetahuan trader profesional.

## Fitur Utama
- Analisis pasar real-time menggunakan indikator MA & RSI, dengan opsi OpenAPI eksternal.
- Perhitungan TP/SL berdasarkan ATR atau poin tetap, dengan tiga level TP dan rasio RR.
- Notifikasi Telegram (Bot API) dengan format pesan lengkap.
- Logging internal ke file dan tab Experts untuk monitoring.
- Parameter dapat disesuaikan dan kompatibel lintas broker.

## Instalasi
1. Salin seluruh folder ke direktori `MQL5/Experts/mt5_asisten` (atau sesuai struktur Anda).
2. Buka MetaTrader 5, lalu di Navigator, temukan EA `MT5_AsistenEA` dan attach ke chart.
3. Pastikan `AutoTrading` aktif jika ingin menggunakan fitur auto trade (opsional).

## Konfigurasi WebRequest (WAJIB untuk Telegram/OpenAPI)
Untuk bisa melakukan HTTP request, Anda harus mengizinkan domain terkait:
- Buka MT5: `Tools > Options > Expert Advisors > Allow WebRequest for listed URL:`
- Tambahkan:
  - `https://api.telegram.org`
  - `https://<host-openapi-anda>` (ganti sesuai endpoint OpenAPI)

Tanpa ini, WebRequest akan gagal dengan status `-1`.

## Parameter dan Pengaturannya
- `Symbols` (string): Daftar simbol dipisah koma. Kosong = simbol chart.
- `Timeframe` (ENUM): Timeframe analisis (default `H1`).
- `AnalysisIntervalSec` (int): Interval analisis dalam detik (default `300`).
- `ThresholdSignalStrength` (double): Nilai 0..1 untuk ambang kekuatan sinyal.
- `LookbackBars` (int): Bar yang digunakan untuk analisis.

Filter Indikator:
- `FastMAPeriod` (int) dan `SlowMAPeriod` (int): Periode MA untuk trend/cross.
- `UseRSIFilter` (bool): Aktifkan filter RSI.
- `RSIPeriod` (int), `RSIOverbought` (double), `RSIOversold` (double).

Risk/Reward & TP/SL:
- `UseATRForSL` (bool): SL berbasis ATR.
- `ATRPeriod` (int), `ATRMultiplier` (double): Pengaturan ATR.
- `DefaultSLPoints` (double): SL points bila tidak pakai ATR.
- `TP_R1/TP_R2/TP_R3` (double): Kelipatan R untuk target TP 1-3.

Telegram:
- `SendTelegram` (bool): Aktifkan pengiriman sinyal.
- `TelegramBotToken` (string): Token bot.
- `TelegramChatId` (string): ID chat/group/channel.

OpenAPI:
- `UseOpenAPI` (bool): Gunakan analisis dari endpoint eksternal.
- `OpenAPIUrl` (string): URL endpoint.
- `OpenAPIKey` (string): API key/token (opsional, dikirim sebagai `Authorization: Bearer ...`).

Lainnya:
- `SignalExpiryMinutes` (int): Masa berlaku sinyal.
- `AutoTrade` (bool): Eksekusi order otomatis dengan SL/TP1 (opsional).

## Format Pesan Telegram
Contoh format:
```
📊 Sinyal Trading
Pair: EURUSD
Arah: BELI
Entry: 1.08250
TP1: 1.08350 (RR=1.00)
TP2: 1.08550 (RR=2.00)
TP3: 1.08850 (RR=3.00)
SL: 1.08100
TF: H1 | Exp: 2025.11.05 14:30
Kekuatan: 0.78
```

## Contoh Penggunaan
- Attach EA ke chart EURUSD H1.
- Atur `SendTelegram=true`, `TelegramBotToken` dan `TelegramChatId` sesuai bot Anda.
- Jika punya endpoint OpenAPI, isi `UseOpenAPI=true` dan `OpenAPIUrl`/`OpenAPIKey`.
- Biarkan EA berjalan; setiap `AnalysisIntervalSec`, EA akan menganalisis dan mengirim sinyal bila memenuhi ambang `ThresholdSignalStrength`.

## Interpretasi Sinyal
- `Arah`: Rekomendasi beli/jual berdasarkan MA trend/cross dan filter RSI.
- `Entry`: Harga rekomendasi saat sinyal dibentuk (Ask/Bid).
- `TP1-TP3`: Level target dengan kelipatan R dari risiko.
- `SL`: Batas kerugian dihitung dari ATR atau poin tetap.
- `RR`: Rasio reward/risk untuk tiap TP.
- `Kekuatan`: Skor 0..1 yang merefleksikan kualitas sinyal relatif.
- `Exp`: Waktu kedaluwarsa; setelah ini, sinyal dianggap kurang valid.

## Manajemen Error & Logging
- Semua kejadian penting dicetak di tab `Experts` dan file `Files/mt5_asisten_log.csv`.
- WebRequest gagal (status `-1`) biasanya karena domain belum diizinkan.
- Kesalahan order akan dilog dengan kode error dari `GetLastError()`.

## Kompatibilitas
- Dirancang untuk berjalan di berbagai akun dan broker MT5.
- Perhitungan poin, digits, dan volume minimum mengikuti spesifikasi simbol broker.

## Catatan
- Fitur `AutoTrade` diset `false` secara default; aktifkan hanya bila Anda sudah menguji sinyal dan memahami risikonya.
- OpenAPI tidak disediakan dalam repo ini. Pastikan endpoint Anda menghasilkan JSON dengan field: `direction` (buy/sell/none), `entry`, `sl`, `tp1`, `tp2`, `tp3`, `strength`.
- Pastikan Bot Telegram punya izin untuk mengirim ke group/channel (chat ID benar, bot diundang dan diberi akses).

## Dukungan
Jika Anda membutuhkan penyesuaian strategi, penambahan indikator, atau integrasi manajemen risiko yang lebih kompleks (misal position sizing berbasis persen ekuitas), silakan kirim preferensi Anda.
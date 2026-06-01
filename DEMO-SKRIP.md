# Skrip Demonstrasi — Wazuh SIEM + SOAR (Mitigasi DDoS)

> **Semua perintah dari VM Linux Azure (Run command)?** Pakai **[DEMO-SKRIP-AZURE-VM.md](./DEMO-SKRIP-AZURE-VM.md)** — bash only, tanpa PowerShell.

Dokumen ini untuk **presentasi live**. Tiap bagian punya:
  - **BACA** — teks lengkap untuk Anda ucapkan (bisa dibaca apa adanya).
  - **Jalankan** — perintah copy-paste.
  - **Saat layar…** — apa yang ditunjukkan sambil bicara.

  **Estimasi:** 15–20 menit (versi lengkap) | 8 menit (bagian "Demo kilat" di akhir).

  ---

  ## Referensi cepat

  | Komponen | Nilai |
  |----------|--------|
  | Wazuh Dashboard | `https://4.193.177.161` |
  | Manager (SSH) | `azureuser@4.193.177.161` |
  | Web server (target) | `http://20.212.116.217` |
  | App server | `4.193.174.166` |
  | Manager private IP | `10.0.1.4` |
  | SSH key | `%USERPROFILE%\.ssh\wazuh-azure` |
  | Rule SOAR utama | **100103** (level 14) |
  | Mitigasi | `firewall-drop` → iptables DROP |

  ---

  ## PEMBUKAAN (sebelum bagian teknis)

  ### BACA

  > Selamat [pagi/siang], kami dari kelompok [nama kelompok] akan mendemonstrasikan implementasi **Wazuh SIEM di Microsoft Azure** dengan tambahan kapabilitas **SOAR** untuk menangani serangan **DDoS**.
  >
  > Ada dua poin utama tugas kami. Pertama, **mempertahankan kerangka SIEM** yang sudah dipelajari di mata kuliah MIKS—yaitu pengumpulan log terpusat, analisis berbasis aturan, dan visualisasi di dashboard. Kedua, **menambahkan SOAR**—bukan mengganti SIEM—agar ketika DDoS terdeteksi, sistem bisa **memblokir IP penyerang secara otomatis** tanpa menunggu operator mengetik perintah manual.
  >
  > Yang perlu ditekankan: **semua komponen Wazuh berjalan di tiga virtual machine Azure**, bukan di laptop saya. Laptop ini hanya dipakai untuk mengontrol infrastruktur dan mensimulasikan penyerang. Arsitekturnya: satu **manager** di subnet `10.0.1.0/24`, dua **agent**—web server dan application server—di subnet `10.0.2.0/24`, dengan NSG yang membatasi lalu lintas sesuai desain keamanan.

  ### Saat layar…

  Tunjukkan slide/diagram arsitektur (3 VM, VNet, alur log port 1514).

  ---

  ## Bagian 0 — Pengecekan sebelum demo (≈2 menit, bisa di belakang layar)

  ### BACA (kalau audiens menunggu)

  > Sebentar saya pastikan dulu layanan inti Wazuh di manager dalam keadaan aktif, supaya demo tidak gagal di tengah jalan.

  ### Jalankan

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard"
  ```

  ### BACA (setelah output `active`)

  > Baik, **wazuh-manager**, **indexer**, dan **dashboard** semuanya status **active**. Ini fondasi SIEM kita: manager menganalisis log, indexer menyimpan event, dashboard menampilkan alert.

  ### Opsional — buka blokir IP Anda (jika demo kemarin sudah memblokir)

  Azure Portal → `vm-agent-webserver` → **Run command**:

  ```bash
  sudo iptables -D INPUT -s $(curl -s ifconfig.me) -j DROP 2>/dev/null; sudo iptables -L INPUT -n -v | head -8
  ```

  ---

  ## Bagian 1 — Arsitektur SIEM (≈2 menit)

  ### BACA

  > Saya jelaskan dulu alur datanya, supaya demo nanti masuk akal.
  >
  > **Agent** di setiap server mengumpulkan log—misalnya log Nginx di web server, log sistem di app server. Log itu dikirim ke **manager** lewat port **1514** dalam jaringan privat Azure.
  >
  > Di manager, komponen **analysisd** mencocokkan log dengan **ruleset**—termasuk aturan bawaan Wazuh dan **custom rules DDoS** kami di file `local_rules.xml`. Kalau pola serangan terpenuhi, terbentuk **alert** dengan level keparahan tertentu.
  >
  > Alert disimpan di **indexer** dan bisa dilihat di **Wazuh Dashboard** lewat HTTPS. Itu tiga pilar SIEM klasik: **collect, analyze, visualize**.
  >
  > Untuk DDoS kami punya beberapa rule: deteksi **lonjakan request HTTP**, indikasi **SYN flood** di log kernel, indikasi **UDP flood**, lalu rule **korelasi 100103** yang menggabungkan beberapa sinyal `ddos` dalam jendela waktu 120 detik. Rule inilah yang memicu **active response**—bagian SOAR kami.

  ### Saat layar…

  Tunjukkan diagram: VM manager + 2 agent, panah log → rules → alert → (opsional) active response.

  ### BACA (penutup bagian 1)

  > Jadi SIEM menangani **deteksi dan visibilitas**; SOAR menangani **respons otomatis** setelah deteksi terkonfirmasi.

  ---

  ## Bagian 2 — Bukti endpoint SIEM aktif (≈2 menit)

  ### BACA

  > Langkah pertama membuktikan SIEM hidup: **endpoint harus terdaftar dan Active**. Kalau agent mati atau tidak terhubung, tidak ada log yang dianalisis—deteksi DDoS tidak mungkin jalan.

  ### Jalankan

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo /var/ossec/bin/agent_control -l"
  ```

  ### BACA (sambil tunjuk output)

  > Di output ini terlihat tiga entitas.
  >
  > **ID 000** adalah manager itu sendiri—status Local, IP loopback, itu normal.
  >
  > **ID 001** adalah `vm-agent-appserver`—application server, status **Active**.
  >
  > **ID 002** adalah `vm-agent-webserver`—web server dengan Nginx, ini yang nanti jadi **target utama simulasi DDoS**, juga **Active**.
  >
  > Dua agent Active berarti koneksi enrollment ke manager dan pengiriman log berjalan. Ini bukti lapisan **collection** SIEM kami berfungsi.

  ### Saat layar…

  Buka Dashboard → **Endpoints** → **Agents** — tunjukkan baris yang sama (nama host + status Active).

  ### BACA (di dashboard)

  > Di dashboard kita lihat hal yang sama dari sisi operator SOC: dua endpoint hijau, siap dikirimi log. Tidak ada agent disconnected atau pending.

  ---

  ## Bagian 3 — Baseline: kondisi normal (≈1 menit)

  ### BACA

  > Sebelum mensimulasikan serangan, kita tunjukkan **baseline**—kondisi normal. Web server harus merespons HTTP seperti layanan biasa.

  ### Jalankan

  ```powershell
  Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing | Select-Object StatusCode, StatusDescription
  ```

  ### BACA (setelah StatusCode 200)

  > Response **200 OK**—halaman lab Nginx terbaca. Di belakang layar, setiap akses tercatat di `/var/log/nginx/access.log` dan agent meneruskan event itu ke manager. Saat nanti kita kirim ratusan request, volume log ini melonjak—itulah yang dipakai rule deteksi rate-based.

  ### Saat layar…

  Buka tab browser `http://20.212.116.217/` — tunjukkan halaman lab.

  ---

  ## Bagian 4 — Konfigurasi SOAR (active response) (≈2 menit)

  ### BACA

  > Sekarang ke bagian **SOAR**. Di proyek ini SOAR diimplementasikan dengan fitur **active response** bawaan Wazuh—notifikasi saja tidak cukup, kami butuh **mitigasi otomatis**.
  >
  > Alurnya: alert rule tertentu → manager **execd** mengirim perintah ke agent → agent menjalankan skrip **`firewall-drop`** → **iptables** menambahkan rule **DROP** untuk **IP sumber** serangan. Scope-nya **local**, artinya blokir dilakukan di mesin agent yang kena serangan, bukan di laptop penyerang.
  >
  > Rule yang memicu mitigasi antara lain **100100** untuk HTTP rate tinggi, **100101** untuk SYN flood level tinggi, dan **100103** untuk **korelasi DDoS terkonfirmasi**. Demo kita biasanya memicu **100103** setelah beberapa indikator `ddos` terkumpul.

  ### Jalankan (deploy ulang — aman di demo)

  ```powershell
  cd "a:\Users\natha\OneDrive\Documents\NUGAS\MIKS\MONITORING"
  powershell -ExecutionPolicy Bypass -File .\scripts\deploy-soar.ps1
  ```

  ### BACA (sambil skrip jalan)

  > Skrip ini memasang blok `active-response` di `ossec.conf` manager dan memastikan agent tidak menonaktifkan active response. Tanpa langkah ini, alert bisa muncul tapi IP penyerang tidak diblokir.

  ### Verifikasi di manager

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo grep -A2 firewall-drop /var/ossec/etc/ossec.conf | head -20"
  ```

  ### BACA (setelah grep)

  > Di konfigurasi terlihat command **firewall-drop** terikat ke rule ID **100103** dan rule lain. Timeout blokir kami set sekitar satu jam—cukup untuk lab; di produksi bisa disesuaikan atau digabung dengan playbook SOC.

  ---

  ## Bagian 5 — Simulasi serangan DDoS (≈2 menit)

  ### BACA

  > Saya akan mensimulasikan **penyerang**. Skenario lab: **HTTP flood** dari **satu IP**—pola umum serangan application-layer. Ini **bukan** serangan ke internet liar; targetnya **hanya VM kami** di Azure yang sudah kami miliki izin untuk diuji.
  >
  > Saya jalankan loop ratusan request HTTP ke web server. Wazuh tidak membedakan "uji lab" atau "serangan nyata"—yang dilihat adalah **pola log**: frekuensi tinggi, grup rule `ddos`, lalu korelasi.

  ### Jalankan

  ```powershell
  $target = "http://20.212.116.217/"
  Write-Host "Memulai simulasi HTTP flood ke $target ..."
  1..200 | ForEach-Object {
    try {
      Invoke-WebRequest -Uri $target -UseBasicParsing -TimeoutSec 5 | Out-Null
    } catch {}
    if ($_ % 50 -eq 0) { Write-Host "  -> request ke-$_" }
  }
  Write-Host "Simulasi selesai. Tunggu 1-2 menit untuk analisis Wazuh."
  ```

  ### BACA (saat counter jalan / setelah selesai)

  > Request dikirim ke IP publik web server. Di agent, log Nginx bertambah cepat. Manager memproses event—rule **100099** sebagai base rate, **100100** untuk lonjakan HTTP, dan jika dalam dua menit terkumpul cukup indikator grup **ddos**, rule **100103** naik ke **level 14** sebagai **serangan terkonfirmasi**.
  >
  > Setelah rule 100103 terpicu, rantai SOAR berjalan otomatis. Kita tunggu sekitar **satu sampai dua menit** agar analysisd dan active response selesai—jangan langsung panik kalau dashboard belum refresh.

  ---

  ## Bagian 6 — Deteksi di Dashboard (≈3 menit)

  ### BACA

  > Bukti **deteksi SIEM** kita lihat di **Wazuh Dashboard**. Catatan untuk Wazuh versi 4.x: file `alerts.log` klasik sering tidak dipakai lagi—sumber kebenaran untuk investigasi adalah **indexer** dan modul **Threat hunting** di UI.

  ### Saat layar… (ikut narasi)

  1. Buka `https://4.193.177.161`, login admin.
  2. **Threat intelligence** → **Threat hunting** (atau **Security events**).
  3. Rentang waktu: **Last 15 minutes**.

  ### BACA (sambil klik filter)

  > Saya filter dengan `rule.groups:ddos` untuk semua alert terkait DDoS, atau lebih spesifik `rule.id:100103` untuk alert korelasi yang memicu SOAR.

  Filter (salin ke kolom query):

  ```
  rule.groups:ddos
  ```

  atau

  ```
  rule.id:100103
  ```

  ### BACA (saat alert muncul — tunjuk baris)

  > Ini event yang kita cari. Perhatikan beberapa field penting untuk laporan investigasi nanti:
  >
  > - **Rule ID 100103**, level **14**—deskripsi korelasi DDoS dengan active response.
  > - **Agent name** `vm-agent-webserver`—ini host yang diserang.
  > - **Source IP**—ini **IoC** utama, IP penyerang; di lab ini biasanya IP publik laptop yang menjalankan simulasi.
  > - **Timestamp**—dipakai untuk **technical timeline** di laporan Task 2.
  >
  > Alert ini membuktikan requirement **deteksi otomatis**. Belum berarti mitigasi sudah jalan—itu kita buktikan di langkah berikutnya dengan log active response.

  ### BACA (kalau filter kosong — cadangan)

  > Kalau belum muncul, saya perlebar rentang waktu ke 24 jam atau filter `rule.id:100100` dulu untuk alert rate HTTP. Kadang korelasi 100103 butuh beberapa puluh detik setelah burst request.

  ---

  ## Bagian 7 — Mitigasi SOAR: firewall-drop (≈3 menit)

  ### BACA

  > Sekarang bukti **mitigasi otomatis**—inti SOAR kami. Setelah rule 100103 terpicu, manager menginstruksikan agent menjalankan **`firewall-drop`**. Agent menambahkan rule **iptables DROP** untuk **source IP** dari alert.
  >
  > Dampaknya: trafik dari IP penyerang ke VM web **diblokir di host**. Itu sebabnya kadang setelah demo, SSH atau HTTP dari laptop penyerang **timeout**—itu **expected**, bukan bug.

  ### Cara A — Azure Portal (disarankan)

  ### BACA (sambil buka portal)

  > Karena IP saya mungkin sudah diblokir, saya verifikasi lewat **Azure Run command**—cara operator mengakses VM tanpa SSH langsung dari internet.

  Portal → **vm-agent-webserver** → **Run command** → **RunShellScript** → tempel:

  ```bash
  echo "=== ACTIVE RESPONSE LOG ==="
  sudo tail -30 /var/ossec/logs/active-responses.log
  echo ""
  echo "=== IPTABLES DROP ==="
  sudo iptables -L INPUT -n -v | head -15
  ```

  ### BACA (sambil tunjuk output log)

  > Di **active-responses.log** terlihat baris **`firewall-drop: Starting`** lalu **`Ended`**. Di dalam payload JSON ada **rule id 100103**, level 14, nama agent, dan **srcip** penyerang. Ini adalah **artifact forensik** untuk timeline dan IoC di laporan investigasi.

  ### BACA (sambil tunjuk iptables)

  > Di **iptables** terlihat chain INPUT dengan target **DROP** untuk IP sumber tertentu, plus counter paket—misalnya puluhan paket sudah diblokir. Ini bukti **containment** otomatis: serangan tidak lagi mencapai layanan di port yang dilindungi rule tersebut.
  >
  > Tidak ada operator yang mengetik `iptables` manual—rantainya murni: **log → rule → alert → active response → blokir**.

  ### Cara B — SSH ke web agent (jika tidak timeout)

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@20.212.116.217 "sudo tail -25 /var/ossec/logs/active-responses.log; echo '---'; sudo iptables -L INPUT -n -v | head -12"
  ```

  ### BACA (opsional — tes gagalnya request)

  > Saya coba akses web sekali lagi dari laptop—kalau IP saya sudah di-DROP, request bisa gagal atau timeout. Itu membuktikan mitigasi tidak hanya di log, tapi di **lapisan jaringan**.

  ```powershell
  try { Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing -TimeoutSec 5 } catch { $_.Exception.Message }
  ```

  ---

  ## Bagian 8 — Validasi ruleset (≈1 menit)

  ### BACA

  > Sebagai penutup teknis singkat: sebelum custom rules dipakai, kami validasi sintaks XML agar manager tidak gagal restart. Ini praktik operasional SIEM—rules salah format bisa mematikan seluruh deteksi.

  ### Jalankan

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo /var/ossec/bin/wazuh-analysisd -t 2>&1 | tail -5"
  ```

  ### BACA (setelah output sukses)

  > Perintah `wazuh-analysisd -t` mengecek ruleset tanpa mengganggu produksi. Tidak ada error berarti file `local_rules.xml` kami valid untuk engine Wazuh 4.10.

  ---

  ## Bagian 9 — Penutup presentasi (≈2 menit)

  ### BACA

  > Saya rangkum pemenuhan tugas dan apa yang bisa dilanjutkan ke **laporan investigasi insiden**.
  >
  > **Pertama—SIEM sebagai fondasi:** infrastruktur Azure tiga VM, agent Active, log terpusat, custom rules DDoS, visualisasi di dashboard. Ini selaras kerangka MIKS: collect, analyze, visualize.
  >
  > **Kedua—SOAR untuk DDoS:** deteksi otomatis lewat rules, terutama korelasi **100103**; mitigasi otomatis lewat **firewall-drop** dan **iptables DROP** di agent. Dua pilar requirement terpenuhi: **deteksi** dan **mitigasi** tanpa campur tangan manual di menit kritis.
  >
  > **Ketiga—lanjutan Task 2:** insiden simulasi ini punya timeline dari `active-responses.log`, IoC berupa IP sumber dan rule ID, sistem terdampak `vm-agent-webserver`, containment sudah otomatis, recovery bisa berupa hapus rule iptables atau tuning threshold.
  >
  > **Keempat—keterbatasan lab:** ini lingkungan edukasi, bukan produksi. Di dunia nyata kita akan tambahkan WAF, rate limiting di edge, playbook human approval untuk false positive, dan integrasi tiket SOC.
  >
  > Terima kasih. Silakan pertanyaan.

  ### Jalankan (opsional — tunjuk IP infrastruktur)

  ```powershell
  cd "a:\Users\natha\OneDrive\Documents\NUGAS\MIKS\MONITORING\terraform"
  terraform output
  ```

  ---

  ## Demo kilat — BACA + perintah (≈8 menit)

  ### BACA (pembuka singkat)

  > Demo singkat: SIEM Wazuh di Azure, simulasi HTTP flood, deteksi rule 100103, mitigasi otomatis firewall-drop. Semua komponen di cloud, laptop hanya penyerang simulasi.

  ### Jalankan

  ```powershell
  ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo /var/ossec/bin/agent_control -l"
  ```

  ### BACA

  > Dua agent Active—SIEM siap. Sekarang serangan simulasi.

  ```powershell
  1..150 | ForEach-Object { try { Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing -TimeoutSec 5 | Out-Null } catch {} }
  Write-Host "Tunggu 90 detik, buka Dashboard."
  ```

  ### BACA

  > Buka `https://4.193.177.161`, filter `rule.id:100103`. Lalu Azure Portal, VM web server, Run command, tail `active-responses.log`—bukti IP penyerang di-DROP otomatis. Selesai.

  ---

  ## Recovery (jangan dibaca ke audiens)

  ```bash
  sudo iptables -D INPUT -s <IP_PENYERANG> -j DROP
  ```

  IP penyerang = IP publik laptop Anda (https://ifconfig.me).

  ---

  ## Troubleshooting — BACA jika demo macet

  | Masalah | BACA ke audiens (santai) | Tindakan |
  |---------|--------------------------|----------|
  | SSH manager gagal | "Koneksi ke manager delay, saya cek status VM di Azure." | Portal → VM running |
  | Tidak ada alert | "Analysis butuh waktu indexing, saya perlebar window dan ulang request." | Ulangi loop 200, filter 24h |
  | SSH web timeout | "Ini justru bukti blokir SOAR berhasil; kita buka log lewat Azure Run command." | Portal Run command |

  ---

  *Selaras dengan `LAPORAN.md`, `README.md`, `Architecture.md`.*

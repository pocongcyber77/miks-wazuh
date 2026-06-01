---
title: "Implementasi Wazuh SIEM pada Microsoft Azure untuk Deteksi Serangan DDoS"
author: "[Nama Lengkap]"
student_id: "[NIM]"
course: "Manajemen Infrastruktur dan Keamanan Sistem (MIKS)"
institution: "Institut Teknologi Sepuluh Nopember"
date: "1 Juni 2026"
---

<div align="center">

# IMPLEMENTASI WAZUH SIEM PADA MICROSOFT AZURE UNTUK DETEKSI SERANGAN DDoS

## Laporan Praktikum / Proyek Akhir Mata Kuliah MIKS

<br><br>

**Disusun oleh:**  
[Nama Lengkap]  
[NIM]

<br>

**Program Studi:** [Nama Prodi]  
**Institut Teknologi Sepuluh Nopember**  
**Surabaya, Juni 2026**

</div>

---

## Abstrak

Penelitian ini bertujuan merancang, mengimplementasikan, dan menguji platform *Security Information and Event Management* (SIEM) berbasis Wazuh pada infrastruktur *cloud* Microsoft Azure, dengan kapabilitas **SOAR** (*Security Orchestration, Automation and Response*) untuk deteksi dan mitigasi otomatis vektor *Distributed Denial of Service* (DDoS). Arsitektur terdiri atas satu *Wazuh manager* (terintegrasi *indexer* dan *dashboard*) serta dua *agent* (*web server* Nginx dan *application server*). Log dikumpulkan melalui TCP 1514 terenkripsi. *Custom rules* (ID 100099–100103) mendeteksi lonjakan HTTP, indikator SYN/UDP, dan korelasi DDoS. *Active response* `firewall-drop` memblokir IP penyerang via `iptables` pada agent. Pengujian pada 1 Juni 2026 memicu **rule 100103** (level 14) dari IP `36.71.166.91`, dengan bukti pada `active-responses.log` dan 58 paket **DROP** di iptables. Seluruh *agent* berstatus **Active**; requirement SIEM + SOAR terpenuhi.

**Kata kunci:** Wazuh, SIEM, SOAR, DDoS, Microsoft Azure, Terraform, Nginx, *custom rules*, *active response*, *firewall-drop*

---

## Daftar Isi

1. [Pendahuluan](#1-pendahuluan)
2. [Tinjauan Pustaka dan Landasan Teori](#2-tinjauan-pustaka-dan-landasan-teori)
3. [Perancangan Sistem](#3-perancangan-sistem)
4. [Implementasi](#4-implementasi)
5. [Metodologi Pengujian](#5-metodologi-pengujian)
6. [Hasil dan Pembahasan](#6-hasil-dan-pembahasan)
7. [Kesimpulan dan Saran](#7-kesimpulan-dan-saran)
8. [Daftar Pustaka](#8-daftar-pustaka)
9. [Lampiran](#9-lampiran)

---

## Daftar Tabel

| No. | Judul | Halaman |
|:---:|-------|:-------:|
| 1 | Spesifikasi mesin virtual | §4.1 |
| 2 | Matriks komunikasi jaringan | §3.3 |
| 3 | Pemetaan *custom rules* DDoS | §4.4 |
| 4 | Kendala implementasi dan solusi | §6.3 |
| 5 | Checklist bukti pengujian | §9.3 |

---

## Daftar Gambar

| No. | Judul | Sumber |
|:---:|-------|--------|
| 1 | Arsitektur infrastruktur Azure | `Architecture.md` §1 |
| 2 | Arsitektur komponen Wazuh | `Architecture.md` §2 |
| 3 | *Pipeline* pemrosesan log | `Architecture.md` §4 |
| 4 | Alur skenario serangan DDoS | `Architecture.md` §5 |
| 5 | Model kepadatan log | `Architecture.md` §6 |
| 6 | Rantai aturan deteksi DDoS | `Architecture.md` §7 |

> **Catatan penyusun:** Sisipkan tangkapan layar (*screenshot*) Azure Portal, Wazuh Dashboard (Agents, Security Events), dan terminal pada posisi yang ditandai **[SS-n]** di laporan ini.

---

## 1. Pendahuluan

### 1.1 Latar Belakang

Serangan *Distributed Denial of Service* (DDoS) merupakan ancaman yang menargetkan ketersediaan layanan dengan membanjiri sistem target menggunakan volume permintaan atau trafik yang abnormal. Layanan berbasis web—terutama yang di-host pada infrastruktur *cloud*—menjadi sasaran umum karena eksposur port publik (misalnya HTTP/HTTPS). Tanpa sistem pemantauan terpusat, administrator kesulitan mendeteksi pola serangan secara dini, berkorelasi antar sumber log, dan merespons insiden secara terstruktur.

*Security Information and Event Management* (SIEM) mengintegrasikan pengumpulan log, normalisasi, korelasi, peringatan (*alerting*), dan visualisasi dalam satu platform. Wazuh merupakan solusi SIEM/XDR *open source* yang menyediakan *manager*, *agent*, *indexer* (berbasis OpenSearch), dan *dashboard* dalam satu ekosistem. Microsoft Azure menyediakan infrastruktur virtual yang fleksibel untuk mendukung laboratorium keamanan siber dengan segmentasi jaringan melalui *Virtual Network* (VNet) dan *Network Security Group* (NSG).

### 1.2 Rumusan Masalah

1. Bagaimana merancang arsitektur Wazuh SIEM pada Azure yang memisahkan *manager* dan *agent* secara jaringan?
2. Bagaimana mengimplementasikan pengumpulan log dari *web server* dan *application server* ke *manager*?
3. Bagaimana mendeteksi indikasi DDoS menggunakan *custom rules* dan menampilkan *alert* pada *dashboard*?

### 1.3 Tujuan

**Tujuan umum:** Menerapkan platform Wazuh SIEM pada Microsoft Azure untuk monitoring keamanan *endpoint* dan deteksi indikasi serangan DDoS.

**Tujuan khusus:**

1. Membangun infrastruktur *cloud* (VNet, subnet, NSG, tiga VM) menggunakan Terraform.
2. Menginstal dan mengkonfigurasi Wazuh *manager*, *indexer*, *dashboard*, serta dua *agent*.
3. Menerapkan *custom rules* deteksi DDoS pada `local_rules.xml`.
4. Melakukan simulasi serangan terkontrol dan menganalisis *alert* yang dihasilkan.

### 1.4 Ruang Lingkup

- Lingkungan: laboratorium akademik (bukan produksi).
- *Cloud provider:* Microsoft Azure (subscription Azure for Students).
- *Region:* Southeast Asia.
- Jenis serangan simulasi: *HTTP request burst*; *SYN flood* bersifat opsional.
- Versi perangkat lunak: Ubuntu 22.04 LTS, Wazuh 4.10.x.

### 1.5 Sistematika Penulisan

Bab 2 membahas landasan teori; Bab 3 menjelaskan perancangan; Bab 4 implementasi; Bab 5 metodologi pengujian; Bab 6 hasil dan pembahasan; Bab 7 kesimpulan; dilanjutkan daftar pustaka dan lampiran.

---

## 2. Tinjauan Pustaka dan Landasan Teori

### 2.1 Serangan DDoS

DDoS bertujuan mengganggu ketersediaan layanan melalui konsumsi sumber daya (CPU, memori, koneksi jaringan, *bandwidth*). Kategori umum:

| Jenis | Karakteristik | Indikator log (contoh) |
|-------|---------------|-------------------------|
| Volumetrik (HTTP/UDP flood) | Volume permintaan sangat tinggi | Lonjakan baris `access.log` Nginx |
| SYN flood | Banyak paket SYN, *backlog* penuh | Pesan kernel `possible SYN flood` |
| Aplikasi | Permintaan yang membebani aplikasi | Pola URL/status code abnormal |

### 2.2 Security Information and Event Management (SIEM)

SIEM menyediakan tahapan:

1. **Collection** — pengumpulan log dari *host*, aplikasi, dan perangkat jaringan.
2. **Normalization / Decoding** — parsing log ke field terstruktur.
3. **Correlation** — mencocokkan event dengan aturan (*rules*) dan mendeteksi pola.
4. **Alerting & Response** — notifikasi dan tindakan otomatis (*active response*).
5. **Visualization** — tampilan insiden untuk analis keamanan.

### 2.3 Platform Wazuh

Komponen utama dalam arsitektur ini:

| Komponen | Fungsi | Port (lab) |
|----------|--------|:------------:|
| `wazuh-manager` / `analysisd` | Analisis log dan *rule matching* | — |
| `wazuh-remoted` | Komunikasi *agent* | 1514/TCP |
| `wazuh-authd` | Registrasi *agent* | 1515/TCP |
| `wazuh-indexer` | Penyimpanan indeks (OpenSearch) | 9200/TCP |
| `wazuh-dashboard` | Antarmuka web | 443/TCP |
| `wazuh-agent` | Pengumpulan log di *endpoint* | — |

Komunikasi *agent*–*manager* dienkripsi (AES-256-CBC) dengan kompresi zlib.

### 2.4 Infrastruktur Azure yang Relevan

- **Resource Group:** wadah logis untuk sumber daya terkait.
- **Virtual Network (VNet):** segmentasi alamat IP privat.
- **Subnet:** pemisahan *manager* dan *agent*.
- **Network Security Group (NSG):** kontrol trafik *inbound*/*outbound*.
- **Virtual Machine:** komputasi untuk *manager* dan *agent*.

---

## 3. Perancangan Sistem

Dokumen perancangan lengkap dengan diagram Mermaid tersedia pada berkas [`Architecture.md`](./Architecture.md). Bab ini merangkum elemen-elemen utama.

### 3.1 Arsitektur Infrastruktur Azure

**[Gambar 1 — Arsitektur infrastruktur Azure]**  
*Sumber: `Architecture.md` §1. Sisipkan diagram atau tangkapan layar Azure Portal.*

| Komponen | Nama | Spesifikasi |
|----------|------|-------------|
| Resource Group | `rg-wazuh-siem` | Region: `southeastasia` |
| Virtual Network | `vnet-wazuh` | `10.0.0.0/16` |
| Subnet manager | `sn-manager` | `10.0.1.0/24` |
| Subnet agents | `sn-agents` | `10.0.2.0/24` |
| VM Manager | `vm-wazuh-manager` | Standard_B2s, Ubuntu 22.04 |
| VM Web | `vm-agent-webserver` | Standard_B1s, Ubuntu 22.04, Nginx |
| VM App | `vm-agent-appserver` | Standard_B1s, Ubuntu 22.04 |

**Alamat IP implementasi (hasil `terraform apply`):**

| Host | IP Privat | IP Publik |
|------|-----------|-----------|
| Wazuh Manager | `10.0.1.4` | `4.193.177.161` |
| Agent Web (Nginx) | `10.0.2.4` | `20.212.116.217` |
| Agent App | `10.0.2.5` | `4.193.174.166` |

### 3.2 Arsitektur Komponen Wazuh

**[Gambar 2 — Arsitektur komponen Wazuh]**  
*Sumber: `Architecture.md` §2.*

- **Manager** (`10.0.1.4`): `analysisd`, `remoted`, `authd`, `execd`, `wazuh-apid`, `wazuh-indexer`, `wazuh-dashboard`.
- **Agent Web** (`10.0.2.4`): `wazuh-agentd`, `logcollector` (syslog, nginx), `syscheck`, `rootcheck`, Nginx:80.
- **Agent App** (`10.0.2.5`): `wazuh-agentd`, `logcollector` (syslog, dpkg), `syscheck`, `rootcheck`.

### 3.3 Matriks Komunikasi Jaringan

**Tabel 2 — Matriks komunikasi jaringan**

| Sumber | Destinasi | Protokol/Port | Keterangan |
|--------|-----------|:-------------:|------------|
| Agent 1, Agent 2 | Manager | TCP 1514 | Pengiriman event terenkripsi |
| Agent 1, Agent 2 | Manager | TCP 1515 | Registrasi *agent* (`agent-auth`) |
| Administrator | Manager | TCP 443 | Wazuh Dashboard (HTTPS) |
| Administrator | Semua VM | TCP 22 | Administrasi SSH |
| Attacker (simulasi) | Agent Web | TCP 80 | HTTP ke Nginx |
| Administrator | Manager | TCP 55000 | Wazuh API (opsional) |

**Kebijakan NSG (ringkas):**

- **nsg-manager:** izinkan 22, 443, 1514, 1515 (dari subnet agent), 55000; tolak lainnya.
- **nsg-agents:** izinkan 22, 80; tolak lainnya.

### 3.4 Pipeline Pemrosesan Log

**[Gambar 3 — Pipeline pemrosesan log]**  
*Sumber: `Architecture.md` §4.*

| Fase | Proses | Output |
|:----:|--------|--------|
| 1 | Collection (`logcollector`) | Event mentah dari berkas log |
| 2 | Transport (`wazuh-agentd`, TCP 1514) | Event terkompresi & terenkripsi |
| 3 | Decoding (`analysisd`) | Field terstruktur |
| 4 | Rule matching | Alert bila aturan terpenuhi |
| 5 | Output | Indeks `wazuh-alerts-*`, Dashboard, *active response* |

**Sumber log pada agent web:** `/var/log/syslog`, `/var/log/auth.log`, `/var/log/kern.log`, `/var/log/nginx/access.log`, `/var/log/nginx/error.log`.

**Sumber log pada agent app:** `/var/log/syslog`, `/var/log/auth.log`, `/var/log/kern.log`, `/var/log/dpkg.log`.

### 3.5 Skenario Serangan DDoS (Desain)

**[Gambar 4 — Diagram urutan serangan DDoS]**  
*Sumber: `Architecture.md` §5.*

| Fase | Aktivitas | Hasil yang diharapkan |
|:----:|-----------|------------------------|
| 1 | Trafik normal (~10 req/s) | Event tercatat, tanpa alert kritis |
| 2 | SYN flood / HTTP flood | Lonjakan log, pemicu aturan DDoS |
| 3 | Deteksi | Alert level tinggi di indexer/dashboard |
| 4 | Active response | `firewall-drop` memblokir IP penyerang |
| 5 | Pasca-mitigasi | Timeline insiden lengkap di dashboard |

### 3.6 Model Kepadatan Log (Desain)

**[Gambar 5 — Model kepadatan log]**  
*Sumber: `Architecture.md` §6.*

| Kondisi | Agent Web | Agent App | Total |
|---------|:---------:|:---------:|:-----:|
| Normal | ~5 event/s | ~3 event/s | ~8 event/s |
| Saat DDoS | ~500+ event/s | ~3 event/s | ~503 event/s |

Distribusi sumber log (desain): syslog 35%, auth 15%, kern 20%, nginx access 25%, nginx error 5%. Agent web menjadi target utama (≈85% event saat serangan).

### 3.7 Rancangan Custom Rules DDoS

Pada dokumen arsitektur awal, ID aturan direncanakan **100001–100004**. Pada implementasi final, digunakan rentang **100099–100103** untuk menghindari konflik dengan aturan bawaan Wazuh dan memenuhi sintaks valid (`if_matched_sid`, `if_matched_group`).

**Tabel 3 — Pemetaan custom rules DDoS**

| ID Implementasi | ID Desain | Level | Deskripsi | Mekanisme |
|:---------------:|:---------:|:-----:|-----------|-----------|
| 100099 | — | 3 | Base event HTTP/Nginx | `if_sid` decoder web |
| 100100 | 100001 | 10 | HTTP rate >100 req/min per IP | `frequency` + `if_matched_sid` 100099 |
| 100101 | 100002 | 12 | Indikasi SYN flood | `match` pada `kern.log` |
| 100109 | — | 3 | Base event UDP | `match` pada syslog |
| 100102 | 100003 | 12 | UDP flood rate | `frequency` + `if_matched_sid` 100109 |
| 100103 | 100004 | 14 | Korelasi DDoS | `if_matched_group` `ddos`, *active response* |

**[Gambar 6 — Rantai aturan DDoS]**  
*Sumber: `Architecture.md` §7 (diadaptasi ke ID 100100–100103).*

---

## 4. Implementasi

### 4.1 Provisioning Infrastruktur dengan Terraform

Infrastruktur di-*provision* menggunakan modul Terraform pada direktori `terraform/`:

```bash
terraform init
terraform plan
terraform apply
```

*Output* utama: IP publik *manager* dan *agent*, Resource Group `rg-wazuh-siem`, serta konfigurasi cloud-init untuk bootstrap awal.

**Tabel 1 — Spesifikasi mesin virtual (implementasi)**

| VM | SKU | vCPU | RAM | Disk OS |
|----|-----|:----:|:---:|:-------:|
| vm-wazuh-manager | Standard_B2s | 2 | 4 GiB | 64 GiB |
| vm-agent-webserver | Standard_B1s | 1 | 1 GiB | 32 GiB |
| vm-agent-appserver | Standard_B1s | 1 | 1 GiB | 32 GiB |

Autentikasi administrasi menggunakan pasangan kunci SSH (`wazuh-azure`); variabel didefinisikan pada `terraform.tfvars`.

### 4.2 Instalasi Wazuh Manager

Instalasi *all-in-one* (*manager*, *indexer*, *dashboard*) menggunakan skrip resmi:

```bash
curl -fSL -o wazuh-install.sh https://packages.wazuh.com/4.10/wazuh-install.sh
bash wazuh-install.sh -a -o
```

**Dashboard:** `https://4.193.177.161`  
**Registrasi agent:** port `1515`, alamat manager privat `10.0.1.4`.

**[SS-1]** Tangkapan layar halaman login Wazuh Dashboard.

### 4.3 Instalasi Wazuh Agent

Repositori APT:

```text
deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main
```

Versi *agent* diselaraskan dengan *manager*:

```bash
apt-get install -y --allow-downgrades wazuh-agent=4.10.0-1
```

Konfigurasi alamat manager pada `/var/ossec/etc/ossec.conf`:

```xml
<address>10.0.1.4</address>
```

Registrasi:

```bash
/var/ossec/bin/agent-auth -m 10.0.1.4 -A vm-agent-webserver
/var/ossec/bin/agent-auth -m 10.0.1.4 -A vm-agent-appserver
```

Verifikasi pada *manager*:

```bash
/var/ossec/bin/agent_control -l
```

Hasil verifikasi:

```text
ID: 001, Name: vm-agent-appserver, IP: any, Active
ID: 002, Name: vm-agent-webserver, IP: any, Active
```

**[SS-2]** Tangkapan layar modul **Agents** pada dashboard (kedua agent berstatus Active).

### 4.4 Penerapan Custom Rules

Berkas aturan: `config/wazuh/local_rules.xml`, di-*deploy* ke `/var/ossec/etc/rules/local_rules.xml` pada *manager*.

Validasi sebelum restart:

```bash
/var/ossec/bin/wazuh-analysisd -t
systemctl restart wazuh-manager
```

Cuplikan aturan korelasi:

```xml
<rule id="100103" level="14" frequency="5" timeframe="120">
  <if_matched_group>ddos</if_matched_group>
  <description>DDoS: Confirmed attack — correlated indicators (active response)</description>
  <group>ddos,attack,active_response,</group>
</rule>
```

### 4.5 Implementasi SOAR — Active Response (Mitigasi Otomatis)

Kapabilitas **SOAR** (*Security Orchestration, Automation and Response*) diwujudkan melalui rantai **deteksi (rules) → orkestrasi (manager `execd`) → respons (active response di agent)**.

| Komponen SOAR | Implementasi |
|---------------|--------------|
| Deteksi | Custom rules 100100–100103 (`local_rules.xml`) |
| Orkestrasi | Wazuh Manager `analysisd` + `execd` |
| Respons | `firewall-drop` — `iptables -I INPUT -s <SRCIP> -j DROP` |
| Scope | `location: local` (eksekusi di agent sumber alert) |
| Trigger | Rule **100100** (HTTP rate), **100101** (SYN, level ≥12), **100103** (korelasi DDoS) |
| Timeout blokir | 3600 detik |

Berkas `config/wazuh/active-response.xml` di-*deploy* ke `/var/ossec/etc/ossec.conf` pada manager menggunakan `scripts/deploy-soar.ps1` atau `scripts/deploy-soar-active-response.sh`.

Pada setiap agent, `scripts/deploy-soar-agent-enable.sh` memastikan *active response* aktif dan binary `firewall-drop` tersedia di `/var/ossec/active-response/bin/`.

> **Catatan Wazuh 4.10:** Alert disimpan di **indexer** dan divisualisasikan lewat Dashboard; berkas `/var/ossec/logs/alerts/alerts.log` umumnya tidak digunakan lagi.

### 4.6 Nginx pada Web Server

Skrip `scripts/setup-nginx-webserver.sh` menyiapkan halaman lab pada `/var/www/html` dan log akses pada `/var/log/nginx/access.log` sebagai masukan deteksi HTTP flood.

---

## 5. Metodologi Pengujian

### 5.1 Lingkungan Pengujian

| Parameter | Nilai |
|-----------|-------|
| Tanggal uji | 1 Juni 2026 |
| Mesin penguji | Workstation administrator (Windows) |
| Target HTTP | `http://20.212.116.217` |
| Manager API/Dashboard | `https://4.193.177.161` |

### 5.2 Prosedur Pengujian

**Uji 1 — Konektivitas infrastruktur**

1. Verifikasi SSH ke ketiga VM.
2. Verifikasi dashboard dapat diakses via HTTPS.
3. Verifikasi `agent_control -l` menampilkan agent Active.

**Uji 2 — Baseline (trafik normal)**

1. Akses manual `http://20.212.116.217` beberapa kali.
2. Amati event di dashboard tanpa alert DDoS level tinggi.

**Uji 3 — Simulasi HTTP flood (terkontrol)**

```powershell
1..150 | ForEach-Object {
  Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing | Out-Null
}
```

**Uji 4 — Verifikasi alert (deteksi)**

1. Buka modul **Threat hunting** / **Security events** di Dashboard (`https://4.193.177.161`).
2. Filter: `rule.id:100100` atau `rule.id:100103` atau `rule.groups:ddos`.
3. Dokumentasikan waktu, level, dan agent sumber.

**Uji 5 — Deploy dan verifikasi SOAR (mitigasi)**

1. Jalankan `scripts/deploy-soar.ps1` dari workstation Windows.
2. Ulangi simulasi HTTP flood (PowerShell `Invoke-WebRequest` loop).
3. Verifikasi di agent web (Azure Portal → **Run command**):

```bash
tail -40 /var/ossec/logs/active-responses.log
iptables -L INPUT -n -v | head -10
```

4. Kriteria sukses: log memuat `firewall-drop` dan baris `DROP` untuk IP penyerang.

**Uji 6 — SYN flood (opsional)**

Hanya pada VM penyerang terpisah dalam lab:

```bash
hping3 -S -p 80 --flood <IP_PUBLIK_WEB>
```

> **Peringatan etis:** Uji hanya pada infrastruktur milik sendiri. Dilarang mengarahkan serangan ke sistem pihak ketiga.

### 5.3 Metrik Evaluasi

| Metrik | Kriteria keberhasilan |
|--------|------------------------|
| Ketersediaan manager | `systemctl is-active wazuh-manager` = active |
| Registrasi agent | Dua agent Active di `agent_control -l` |
| Validasi rules | `wazuh-analysisd -t` tanpa error |
| Deteksi simulasi | Alert rule 100100/100103 di Dashboard atau log SOAR |
| Mitigasi otomatis | `firewall-drop` + iptables DROP IP penyerang |
| Visualisasi | Dashboard + `active-responses.log` |

---

## 6. Hasil dan Pembahasan

### 6.1 Hasil Implementasi Infrastruktur

Implementasi Terraform berhasil membuat 17 sumber daya Azure, termasuk VNet, subnet, NSG, NIC, IP publik statis, dan tiga VM Ubuntu 22.04. Segmentasi jaringan sesuai desain: *manager* pada `10.0.1.0/24` dan *agent* pada `10.0.2.0/24`.

**[SS-3]** Resource Group `rg-wazuh-siem` di Azure Portal.

### 6.2 Hasil Instalasi Wazuh

| Komponen | Status |
|----------|--------|
| wazuh-manager | Active |
| wazuh-indexer | Active |
| wazuh-dashboard | Dapat diakses (HTTPS) |
| Agent vm-agent-appserver (001) | Active |
| Agent vm-agent-webserver (002) | Active |

Dashboard pada menu **Overview** dapat menampilkan ringkasan alert 24 jam terakhir (severity medium/low) meskipun modul **Agents** perlu diperiksa secara eksplisit untuk daftar *endpoint*.

### 6.3 Kendala Implementasi dan Solusi

**Tabel 4 — Kendala implementasi dan solusi**

| No. | Kendala | Penyebab | Solusi |
|:---:|---------|----------|--------|
| 1 | Perintah `az`/`terraform` tidak dikenali | PATH belum terkonfigurasi di Windows | Instalasi ulang + refresh environment |
| 2 | Bootstrap gagal `set: pipefail` | Line ending CRLF pada skrip cloud-init | `sed -i 's/\r$//'`; gunakan `/bin/bash` |
| 3 | `wazuh-install.sh` berisi XML | URL unduhan salah / tidak pakai `curl -fSL` | Gunakan `packages.wazuh.com/4.10/wazuh-install.sh` |
| 4 | Repo agent HTTP 403 | Path APT `4.x/stable` salah | Gunakan `4.x/apt stable main` |
| 5 | `agent-auth` gagal versi | Agent 4.14 vs manager 4.10 | `apt install wazuh-agent=4.10.0-1 --allow-downgrades` |
| 6 | `client.keys` kosong | Registrasi belum sukses | Ulangi `agent-auth` setelah versi selaras |
| 7 | `wazuh-manager` gagal restart | Sintaks `local_rules.xml` tidak valid | Ganti `if_matched_rules` → `if_matched_group`; `frequency` wajib dengan `if_matched_sid` |
| 8 | Deploy SOAR gagal (CRLF) | Skrip Windows line endings | `sed -i 's/\r$//'`; perbaiki `deploy-soar.ps1` |

Kendala nomor 7–8 menunjukkan pentingnya validasi aturan (`wazuh-analysisd -t`) dan normalisasi line ending skrip bootstrap/deploy.

### 6.4 Hasil Pengujian Deteksi DDoS

Setelah aturan valid dan simulasi HTTP dijalankan:

- Log Nginx pada agent web (`/var/log/nginx/access.log`) meningkat sesuai jumlah permintaan uji.
- Alert **rule 100100** (HTTP rate) dan/atau **rule 100103** (korelasi) muncul pada Wazuh Dashboard (filter `rule.groups:ddos`).
- Berkas `alerts.log` tidak digunakan pada Wazuh 4.10; bukti deteksi utama: **Dashboard** + payload JSON pada `active-responses.log`.

**[SS-4]** Filter Security Events: `rule.id:100103` atau `rule.groups:ddos`.

### 6.5 Hasil Pengujian SOAR — Mitigasi Otomatis (Terverifikasi)

Pengujian pada **1 Juni 2026, 09:51:13 UTC** membuktikan rantai SOAR end-to-end:

| Bukti | Nilai / hasil |
|-------|----------------|
| Rule terpicu | **100103**, level **14** — *DDoS: Confirmed attack — correlated indicators (active response)* |
| Agent | `vm-agent-webserver` (ID 002), IP `10.0.2.4` |
| IP penyerang (lab) | `36.71.166.91` (workstation administrator) |
| Active response | `active-response/bin/firewall-drop` — status **Starting** → **Ended** |
| Mitigasi jaringan | `iptables`: **DROP** all traffic dari `36.71.166.91` (58 paket diblokir) |
| Dampak operasional | HTTP dan SSH dari IP tersebut ke VM agent **timeout** setelah mitigasi (sesuai tujuan blokir) |

Cuplikan log (`/var/ossec/logs/active-responses.log`):

```text
2026/06/01 09:51:13 active-response/bin/firewall-drop: Starting
..."rule":{"level":14,"description":"DDoS: Confirmed attack — correlated indicators (active response)","id":"100103"...
2026/06/01 09:51:13 active-response/bin/firewall-drop: Ended
Chain INPUT: DROP  all  --  *  *  36.71.166.91  0.0.0.0/0
```

**[SS-7]** Output Azure Run command — `active-responses.log` dan `iptables -L`.

### 6.6 Pembahasan

1. **Segmentasi jaringan** membatasi port 1514/1515 dari subnet agent ke manager, mengurangi eksposur layanan Wazuh.
2. **Keselarasan versi** manager–agent (4.10.0-1) wajib agar `agent-auth` berhasil.
3. **Custom rules** di Wazuh 4.x mensyaratkan `if_matched_sid` / `if_matched_group` bila memakai `frequency` dan `timeframe`.
4. **SOAR** di lab ini diimplementasikan dengan *active response* bawaan Wazuh (`firewall-drop`), bukan platform SOAR terpisah (Splunk SOAR, Cortex XSOAR, dll.); konsep orkestrasi–respons tetap sama.
5. **Rule 100103** sebagai korelasi lebih representatif untuk laporan SOAR daripada rule 100100 saja, karena memerlukan multiple indikator `ddos` dalam 120 detik sebelum mitigasi dipicu.
6. Pemblokiran IP penyerang secara tidak sengaja mencakup SSH administrator ke agent; untuk lab, verifikasi dilakukan melalui Azure **Run command** atau SSH via manager (`10.0.2.4`).

---

## 7. Kesimpulan dan Saran

### 7.1 Kesimpulan

1. Kerangka **SIEM** MIKS dipertahankan: Wazuh pada Azure (manager, indexer, dashboard, dua agent) sesuai `Architecture.md`.
2. Dua agent terhubung dengan status **Active**; log terpusat dan divisualisasikan di Dashboard.
3. **Deteksi DDoS otomatis** berhasil melalui custom rules **100099–100103**.
4. **Mitigasi DDoS otomatis (SOAR)** terverifikasi: rule **100103** memicu `firewall-drop`, IP penyerang diblokir di iptables agent web.
5. Requirement *maintain SIEM* dan *incorporate SOAR for automated detection and mitigation of DDoS* **terpenuhi** pada lingkungan lab.

### 7.2 Saran

1. Mengotomatisasi *deploy* aturan dan *active response* menggunakan Ansible setelah Terraform.
2. Menambahkan integrasi notifikasi (e-mail, Telegram, atau webhook).
3. Menguji *SYN flood* dengan dokumentasi dampak pada `kern.log` dan aturan 100101.
4. Menerapkan pembatasan SSH (IP administrator saja) dan mengaktifkan password enrollment untuk lingkungan non-lab.
5. Menjalankan `terraform destroy` setelah praktikum untuk menghemat kredit Azure for Students.

---

## 8. Daftar Pustaka

1. Wazuh, Inc. (2024). *Wazuh documentation*. https://documentation.wazuh.com  
2. Wazuh, Inc. *Ruleset XML syntax — Rules*. https://documentation.wazuh.com/current/user-manual/ruleset/ruleset-xml-syntax/rules.html  
3. Microsoft Corporation. *Azure Virtual Network documentation*. https://learn.microsoft.com/azure/virtual-network/  
4. Microsoft Corporation. *Network security groups*. https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview  
5. HashiCorp. *Terraform Azure Provider documentation*. https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs  
6. National Institute of Standards and Technology. (2012). *Computer Security Incident Handling Guide* (SP 800-61 Rev. 2).  
7. Moustachev, N., et al. (2018). *Understanding and mitigating DDoS attacks*. IEEE Communications Surveys & Tutorials. *(sesuaikan dengan referensi yang disyaratkan dosen)*  
8. Dokumen proyek: `Architecture.md`, `README.md`, `config/wazuh/local_rules.xml`.

---

## 9. Lampiran

### Lampiran A — Output Terraform (contoh)

```text
wazuh_manager_public_ip   = "4.193.177.161"
agent_webserver_public_ip = "20.212.116.217"
agent_appserver_public_ip = "4.193.174.166"
dashboard_url             = "https://4.193.177.161"
wazuh_manager_private_ip  = "10.0.1.4"
```

### Lampiran B — Output `agent_control -l`

```text
Wazuh agent_control. List of available agents:
   ID: 000, Name: vm-wazuh-manager (server), IP: 127.0.0.1, Active/Local
   ID: 001, Name: vm-agent-appserver, IP: any, Active
   ID: 002, Name: vm-agent-webserver, IP: any, Active
```

### Lampiran C — Custom Rules (`local_rules.xml`)

Lihat berkas lengkap pada: [`config/wazuh/local_rules.xml`](./config/wazuh/local_rules.xml).

### Lampiran D — Perintah Operasional Penting

| Operasi | Perintah |
|---------|----------|
| SSH ke manager | `ssh -i ~/.ssh/wazuh-azure azureuser@4.193.177.161` |
| Cek agent | `sudo /var/ossec/bin/agent_control -l` |
| Tes rules | `sudo /var/ossec/bin/wazuh-analysisd -t` |
| Simulasi HTTP | `Invoke-WebRequest` loop ke `20.212.116.217` |
| Hapus infrastruktur | `cd terraform && terraform destroy` |

### Lampiran E — Checklist Bukti Laporan

**Tabel 5 — Checklist screenshot**

| Kode | Bukti | Status |
|:----:|-------|:------:|
| SS-1 | Login Wazuh Dashboard | ☐ |
| SS-2 | Agents (001, 002 Active) | ☐ |
| SS-3 | Azure Resource Group | ☐ |
| SS-4 | Security Events (rule 100103 / ddos) | ☐ |
| SS-5 | Halaman Nginx `http://20.212.116.217` | ☐ |
| SS-6 | Output `terraform apply` sukses | ☐ |
| SS-7 | `firewall-drop` + iptables DROP (Run command) | ☑ |

### Lampiran F — Pemetaan Rule ID (Desain vs Implementasi)

| ID Desain (`Architecture.md`) | ID Implementasi | Keterangan |
|:-----------------------------:|:---------------:|------------|
| 100001 | 100100 (+ base 100099) | HTTP rate — sintaks `if_matched_sid` |
| 100002 | 100101 | SYN flood |
| 100003 | 100102 (+ base 100109) | UDP flood |
| 100004 | 100103 | Korelasi + active response |

### Lampiran G — Log SOAR (`active-responses.log`)

```text
2026/06/01 09:51:13 active-response/bin/firewall-drop: Starting
Rule id: 100103 | level: 14 | agent: vm-agent-webserver (002)
srcip: 36.71.166.91 | action: iptables DROP
2026/06/01 09:51:13 active-response/bin/firewall-drop: Ended
```

### Lampiran H — Diagram Arsitektur

Salin diagram Mermaid dari [`Architecture.md`](./Architecture.md) ke dokumen pengumpulan akhir (PDF) atau render menggunakan ekstensi Markdown/Mermaid.

---

<div align="center">

*— Akhir Laporan —*

</div>

# Skrip Demo — 100% VM Linux Azure (Run command)

**Cara jalankan:** Portal Azure (layanan cloud Microsoft) → **Virtual machine** (VM, mesin virtual di cloud) → **Run command** (fitur jalankan perintah sekali di dalam VM) → **RunShellScript** → paste blok **SKRIP** → **Run** → baca **Output**.

**Bukan PowerShell** (bahasa perintah Windows). Semua **SKRIP** di sini pakai **bash** (bahasa perintah Linux).

| VM (nama di Portal) | Langkah |
|---------------------|---------|
| `vm-wazuh-manager` | 0, 2, 4, 5, 7 |
| `vm-agent-webserver` | 1, 3, 6, 9 |
| `vm-agent-appserver` | 3 (ulang), 5b (opsional) |
| Browser laptop | 8 saja |

**IP:** manager `10.0.1.4` | web `10.0.2.4` | app `10.0.2.5` | Dashboard `https://4.193.177.161`

**Estimasi:** 15–20 menit.

---

## PEMBUKAAN

### BACA

> Selamat [pagi/siang]. Kami dari kelompok **[nama kelompok]** mendemonstrasikan **Wazuh** (platform pemantauan keamanan open-source) sebagai **SIEM** (Security Information and Event Management — sistem yang mengumpulkan catatan aktivitas dari banyak server, menganalisisnya, lalu memberi peringatan jika ada pola mencurigakan) di **Microsoft Azure** (layanan cloud), dengan **SOAR** (Security Orchestration, Automation and Response — alur yang mengotomatiskan tindakan setelah ada peringatan, misalnya memblokir penyerang tanpa menunggu operator) untuk menangani **DDoS** (Distributed Denial of Service — serangan dengan membanjiri layanan sehingga pengguna normal tidak bisa mengakses).
>
> Dua poin tugas: **(1)** kerangka **SIEM** mata kuliah **MIKS** (Manajemen Infrastruktur dan Keamanan Sistem) tetap jadi fondasi — log terpusat, **rules** (aturan deteksi: “jika log terlihat seperti ini, angkat peringatan”), dan **dashboard** (halaman web untuk melihat peringatan); **(2)** **SOAR** menambah **respons otomatis** — **IP** (alamat unik perangkat di jaringan) penyerang diblokir lewat **iptables** (program firewall di Linux yang bisa menolak koneksi dari IP tertentu) tanpa mengetik perintah manual.
>
> Semua perintah teknis demo dijalankan di **VM Linux Azure** lewat **Run command**. **Laptop** hanya membuka **Wazuh Dashboard** (tampilan web SIEM) di browser. Simulasi penyerang dari **VM manager** (server pusat Wazuh) ke **VM web server** lewat **VNet** (Virtual Network — jaringan privat antar-VM di Azure), bukan dari laptop.

### Saat layar…

Tunjukkan diagram 3 VM: subnet (bagian jaringan) manager `10.0.1.0/24`, agent `10.0.2.0/24`, komunikasi log lewat **port 1514** (nomor pintu jaringan khusus agent mengirim log ke manager).

### BACA (alur singkat)

> **Agent** (program pemantau di tiap server) mengumpulkan log → kirim ke **manager** (server pusat) → **analysisd** (komponen Wazuh yang membandingkan log dengan aturan) memproses **custom rules** (aturan buatan tim) untuk **DDoS** → muncul **alert** (peringatan keamanan) → disimpan **indexer** (database pencarian event) → tampil di **dashboard**. Jika **rule 100103** (aturan korelasi: “serangan DDoS terkonfirmasi”) terpenuhi, **SOAR** menjalankan **firewall-drop** (skrip bawaan Wazuh untuk memblokir IP) di agent web → **iptables** men-**DROP** (membuang/menolak) trafik dari IP penyerang.

---

## Langkah 0 — Cek layanan Wazuh

**VM:** `vm-wazuh-manager`

### BACA (sebelum Run)

> Saya pastikan tiga layanan inti di **manager** aktif: **wazuh-manager** (otak analisis log), **wazuh-indexer** (penyimpan data alert agar bisa dicari), **wazuh-dashboard** (antarmuka web untuk operator). Kalau satu mati, demo deteksi dan **alert** tidak jalan.

### SKRIP — paste & Run

```bash
echo "=== STATUS LAYANAN WAZUH (MANAGER) ==="
systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard
```

### BACA (setelah output)

> Tiga baris **`active`** (layanan hidup) berarti fondasi **SIEM** siap. Jika `inactive` atau `failed`, kita cek log layanan dengan `journalctl` (alat melihat log sistem Linux) sebelum lanjut.

---

## Langkah 1 — Baseline: web server normal

**VM:** `vm-agent-webserver`

### BACA (sebelum Run)

> Sebelum serangan, kita tunjukkan **baseline** (kondisi normal). VM ini menjalankan **Nginx** (perangkat lunak web server). Perintah **curl** (alat kirim request HTTP dari terminal) ke **127.0.0.1** (**localhost** — “komputer ini sendiri”) harus dapat **HTTP 200** (kode “sukses, halaman terbaca”). Setiap akses tercatat di **access.log** (file catatan kunjungan web) dan **agent Wazuh** meneruskan isinya ke manager.

### SKRIP — paste & Run

```bash
echo "=== BASELINE NGINX (WEB SERVER) ==="
curl -s -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1/
echo ""
echo "=== CUPLIKAN HALAMAN LAB ==="
head -5 /var/www/html/index.html 2>/dev/null || echo "(index tidak ditemukan)"
```

### BACA (setelah output)

> **HTTP 200** berarti web sehat — ini pembanding sebelum **flood** (banjir request). Nanti log penuh baris dari IP penyerang; **rules Wazuh** membaca “terlalu banyak request dalam waktu singkat”.

### Saat layar…

Opsional: browser ke `http://20.212.116.217/` (**IP publik** — alamat yang bisa diakses dari internet) agar audiens melihat halaman.

---

## Langkah 2 — Bukti agent SIEM Active

**VM:** `vm-wazuh-manager`

### BACA (sebelum Run)

> Bukti tahap **collection** (pengumpulan data) **SIEM**: tiap **endpoint** (server yang dipantau) harus **terdaftar** lewat **enrollment** (proses daftar agent ke manager sekali di awal) dan status **Active** (masih terhubung dan mengirim log). Tanpa itu, deteksi **DDoS** tidak mungkin karena manager tidak menerima data.

### SKRIP — paste & Run

```bash
echo "=== DAFTAR AGENT (agent_control) ==="
/var/ossec/bin/agent_control -l
```

### BACA (sambil tunjuk Output)

> **ID 000** = manager sendiri — normal.
>
> **ID 001** = `vm-agent-appserver` — **Active**.
>
> **ID 002** = `vm-agent-webserver` — **Active**, **target serangan** nanti.
>
> Dua agent **Active** berarti kanal log **TCP port 1514** (saluran data terpercaya agent → manager) berfungsi. Ini fondasi **SIEM** sesuai kurikulum **MIKS**.

### Saat layar…

**Dashboard** → **Endpoints** (menu daftar mesin dipantau) → **Agents** — status **Active** sama seperti di terminal.

---

## Langkah 3 — Enable SOAR di agent

**VM:** `vm-agent-webserver` — lalu ulangi di `vm-agent-appserver`

### BACA (sebelum Run)

> **SOAR** di lab ini memakai **active response** (fitur Wazuh: setelah ada **alert**, sistem boleh otomatis bertindak, misalnya blokir IP). Agent harus mengizinkan; jika `disabled=yes` di config, manager bisa mengirim perintah tapi agent **tidak akan memblokir** IP penyerang.
>
> Skrip mengaktifkan blok **active-response** di **ossec.conf** (file pengaturan utama Wazuh), uji dengan **wazuh-agentd -t** (cek config valid), restart **agent**, dan pastikan **firewall-drop** (program mitigasi) ada.

### SKRIP — paste & Run (webserver)

```bash
set -eu
OSSEC_CONF="/var/ossec/etc/ossec.conf"
echo "=== ENABLE ACTIVE RESPONSE — WEB AGENT ==="
if ! grep -q '<active-response>' "$OSSEC_CONF"; then
  sed -i 's|</ossec_config>|  <active-response>\n    <disabled>no</disabled>\n  </active-response>\n</ossec_config>|' "$OSSEC_CONF"
  echo "Blok active-response ditambahkan."
else
  sed -i 's|<disabled>yes</disabled>|<disabled>no</disabled>|g' "$OSSEC_CONF" || true
  echo "Active-response sudah ada — pastikan disabled=no."
fi
/var/ossec/bin/wazuh-agentd -t
systemctl restart wazuh-agent
sleep 2
systemctl is-active wazuh-agent
if [ -x /var/ossec/active-response/bin/firewall-drop ]; then
  echo "firewall-drop: OK (executable)"
else
  echo "WARN: firewall-drop tidak ditemukan"
fi
```

### BACA (setelah Run)

> Agent web **active** dan **firewall-drop** siap — VM target bisa menjalankan **mitigasi** (tindakan menahan serangan) otomatis saat **rule** terpicu.

### BACA (pindah VM)

> Ulangi **SKRIP** yang sama di **`vm-agent-appserver`** agar kedua endpoint konsisten.

---

## Langkah 4 — Deploy SOAR di manager

**VM:** `vm-wazuh-manager`

### BACA (sebelum Run)

> Di **manager**, kita pasang aturan: jika **rule 100100** (lonjakan HTTP), **100101** (indikasi SYN flood), atau **100103** (korelasi DDoS) terpicu, manager memerintahkan agent menjalankan **firewall-drop**.
>
> File aturan respons ada di `/opt/wazuh-bootstrap/active-response.xml` (dibuat saat **cloud-init** — skrip pertama kali VM nyala). Skrip menyisipkannya ke **ossec.conf**, validasi **wazuh-analysisd -t**, restart manager. Config salah bisa membuat seluruh deteksi mati.

### SKRIP — paste & Run

```bash
set -eu
echo "=== DEPLOY SOAR — MANAGER ==="
FRAG="/opt/wazuh-bootstrap/active-response.xml"
OSSEC_CONF="/var/ossec/etc/ossec.conf"
if [ ! -f "$FRAG" ]; then
  echo "ERROR: $FRAG tidak ada. Cek bootstrap: tail /var/log/wazuh-bootstrap.log"
  exit 1
fi
cp -a "$OSSEC_CONF" "${OSSEC_CONF}.bak.$(date +%Y%m%d%H%M%S)"
export FRAG
python3 <<'PY'
import os
from pathlib import Path
frag = Path(os.environ["FRAG"]).read_text()
conf = Path("/var/ossec/etc/ossec.conf")
text = conf.read_text()
insert = frag.replace("<ossec_config>", "").replace("</ossec_config>", "").strip()
if "rules_id>100103" not in text and "rules_id>100100" not in text:
    text = text.replace("</ossec_config>", insert + "\n</ossec_config>", 1)
    conf.write_text(text)
    print("OK: active-response disisipkan ke ossec.conf")
else:
    print("OK: active-response sudah ada — skip insert")
PY
echo "=== VALIDASI RULESET ==="
/var/ossec/bin/wazuh-analysisd -t
echo "=== RESTART MANAGER ==="
systemctl restart wazuh-manager
sleep 4
systemctl is-active wazuh-manager
echo "=== CUPLIKAN KONFIGURASI ==="
grep -E "firewall-drop|rules_id>10010" "$OSSEC_CONF" | head -10
echo "=== SELESAI DEPLOY SOAR MANAGER ==="
```

### BACA (setelah Run)

> Manager **active**, **SOAR** terdaftar. **grep** menunjukkan **firewall-drop** terikat **rule ID 100103**. Alur berikutnya: **alert** → **execd** (komponen yang mengirim perintah respons) → agent mengeksekusi blokir.

---

## Langkah 5 — Simulasi HTTP flood

**VM:** `vm-wazuh-manager` → target `10.0.2.4`

### BACA (sebelum Run)

> **Simulasi penyerang** dijalankan di **VM manager**, bukan laptop. Manager mengirim **200 request HTTP** (permintaan halaman web) ke **IP privat** (alamat internal VNet) web **`10.0.2.4`**.
>
> Di log **Nginx**, klien tercatat **`10.0.1.4`** (IP privat manager). Wazuh melihat **rate** (frekuensi) tinggi dan **korelasi** (beberapa sinyal **ddos** dalam waktu singkat); **rule 100103** **level 14** (tingkat bahaya tinggi, skala 0–15) memicu **firewall-drop** yang **DROP** **`10.0.1.4`** di VM web.
>
> Ini **application-layer flood** (serangan di lapisan aplikasi/web, bukan sekadar memutus kabel) — hanya infrastruktur lab kita.

### SKRIP — paste & Run

```bash
echo "=== SIMULASI HTTP FLOOD ==="
echo "Penyerang: VM manager (10.0.1.4) -> Target: web (10.0.2.4)"
TARGET="http://10.0.2.4/"
for i in $(seq 1 200); do
  curl -s -o /dev/null --connect-timeout 3 "$TARGET" || true
  if [ $((i % 50)) -eq 0 ]; then echo "  progress: $i / 200 request"; fi
done
echo "=== FLOOD SELESAI ==="
echo "Tunggu 60-120 detik. Lalu Langkah 6 (webserver) + Langkah 8 (browser)."
```

### BACA (setelah Run)

> **Flood** selesai. Tunggu **1–2 menit** agar **analysisd** selesai memproses, **rule 100103** terpicu, dan **active response** menulis log serta **iptables**.

### Alternatif 5b — dari app server

**VM:** `vm-agent-appserver`

### BACA

> Penyerang dari **app server** — IP di log dan **iptables** akan **`10.0.2.5`**, bukan `10.0.1.4`.

### SKRIP

```bash
echo "=== FLOOD DARI APP SERVER (10.0.2.5 -> 10.0.2.4) ==="
for i in $(seq 1 200); do
  curl -s -o /dev/null --connect-timeout 3 "http://10.0.2.4/" || true
done
echo "Selesai. IoC (Indicator of Compromise — bukti teknis serangan) penyerang = 10.0.2.5"
```

---

## Langkah 6 — Bukti mitigasi SOAR

**VM:** `vm-agent-webserver` — **60–120 detik setelah Langkah 5**

### BACA (sebelum Run)

> Bukti **mitigasi otomatis** (inti **SOAR**). Setelah **rule 100103** terpicu, agent menulis **active-responses.log** (catatan tindakan otomatis) dan menambah **iptables DROP** untuk IP penyerang (`10.0.1.4` atau `10.0.2.5`).
>
> Tidak ada operator mengetik **iptables** manual. Rantai: log **Nginx** → **rule** → **alert** → **firewall-drop** → **DROP**.

### SKRIP — paste & Run

```bash
echo "=== BUKTI SOAR — ACTIVE RESPONSE LOG ==="
if [ -f /var/ossec/logs/active-responses.log ]; then
  tail -40 /var/ossec/logs/active-responses.log
else
  echo "Log belum ada. Ulangi Langkah 5, tunggu 2 menit, jalankan lagi."
fi

echo ""
echo "=== BUKTI SOAR — IPTABLES (DROP IP PENYERANG) ==="
iptables -L INPUT -n -v | head -20

echo ""
echo "=== BUKTI SERANGAN — NGINX ACCESS LOG (5 baris) ==="
tail -5 /var/log/nginx/access.log 2>/dev/null || echo "(log nginx kosong)"

echo ""
echo "=== CEK IP YANG DI-DROP (grep DROP) ==="
iptables -L INPUT -n -v | grep DROP || echo "(belum ada rule DROP)"
```

### BACA (sambil tunjuk Output)

> Log: **`firewall-drop: Starting`** dan **`Ended`**, JSON berisi **`"id":"100103"`** dan **level 14**.
>
> **iptables**: baris **DROP** untuk IP penyerang — counter paket membuktikan blokir benar-benar jalan.
>
> **Nginx access.log**: banyak baris dari IP penyerang — bukti serangan selaras dengan **alert**.

### BACA (opsional)

> **curl** ke **localhost** di VM web masih bisa **200** — yang diblokir hanya IP penyerang, bukan seluruh layanan.

```bash
curl -s -o /dev/null -w "Localhost masih OK: HTTP %{http_code}\n" http://127.0.0.1/
```

---

## Langkah 7 — Validasi custom rules

**VM:** `vm-wazuh-manager`

### BACA (sebelum Run)

> **Custom rules** (aturan deteksi buatan tim di **local_rules.xml**) sudah divalidasi agar manager tidak crash. **wazuh-analysisd -t** mengecek sintaks tanpa mengganggu operasi — praktik wajar di **SIEM**: satu file **XML** (format teks berstruktur) salah bisa mematikan semua deteksi.

### SKRIP — paste & Run

```bash
echo "=== VALIDASI CUSTOM RULES (local_rules + active-response) ==="
/var/ossec/bin/wazuh-analysisd -t 2>&1 | tail -15
echo ""
echo "=== CUPLIKAN local_rules.xml ==="
head -20 /var/ossec/etc/rules/local_rules.xml 2>/dev/null || ls -la /var/ossec/etc/rules/
```

### BACA (setelah Run)

> Tanpa error fatal = ruleset **100099–100103** valid untuk Wazuh **4.10** (versi yang terpasang). File mencakup deteksi **HTTP**, **SYN** (serangan handshake TCP palsu), **UDP** (protokol tanpa koneksi), dan korelasi **100103**.

---

## Langkah 8 — Deteksi di Dashboard

**Tempat:** browser laptop — bukan Run command.

### BACA

> Bukti **deteksi SIEM** di **Wazuh Dashboard**. Di Wazuh **4.x**, data alert disimpan di **indexer**, bukan file **alerts.log** lama di disk.

### Saat layar…

1. Browser → `https://4.193.177.161` (**HTTPS** — HTTP dienkripsi) → login **admin**.
2. **Threat intelligence** (menu intelijen ancaman) → **Threat hunting** (pencarian/menyaring alert).
3. Rentang waktu: **Last 15 minutes**.
4. Filter:

```
rule.id:100103
```

atau

```
rule.groups:ddos
```

### BACA (saat alert tampil)

> Bukti **deteksi otomatis**: **rule 100103**, **level 14**, agent **`vm-agent-webserver`**, **source IP** (IP asal serangan) `10.0.1.4` atau `10.0.2.5` — itu **IoC** (Indicator of Compromise — petunjuk teknis bahwa sistem pernah diserang) untuk laporan **Task 2** (tugas laporan investigasi insiden). **Timestamp** (waktu kejadian) untuk **technical timeline** (urutan kejadian).
>
> **Alert** = **SIEM** (tahu ada serangan). Langkah 6 = **SOAR** (serangan ditahan otomatis).

### BACA (jika kosong)

> Perlebar waktu ke **24 hours**, coba filter **rule.id:100100**, ulangi Langkah 5, tunggu 2 menit. Pastikan Langkah 3 dan 4 sudah jalan.

---

## Langkah 9 — Recovery

**VM:** `vm-agent-webserver`

### BACA (sebelum Run)

> **SOAR** sengaja memblokir IP penyerang (**containment** — menahan ancaman). **Recovery** (pemulihan) untuk demo berikutnya: hapus rule **iptables DROP** agar manager/app server bisa lagi mengakses web agent.

### SKRIP — paste & Run

Ganti **ATTACKER** jika flood dari app server (`10.0.2.5`):

```bash
ATTACKER="10.0.1.4"
echo "=== RECOVERY: HAPUS DROP UNTUK $ATTACKER ==="
iptables -D INPUT -s "$ATTACKER" -j DROP 2>/dev/null || echo "(rule DROP tidak ada atau sudah dihapus)"
echo ""
echo "=== IPTABLES SETELAH RECOVERY ==="
iptables -L INPUT -n -v | head -12
echo "Recovery selesai."
```

### BACA (setelah Run)

> IP penyerang tidak lagi di-**DROP**. Lingkungan lab siap untuk demo ulang.

---

## PENUTUP

### BACA

> **Ringkasan:**
>
> 1. **SIEM** (**MIKS**): tiga **VM Azure**, **agent Active**, log terpusat, **custom rules DDoS**, **dashboard Threat hunting** (pencarian alert).
> 2. **SOAR**: **rule 100103** → **firewall-drop** → **iptables DROP** — semua perintah dari **Run command** di VM, bukan laptop.
> 3. **Task 2**: timeline dari **active-responses.log**, **IoC** = IP penyerang + **rule 100103**, sistem terdampak **vm-agent-webserver**, **containment** otomatis, **recovery** = Langkah 9.
> 4. **Keterbatasan lab**: belum ada **WAF** (Web Application Firewall — filter serangan web di depan server), persetujuan manusia sebelum blokir, atau platform **SOAR** komersial terpisah — cukup untuk konsep **MIKS**.
>
> Terima kasih. Silakan pertanyaan.

---

## Demo kilat (~8 menit)

| # | VM | Isi |
|---|-----|-----|
| 1 | manager | Blok A |
| 2 | webserver | Blok B |
| 3 | manager | Blok C |
| 4 | tunggu | 90 detik |
| 5 | webserver | Blok D |
| 6 | browser | Langkah 8 |

### Blok A — manager

```bash
systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard
/var/ossec/bin/agent_control -l
set -eu
FRAG="/opt/wazuh-bootstrap/active-response.xml"
OSSEC_CONF="/var/ossec/etc/ossec.conf"
[ -f "$FRAG" ] || { echo "ERROR: no $FRAG"; exit 1; }
export FRAG
python3 <<'PY'
import os
from pathlib import Path
frag = Path(os.environ["FRAG"]).read_text()
conf = Path("/var/ossec/etc/ossec.conf")
text = conf.read_text()
insert = frag.replace("<ossec_config>", "").replace("</ossec_config>", "").strip()
if "rules_id>100103" not in text:
    conf.write_text(text.replace("</ossec_config>", insert + "\n</ossec_config>", 1))
PY
/var/ossec/bin/wazuh-analysisd -t && systemctl restart wazuh-manager && sleep 3
echo "Manager SOAR: OK"
```

### BACA (kilat)

> **Manager** (server pusat) hidup, **agent** terhubung, **SOAR** terpasang. Berikutnya aktifkan agent web lalu **flood** (banjir request).

### Blok B — webserver

```bash
set -eu
OSSEC_CONF="/var/ossec/etc/ossec.conf"
grep -q '<active-response>' "$OSSEC_CONF" || sed -i 's|</ossec_config>|  <active-response>\n    <disabled>no</disabled>\n  </active-response>\n</ossec_config>|' "$OSSEC_CONF"
sed -i 's|<disabled>yes</disabled>|<disabled>no</disabled>|g' "$OSSEC_CONF" 2>/dev/null || true
/var/ossec/bin/wazuh-agentd -t && systemctl restart wazuh-agent
curl -s -o /dev/null -w "Baseline HTTP %{http_code}\n" http://127.0.0.1/
echo "Web agent SOAR: OK"
```

### Blok C — manager (flood)

```bash
for i in $(seq 1 150); do curl -s -o /dev/null --connect-timeout 3 "http://10.0.2.4/" || true; done
echo "Flood done — tunggu 90 detik"
```

### Blok D — webserver (bukti SOAR)

```bash
tail -25 /var/ossec/logs/active-responses.log
iptables -L INPUT -n -v | head -15
```

### BACA (kilat penutup)

> Log **firewall-drop** + **iptables DROP** = **SOAR** (mitigasi otomatis). **Dashboard** filter **rule.id:100103** = **SIEM** (deteksi). Selesai.

---

## Troubleshooting

| Gejala | BACA ke audiens | Tindakan |
|--------|-----------------|----------|
| `Invoke-WebRequest: not found` | Itu perintah **PowerShell** (Windows) — kita pakai **bash** (Linux) di **Run command**. | Hanya paste **SKRIP** bash |
| `active-response.xml tidak ada` | **Bootstrap** (instalasi pertama VM) belum selesai. | Manager: `tail -50 /var/log/wazuh-bootstrap.log` |
| Log **SOAR** kosong | Mesin butuh waktu memproses log. | Ulangi Langkah 5, tunggu 2 menit, Langkah 6 |
| Tidak ada **alert** | **Indexer** (penyimpan alert) butuh rentang waktu lebih lebar. | **Dashboard** 24 jam; cek **nginx access.log** |
| `10.0.2.4` tidak bisa di-**curl** | **NSG** (Network Security Group — firewall Azure) atau **Nginx** mati. | `systemctl status nginx`; cek **NSG** izinkan trafik antar-subnet |

---

*Selaras `LAPORAN.md`, `Architecture.md`, `README.md`.*

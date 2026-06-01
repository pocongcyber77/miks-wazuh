# Wazuh SIEM + SOAR DDoS on Azure (MIKS)

Deploy **Wazuh SIEM** (Security Information and Event Management — sistem pengumpulan, analisis, dan visualisasi log keamanan) di **Microsoft Azure**, dengan **custom rules DDoS** dan **SOAR** (Security Orchestration, Automation and Response — respons otomatis) memakai *active response* `firewall-drop` (blokir IP penyerang via firewall Linux).

Panduan ini untuk anggota tim **clone dari GitHub** dan menjalankan stack dari nol.

| Dokumen | Isi |
|---------|-----|
| [Architecture.md](./Architecture.md) | Desain arsitektur |
| [LAPORAN.md](./LAPORAN.md) | Laporan & bukti pengujian |
| [DEMO-SKRIP.md](./DEMO-SKRIP.md) | Skrip demo dari laptop (PowerShell) |
| [DEMO-SKRIP-AZURE-VM.md](./DEMO-SKRIP-AZURE-VM.md) | Skrip demo dari VM (Run command) |

---

## Yang akan terdeploy

| VM | Peran |
|----|--------|
| `vm-wazuh-manager` | Wazuh manager + indexer + dashboard |
| `vm-agent-webserver` | Agent + Nginx (target simulasi DDoS) |
| `vm-agent-appserver` | Agent tambahan |

**Custom rules:** `100099`–`100103` · **SOAR:** rule `100103` → `iptables DROP` IP penyerang

Estimasi biaya lab: ~3 VM kecil (B2s + 2× B1s) — pakai kredit Azure for Students; **hancurkan** setelah selesai.

---

## Prasyarat (di laptop masing-masing)

### Akun

- Subscription **Azure** aktif (catat **Subscription ID**)

### Software wajib

| Tool | Versi | Install |
|------|-------|---------|
| **Git** | terbaru | [git-scm.com](https://git-scm.com/) |
| **Azure CLI** | 2.x | [Install Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) |
| **Terraform** | ≥ 1.5 | [Install Terraform](https://developer.hashicorp.com/terraform/install) |
| **OpenSSH** | — | Default di Windows 10/11 / Linux / macOS |

**Opsional (Windows):** PowerShell 7+ untuk `scripts/deploy-soar.ps1`

**Tidak perlu** install Wazuh di laptop — Wazuh hanya di VM Azure.

### Verifikasi instalasi

**Windows (PowerShell):**

```powershell
git --version
az --version
terraform version
ssh -V
```

**Linux / macOS:**

```bash
git --version && az --version && terraform version && ssh -V
```

---

## Clone repository

```bash
git clone https://github.com/<ORG>/<REPO>.git
cd <REPO>
```

> Ganti `<ORG>/<REPO>` dengan URL GitHub kelompok Anda.

Struktur proyek:

```
MONITORING/
├── terraform/                 # Azure: VNet, NSG, 3 VM, cloud-init
├── config/wazuh/              # local_rules.xml, active-response.xml
├── scripts/                   # Install, SOAR, simulasi lab
├── Architecture.md
├── LAPORAN.md
├── DEMO-SKRIP.md
├── DEMO-SKRIP-AZURE-VM.md
└── README.md
```

---

## Setup SSH key (sekali per orang / per kelompok)

Kunci **publik** masuk `terraform.tfvars`; kunci **privat** jangan di-commit.

### Windows

```powershell
New-Item -ItemType Directory -Force -Path $env:USERPROFILE\.ssh
ssh-keygen -t rsa -b 4096 -f $env:USERPROFILE\.ssh\wazuh-azure -N '""'
Get-Content $env:USERPROFILE\.ssh\wazuh-azure.pub
```

### Linux / macOS

```bash
mkdir -p ~/.ssh
ssh-keygen -t rsa -b 4096 -f ~/.ssh/wazuh-azure -N ""
cat ~/.ssh/wazuh-azure.pub
```

Salin **seluruh satu baris** output `.pub` untuk langkah berikutnya.

---

## Konfigurasi Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` — wajib isi `ssh_public_key`:

```hcl
location            = "southeastasia"
resource_group_name = "rg-wazuh-siem"
admin_username      = "azureuser"

ssh_public_key = <<-EOF
ssh-rsa AAAA... paste-isian-file-.pub-di-sini ... user@host
EOF
```

File `terraform.tfvars` **tidak** di-commit (ada di `.gitignore`).

---

## Login Azure

```bash
az login
az account list -o table
az account set --subscription "<SUBSCRIPTION_ID>"
```

---

## Deploy infrastruktur

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

- Konfirmasi dengan `yes`.
- Tunggu **15–30 menit** agar **cloud-init** (skrip first-boot) menginstal Wazuh di setiap VM.

Simpan output IP:

```bash
terraform output
```

| Output | Kegunaan |
|--------|----------|
| `wazuh_manager_public_ip` | SSH manager, **HTTPS dashboard** |
| `agent_webserver_public_ip` | Simulasi HTTP flood |
| `agent_appserver_public_ip` | Agent kedua |
| `dashboard_url` | Buka di browser |

---

## Verifikasi setelah deploy

### Opsi A — script (Git Bash / WSL / Linux)

```bash
cd ..   # ke root repo
chmod +x scripts/*.sh
./scripts/post-deploy.sh
```

### Opsi B — PowerShell (Windows)

Ganti `<MANAGER_IP>` dari `terraform output`:

```powershell
$Key = "$env:USERPROFILE\.ssh\wazuh-azure"
$Mgr  = "<MANAGER_IP>"

ssh.exe -i $Key azureuser@$Mgr "sudo systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard"
ssh.exe -i $Key azureuser@$Mgr "sudo /var/ossec/bin/agent_control -l"
ssh.exe -i $Key azureuser@$Mgr "sudo tail -20 /var/log/wazuh-bootstrap.log"
```

**Harapan:**

- Tiga layanan: `active`
- Agent **001** (`vm-agent-appserver`) dan **002** (`vm-agent-webserver`): **Active**

### Kredensial Dashboard

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@<MANAGER_IP> "sudo cat /root/wazuh-install-files/wazuh-install-summary.txt"
```

Browser: **`https://<MANAGER_IP>`** → login admin → terima sertifikat self-signed.

---

## Perbaikan bootstrap (jika layanan belum jalan)

### Manager: `inactive` / Wazuh belum terinstall

Jalankan di **vm-wazuh-manager** (SSH atau Azure Portal → **Run command**):

```bash
set -eu
export DEBIAN_FRONTEND=noninteractive
cd /tmp
curl -fSL -o wazuh-install.sh https://packages.wazuh.com/4.10/wazuh-install.sh
head -1 wazuh-install.sh | grep -q '^#!/bin/bash' || exit 1
chmod +x wazuh-install.sh
yes | bash wazuh-install.sh -a -o
systemctl start wazuh-indexer wazuh-manager wazuh-dashboard
systemctl enable wazuh-indexer wazuh-manager wazuh-dashboard
systemctl is-active wazuh-indexer wazuh-manager wazuh-dashboard
```

### Agent: error apt `403` pada `4.x/stable`

Repo yang benar:

```bash
curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH | sudo gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import
echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | sudo tee /etc/apt/sources.list.d/wazuh.list
sudo apt-get update
sudo apt-get install -y wazuh-agent=4.10.0-1 --allow-downgrades
```

Lalu arahkan ke manager `10.0.1.4` — lihat `scripts/install-wazuh-agent.sh`.

### Error `set: pipefail: invalid option name`

Penyebab line ending Windows (CRLF). Di VM:

```bash
sudo sed -i 's/\r$//' /opt/wazuh-bootstrap/*.sh
sudo /bin/bash /opt/wazuh-bootstrap/install-manager.sh   # di manager
sudo /bin/bash /opt/wazuh-bootstrap/install-agent.sh     # di agent
```

---

## Deploy SOAR (mitigasi otomatis)

Jalankan setelah manager + kedua agent **Active**.

**Windows** (dari root repo):

```powershell
cd path\to\MONITORING
powershell -ExecutionPolicy Bypass -File .\scripts\deploy-soar.ps1 `
  -ManagerIp "<MANAGER_IP>" `
  -WebIp "<WEB_IP>" `
  -AppIp "<APP_IP>"
```

Default IP di skrip bisa usang — **selalu** ganti dari `terraform output`.

---

## Uji lab singkat

### Simulasi HTTP flood (PowerShell)

```powershell
$web = "http://<WEB_PUBLIC_IP>/"
1..200 | ForEach-Object {
  try { Invoke-WebRequest -Uri $web -UseBasicParsing -TimeoutSec 5 | Out-Null } catch {}
  if ($_ % 50 -eq 0) { Write-Host "  -> $_" }
}
Write-Host "Tunggu 60-120 detik, cek Dashboard."
```

### Cek alert (browser)

1. `https://<MANAGER_IP>` → **Threat hunting**
2. Filter: `rule.id:100103` atau `rule.groups:ddos`

### Bukti SOAR

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@<WEB_IP> "sudo tail -30 /var/ossec/logs/active-responses.log"
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@<WEB_IP> "sudo iptables -L INPUT -n -v | head -15"
```

**Linux / Git Bash:**

```bash
./scripts/lab-simulate-ddos.sh <WEB_PUBLIC_IP> 60
```

Demo lengkap: [DEMO-SKRIP.md](./DEMO-SKRIP.md) · Demo dari VM: [DEMO-SKRIP-AZURE-VM.md](./DEMO-SKRIP-AZURE-VM.md)

---

## Custom rules

| Rule ID | Level | Fungsi | Active response |
|---------|-------|--------|-----------------|
| 100099 | 8 | Base HTTP rate | — |
| 100100 | 10 | HTTP flood | Ya |
| 100101 | 12 | SYN flood | Ya |
| 100102 | 12 | UDP flood | — |
| 100103 | 14 | Korelasi DDoS | **Ya (SOAR)** |

File: `config/wazuh/local_rules.xml`, `config/wazuh/active-response.xml`

Validasi rules di manager:

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@<MANAGER_IP> "sudo /var/ossec/bin/wazuh-analysisd -t"
```

---

## Jaringan (default)

| Resource | CIDR / IP |
|----------|-----------|
| vnet-wazuh | 10.0.0.0/16 |
| sn-manager | 10.0.1.0/24 — manager **10.0.1.4** |
| sn-agents | 10.0.2.0/24 — web **10.0.2.4**, app **10.0.2.5** |

Port penting: **443** (dashboard), **1514/1515** (agent), **80** (nginx lab).

---

## Hancurkan resource (wajib setelah praktikum)

```bash
cd terraform
terraform destroy
```

---

## Troubleshooting

| Masalah | Solusi |
|---------|--------|
| `az` / `terraform` tidak dikenali | Install ulang; restart terminal; cek PATH |
| SSH `Permission denied` | Pastikan key privat = pasangan key di `terraform.tfvars` |
| Bootstrap lama | Normal 15–30 menit; `tail -f /var/log/wazuh-bootstrap.log` di manager |
| Agent tidak **Active** | Versi agent **4.10.0-1**; port **1515** ke **10.0.1.4** |
| Dashboard tidak buka | `systemctl status wazuh-dashboard` di manager |
| Tidak ada alert | Perlebar waktu Dashboard; ulangi HTTP flood |
| Active response tidak jalan | Jalankan `deploy-soar.ps1`; cek `active-responses.log` |
| SSH web timeout setelah uji | IP diblokir SOAR — normal; Azure Run command atau hapus rule iptables |
| `alerts.log` tidak ada | Normal di Wazuh 4.x — pakai Dashboard |
| PowerShell error `<<EOF` / `\|\|` | Itu sintaks bash; pakai perintah `ssh.exe "..."` satu baris |

### Buka blokir IP (setelah demo)

Di **vm-agent-webserver** (ganti IP penyerang):

```bash
sudo iptables -D INPUT -s <IP_PENYERANG> -j DROP
```

---

## Checklist tim remote

- [ ] Clone repo
- [ ] Install Git, Azure CLI, Terraform
- [ ] Buat SSH key → isi `terraform.tfvars`
- [ ] `az login` + `terraform apply`
- [ ] Tunggu bootstrap → agent **Active**
- [ ] `deploy-soar.ps1` dengan IP dari `terraform output`
- [ ] Demo + screenshot
- [ ] `terraform destroy`

---

## Keamanan

- **Jangan commit:** `terraform.tfvars`, `*.pem`, `.env`, `terraform.tfstate`
- Simulasi DDoS **hanya** ke VM lab milik tim
- Untuk produksi: batasi NSG SSH, enrollment dengan password, WAF, approval manusia sebelum blokir IP

---

## Lisensi & akademik

Proyek mata kuliah **MIKS** (Manajemen Infrastruktur dan Keamanan Sistem). Gunakan sesuai kebijakan kampus.

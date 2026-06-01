# Panduan Screenshot Laporan (SS-1 s.d. SS-7)

Simpan semua file di folder: **`screenshots/`** (buat jika belum ada).

```powershell
New-Item -ItemType Directory -Force -Path ".\screenshots"
```

**IP lab (sesuaikan jika `terraform output` berbeda):**

| Host | Alamat |
|------|--------|
| Wazuh Dashboard | `https://4.193.177.161` |
| Web agent (Nginx) | `http://20.212.116.217` |
| Manager SSH | `azureuser@4.193.177.161` |
| Resource group | `rg-wazuh-siem` |

---

## Tabel 5 — Kode SS, cara, alat, dan nama file

| Kode | Bukti yang difoto | Cara / skrip | Alat | Nama file |
|:----:|-------------------|--------------|------|-----------|
| **SS-1** | Halaman Wazuh Dashboard setelah login (Overview) | 1. Buka `https://4.193.177.161`<br>2. Terima sertifikat self-signed<br>3. Login (kredensial dari manager, lihat skrip di bawah)<br>4. Screenshot area utama + menu samping | Browser (Chrome/Edge), **Snipping Tool** (`Win+Shift+S`) | `SS-1-wazuh-dashboard-login.png` |
| **SS-2** | Daftar agent: **001** dan **002** status **Active** | **Opsi A (UI):** Dashboard → **Endpoints** → **Agents**<br>**Opsi B (CLI):** jalankan skrip `agent_control` di bawah, screenshot jendela PowerShell | Browser atau PowerShell + SSH | `SS-2-wazuh-agents-active.png` |
| **SS-3** | Resource Group Azure berisi VNet, 3 VM, NSG, IP | **Opsi A:** [portal.azure.com](https://portal.azure.com) → cari `rg-wazuh-siem` → screenshot daftar resource<br>**Opsi B:** `az resource list -g rg-wazuh-siem -o table` | Azure Portal atau Azure CLI | `SS-3-azure-resource-group.png` |
| **SS-4** | Alert DDoS di Threat hunting (rule **100103** atau grup `ddos`) | 1. Jalankan `scripts/capture-laporan-evidence.ps1` (simulasi HTTP)<br>2. Tunggu 1–2 menit<br>3. Dashboard → **Threat intelligence** → **Threat hunting**<br>4. Filter: `rule.id:100103` atau `rule.groups:ddos`<br>5. Screenshot baris alert level 14 | Browser + PowerShell (simulasi) | `SS-4-wazuh-alert-ddos-rule-100103.png` |
| **SS-5** | Halaman web Nginx di agent web | Buka `http://20.212.116.217/` di browser → screenshot halaman | Browser | `SS-5-nginx-webserver-home.png` |
| **SS-6** | Bukti deploy Terraform sukses (IP output) | **Opsi A:** screenshot scrollback `terraform apply` lama<br>**Opsi B:** `cd terraform` lalu `terraform output` dan `terraform state list` → screenshot terminal<br>**Opsi C:** `terraform plan` → screenshot “No changes” | PowerShell, Terraform | `SS-6-terraform-apply-output.png` |
| **SS-7** | Log `firewall-drop` + baris iptables **DROP** | Azure Portal → VM **vm-agent-webserver** → **Run command** → **RunShellScript** → tempel `scripts/azure-runcommand-ss7.sh` → screenshot **Output** | Azure Portal (Run command) | `SS-7-soar-firewall-drop-iptables.png` |

---

## Skrip per SS

### Kredensial Dashboard (untuk SS-1)

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo cat /root/wazuh-install-files/wazuh-install-summary.txt"
```

### SS-2 — Agent Active (terminal)

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@4.193.177.161 "sudo /var/ossec/bin/agent_control -l"
```

### SS-3 — Azure CLI

```powershell
az group show -n rg-wazuh-siem
az resource list -g rg-wazuh-siem -o table
```

### SS-4 + SS-5 — Simulasi HTTP (picu alert)

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\capture-laporan-evidence.ps1
```

Atau manual:

```powershell
1..200 | ForEach-Object {
  try { Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing -TimeoutSec 5 | Out-Null } catch {}
}
```

### SS-6 — Terraform output

```powershell
cd terraform
terraform output
terraform state list
```

### SS-7 — Azure Run command

Gunakan isi file [`scripts/azure-runcommand-ss7.sh`](../scripts/azure-runcommand-ss7.sh) di Portal, atau SSH jika IP tidak diblokir:

```powershell
ssh.exe -i $env:USERPROFILE\.ssh\wazuh-azure azureuser@20.212.116.217 "sudo bash -s" < .\scripts\azure-runcommand-ss7.sh
```

---

## Buka blokir IP (jika HTTP/SSH timeout)

Azure Portal → **vm-agent-webserver** → **Run command**:

```bash
sudo iptables -D INPUT -s <IP_ANDA> -j DROP 2>/dev/null || true
```

Cek IP Anda: `Invoke-RestMethod https://ifconfig.me`

---

## Urutan disarankan

1. SS-3 (Azure) — tidak bergantung serangan  
2. SS-6 (Terraform) — tidak bergantung serangan  
3. SS-5 (Nginx) — sebelum IP diblokir  
4. Jalankan `capture-laporan-evidence.ps1`  
5. SS-1, SS-2, SS-4 (Dashboard)  
6. SS-7 (Run command — bisa pakai log lama atau setelah simulasi baru)

---

## Checklist

| Kode | Nama file | Selesai |
|:----:|-----------|:-------:|
| SS-1 | `SS-1-wazuh-dashboard-login.png` | ☐ |
| SS-2 | `SS-2-wazuh-agents-active.png` | ☐ |
| SS-3 | `SS-3-azure-resource-group.png` | ☐ |
| SS-4 | `SS-4-wazuh-alert-ddos-rule-100103.png` | ☐ |
| SS-5 | `SS-5-nginx-webserver-home.png` | ☐ |
| SS-6 | `SS-6-terraform-apply-output.png` | ☐ |
| SS-7 | `SS-7-soar-firewall-drop-iptables.png` | ☐ |

Sisipkan ke `LAPORAN.docx` / PDF dengan keterangan **Gambar X — [judul]** sesuai penomoran di laporan.

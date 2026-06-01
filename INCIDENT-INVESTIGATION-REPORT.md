---
title: "Incident Investigation Report — Simulated DDoS (Group Task #2)"
course: "Manajemen Infrastruktur dan Keamanan Sistem (MIKS)"
institution: "Institut Teknologi Sepuluh Nopember"
date: "1 June 2026"
incident_id: "INC-MIKS-WAZUH-2026-001"
---

<div align="center">

# INCIDENT INVESTIGATION REPORT

## Simulated Distributed Denial of Service (DDoS) — Wazuh SIEM + SOAR on Azure

**Group Task #2** (based on Group Task #1 implementation)

<br>

**Reported by:**

| Name | NRP |
|------|-----|
| Ahmad Ibnu Athaillah | 5027241024 |
| Diva Aulia Rosa | 5027241003 |

<br>

**Program Studi:** [Program Studi]  
**Institut Teknologi Sepuluh Nopember**  
**Surabaya, June 2026**

</div>

---

## Document control

| Field | Value |
|-------|--------|
| Incident ID | INC-MIKS-WAZUH-2026-001 |
| Classification | Internal — Academic lab exercise |
| Incident type | Simulated application-layer DDoS (HTTP flood) |
| Primary victim | `vm-agent-webserver` (Nginx) |
| Detection platform | Wazuh SIEM 4.10 on Microsoft Azure |
| Date of incident (simulation) | 1 June 2026 |
| Date of analysis | 1 June 2026 |
| Related project repo | https://github.com/pocongcyber77/miks-wazuh |

---

# A. Executive Summary

## Overview

On **Sunday, 1 June 2026**, the security team conducted a **controlled simulation** to validate the operational readiness of a newly deployed **Wazuh SIEM** (Security Information and Event Management) stack on **Microsoft Azure**, extended with **SOAR** (Security Orchestration, Automation and Response) capabilities via Wazuh **active response** (`firewall-drop`).

The exercise replicated an **application-layer DDoS** scenario: a high volume of HTTP `GET` requests was directed at the lab **web server** (`vm-agent-webserver`, Nginx on port 80). Traffic originated from (1) an administrator workstation on the public Internet and (2) internal Azure VMs (manager/app server) over the private VNet, depending on the test run.

The SIEM **detected** the attack through custom rules **100100** (HTTP rate) and **100103** (correlated DDoS, severity level 14). The SOAR pipeline **automatically blocked** the attacker source IP on the victim host using **iptables DROP**, documented in `active-responses.log` without manual firewall commands.

This incident investigation report reconstructs the timeline, root cause, impact, response actions, and recommendations for senior management and operational teams, based on forensic data collected during Group Task #1.

## Key findings

1. **DDoS detected automatically:** Wazuh raised alerts for group `ddos`, culminating in rule **100103** (level **14**) — *DDoS: Confirmed attack — correlated indicators (active response)*.
2. **SOAR containment executed:** `firewall-drop` ran on agent **002** (`vm-agent-webserver`); **iptables** added **DROP** rules for the attacker IP (e.g. `36.71.166.91` with 58 packets dropped, and `10.0.2.4` in a subsequent internal test).
3. **Centralised visibility:** Manager `vm-wazuh-manager` received logs from both agents (**001** appserver, **002** webserver) throughout the exercise; agents remained **Active**.
4. **Evidence chain complete:** Correlation across Nginx `access.log`, Wazuh Dashboard (Threat hunting), and `active-responses.log` supports end-to-end reconstruction.
5. **Lab-only scope:** No production customer data was exposed; impact was limited to lab VMs and administrator access paths.

## Technical root cause (executive view)

| Dimension | Summary |
|-----------|---------|
| **Trigger** | Sustained HTTP request flood exceeded thresholds in `local_rules.xml` (rate + correlation). |
| **Vulnerability exploited** | Absence of edge rate limiting/WAF in lab design; reliance on post-detection SIEM/SOAR rather than preventive throttling. |
| **Attack vector** | Application-layer HTTP flood (TTP aligned with MITRE ATT&CK **T1498** — Network Denial of Service: application exhaustion). |
| **Primary asset** | Public web service on `vm-agent-webserver` (`10.0.2.4` / `20.212.116.217`). |

## High-level recommendations

| Priority | Recommendation | Rationale |
|----------|----------------|-----------|
| **Critical** | Retain SOAR `firewall-drop` for rule **100103** in lab; tune timeouts and approval for production | Proven sub-minute containment in exercise; production needs change control. |
| **Critical** | Deploy **WAF** or reverse-proxy rate limiting in front of public HTTP | Reduces load before traffic hits Nginx; defence in depth. |
| **High** | Restrict NSG SSH (port 22) to administrator IP ranges | Limits lateral/admin access after IP blocks. |
| **High** | Formalise alert escalation (email/webhook) for level ≥ 12 | SIEM detects; humans must be notified outside lab hours. |
| **Medium** | Schedule quarterly red-team simulations (HTTP + SYN) | Validates rules **100101** / **100102** and team readiness. |
| **Low** | Document recovery runbook (`iptables -D` / SOAR timeout) | Prevents prolonged lockout of admin IPs after tests. |

---

# B. Technical Analysis

## B.1 Affected systems and data

### Infrastructure roles

| Role | VM name | Private IP | Public IP (lab) | Status during incident |
|------|---------|------------|-----------------|------------------------|
| Wazuh Manager (SIEM) | `vm-wazuh-manager` | 10.0.1.4 | 4.193.177.161 | Monitoring / analysis |
| Agent — victim (web) | `vm-agent-webserver` | 10.0.2.4 | 20.212.116.217 | **Attacked** |
| Agent — secondary | `vm-agent-appserver` | 10.0.2.5 | 4.193.174.166 | Monitoring (optional attacker in alt. test) |

### Data types involved

| Data type | Location | Relevance |
|-----------|----------|-----------|
| Nginx access logs | `/var/log/nginx/access.log` | Request volume, source IP, User-Agent |
| Nginx error logs | `/var/log/nginx/error.log` | Service errors under load |
| Wazuh agent logs | `/var/ossec/logs/ossec.log` | Agent health, rule matching |
| Active response log | `/var/ossec/logs/active-responses.log` | SOAR execution, rule ID, JSON alert payload |
| System/auth logs | `/var/log/auth.log`, `syslog` | SSH attempts post-block |
| Indexed alerts | Wazuh indexer / Dashboard | Searchable timeline, rule metadata |
| iptables state | Kernel netfilter | Proof of DROP enforcement |

**Note:** No evidence of data exfiltration or filesystem compromise; incident was **availability-focused** (DDoS), not confidentiality/integrity breach.

## B.2 Evidence sources and analysis

| Evidence source | Location / access | Analysis method |
|-----------------|---------------------|-----------------|
| Wazuh Dashboard | `https://4.193.177.161` | Threat hunting, filters `rule.id:100103`, `rule.groups:ddos` |
| Active response log | `/var/ossec/logs/active-responses.log` on web agent | `tail`, JSON field extraction (`rule.id`, `srcip`, timestamps) |
| Nginx access log | `/var/log/nginx/access.log` | Pattern analysis: burst GET `/`, single-source IP |
| iptables | `iptables -L INPUT -n -v` | Confirm DROP rule and packet counters |
| Agent registry | `agent_control -l` on manager | Verify agent 002 Active |
| PowerShell / curl logs | Workstation / VM shell history | Confirm simulation commands (controlled attack) |
| Custom rules | `config/wazuh/local_rules.xml` | Threshold validation (100 req/min, 5 events/120s) |

**Analysis tools:** Azure Portal Run command, SSH, Wazuh UI, manual log correlation spreadsheet (timeline).

## B.3 Indicators of compromise (IoCs)

| IoC type | Value | Context |
|----------|-------|---------|
| **Source IP (external test)** | `36.71.166.91` | Administrator workstation; PowerShell `Invoke-WebRequest` flood |
| **Source IP (internal test)** | `10.0.1.4` or `10.0.2.4` | curl flood from manager or self-referential web test (15:25 UTC run) |
| **Wazuh rule ID** | `100103` | Correlated DDoS + active response trigger |
| **Wazuh rule IDs (precursors)** | `100099`, `100100` | HTTP base + rate |
| **Alert level** | `14` | Critical correlation |
| **Agent ID / name** | `002` / `vm-agent-webserver` | Victim endpoint |
| **User-Agent** | `Mozilla/5.0 ... PowerShell/7.6.2` | External flood |
| **User-Agent** | `curl/7.81.0` | Internal/Azure flood |
| **Active response binary** | `active-response/bin/firewall-drop` | SOAR action |
| **Firewall artifact** | `iptables DROP` → attacker IP | Containment |
| **Log path** | `/var/log/nginx/access.log` | Victim telemetry |
| **MITRE ATT&CK** | **T1498** (Network DoS), **T1498.001** (Direct network flood) | Application HTTP exhaustion |

## B.4 Root cause analysis

### Causal chain

1. **Exposure:** Web server exposed HTTP (port 80) to Internet and VNet per lab NSG design (`nsg-agents`).
2. **No preventive rate limit:** Nginx default configuration without `limit_req` or external WAF in lab scope.
3. **Simulation:** Attacker (red team / admin) generated **>100 HTTP requests per minute** from a single source IP, satisfying rule **100100** (`frequency="100"` / `timeframe="60"` on parent sid **100099**).
4. **Correlation:** Multiple `ddos` group events within **120 seconds** (`frequency="5"` on rule **100103**) classified the activity as confirmed DDoS.
5. **Automated response:** Manager `execd` invoked `firewall-drop` on agent **002** (`location: local`), inserting **iptables DROP** for `srcip` from alert.

### Root cause statement

**Proximate cause:** Deliberate HTTP flood simulation against the lab web server.

**Contributing technical cause:** Detection-dependent architecture — attack traffic reached the application before SIEM/SOAR containment; thresholds in `local_rules.xml` were the sole automated control until rule 100103 fired.

**Not a misconfiguration failure:** Wazuh rules and SOAR behaved **as designed**; the exercise validated detection and response. Root cause from a **risk** perspective is insufficient **defence-in-depth** (no WAF/rate limit) for a public web tier.

## B.5 Technical timeline

All times **UTC** unless noted. Primary incident window: **1 June 2026**.

| Time (UTC) | Event | Source / evidence |
|------------|-------|-------------------|
| Pre-incident | Infrastructure deployed via Terraform; agents **Active** | `terraform output`, `agent_control -l` |
| Pre-incident | SOAR `active-response` deployed (`firewall-drop` bound to rules 100100/101/103) | `ossec.conf`, `deploy-soar.ps1` |
| **09:51:13** | HTTP flood from `36.71.166.91` (PowerShell) | Nginx access log User-Agent |
| **09:51:13** | Rule **100103** fires (level 14) on agent 002 | Dashboard / alert JSON |
| **09:51:13** | `firewall-drop: Starting` | `active-responses.log` |
| **09:51:13** | `iptables DROP` for `36.71.166.91` (58 packets counted) | `iptables -L`, log |
| **09:51:13** | `firewall-drop: Ended` | `active-responses.log` |
| Post-09:51 | SSH/HTTP from `36.71.166.91` to web agent **timeout** | Expected containment side effect |
| **15:25:16–18** | Second simulation: burst `curl` requests; logs show source `10.0.2.4` | Nginx access log |
| **15:25:18** | Second `firewall-drop` cycle; DROP for `10.0.2.4` | `active-responses.log`, iptables |

```text
Timeline (simplified):

  [Baseline] ──► [HTTP flood] ──► [Rules 100100/103] ──► [Alert L14]
       │                                              │
       │                                              ▼
       │                                    [firewall-drop / iptables DROP]
       │                                              │
       └──────────────────────────────────► [Service blocked for attacker IP]
```

## B.6 Nature of the attack (TTPs)

| Attribute | Description |
|-----------|-------------|
| **Category** | Denial of Service — availability attack |
| **Layer** | Application layer (HTTP `GET /`) |
| **Volume** | ~150–200 requests in short window (lab scripts) |
| **Source attribution** | Single IP per burst (`same_source_ip` in rules) |
| **Tools observed** | `Invoke-WebRequest` (PowerShell), `curl/7.81.0` |
| **Intent (lab)** | Controlled validation of SIEM/SOAR — authorised test |
| **MITRE ATT&CK** | T1498 — Network Denial of Service; technique consistent with direct flood to exhaust web worker connections |
| **Not observed in primary test** | SYN flood (rule 100101), UDP flood (rule 100102) — rules exist but were not primary vector in documented runs |

**Attacker model (lab):** Insider/red-team with legitimate Azure/SSH access, simulating external DDoS by targeting public IP `20.212.116.217`.

---

# C. Impact Analysis

## C.1 Incident overview

| Field | Value |
|-------|--------|
| Incident ID | INC-MIKS-WAZUH-2026-001 |
| Date of analysis | 1 June 2026 |
| Analysts | Ahmad Ibnu Athaillah, Diva Aulia Rosa |
| Incident type | Simulated DDoS (HTTP flood) |
| Affected assets | `vm-agent-webserver`, dependent monitoring paths |

## C.2 Business functions impact

| Area | Assessment |
|------|------------|
| **Core business** | Lab/academic environment — **no production business line** affected. |
| **Downtime** | Partial unavailability of lab web page for **attacker IP only** after DROP; service reachable from other IPs during test. |
| **Service disruption** | Nginx continued running; disruption **targeted** at blocked sources, not global outage. |
| **Financial loss** | **None** (student Azure credits only; no SLA). |
| **Productivity** | Temporary inability to SSH/HTTP from administrator IP until recovery (`iptables -D`) or use of Azure Run command. |

## C.3 Operational impact

| Area | Assessment |
|------|------------|
| **Data integrity** | **No** unauthorised modification of application data identified. |
| **Data confidentiality** | **No** exfiltration; logs contain IP/User-Agent only. |
| **System performance** | Elevated CPU/log I/O on web agent during burst; indexer ingestion increased briefly. |
| **Recovery effort** | Low — remove iptables rule or wait active-response timeout (~3600s configured); re-test agents. |
| **Monitoring** | Positive: alerts and SOAR logs provide audit trail for coursework and IR report. |

## C.4 Reputation and legal impact

| Area | Assessment |
|------|------------|
| **Customer trust** | **Not applicable** — no external customers. |
| **Public relations** | **None.** |
| **Regulatory compliance** | **Not applicable** for lab; in production, availability incidents may trigger reporting depending on sector. |
| **Legal action** | **None** — authorised educational simulation on owned infrastructure. |

## C.5 Conclusion (impact)

| Field | Value |
|-------|--------|
| **Severity (lab)** | **High** (detection level 14, automated block) |
| **Severity (real-world extrapolation)** | **Medium–High** if production web tier without WAF |
| **Key impact** | Demonstrated risk to **availability**; SOAR reduced impact duration for known attacker IP |

---

# D. Response and Recovery Analysis

## D.1 Immediate response actions (containment)

| Step | Action | Owner | Automated? |
|------|--------|-------|--------------|
| 1 | Wazuh `analysisd` matched DDoS rules | SIEM | Yes |
| 2 | Alert level 14 generated on manager/indexer | SIEM | Yes |
| 3 | `execd` triggered `firewall-drop` on agent 002 | SOAR | Yes |
| 4 | `iptables -I INPUT -s <SRCIP> -j DROP` applied | SOAR | Yes |
| 5 | Analyst reviewed Dashboard + `active-responses.log` | Human | No |
| 6 | Alternative access via Azure Run command when SSH blocked | Human | No |

**Containment time:** Sub-minute from threshold breach to `firewall-drop` completion (same second in log: **09:51:13 UTC**).

## D.2 Eradication measures

| Measure | Description |
|---------|-------------|
| **Network block** | DROP rule removed attacker IP at network edge of victim VM (host firewall). |
| **No malware** | No AV/EDR eradication required — not a malware incident. |
| **Rule persistence** | Attack stopped when source stopped sending or IP blocked; no backdoor identified. |

## D.3 Recovery steps

| Step | Command / action | Purpose |
|------|------------------|---------|
| 1 | Verify `wazuh-agent` and Nginx **active** | Restore confidence in services |
| 2 | `iptables -D INPUT -s <ATTACKER_IP> -j DROP` | Remove block for admin IP |
| 3 | Re-test `curl` / browser to `http://20.212.116.217/` | Confirm HTTP 200 baseline |
| 4 | Optional: `agent_control -l` | Confirm agents Active |
| 5 | Document timeline in this report | Close incident record |

**Recovery time objective (lab):** &lt; 15 minutes manual, or automatic after SOAR timeout.

## D.4 Post-incident actions (recommendations)

1. **Architecture:** Add Azure Application Gateway WAF or Cloudflare in front of lab/production HTTP.
2. **Detection tuning:** Review rule **100103** `frequency`/`timeframe` to balance false positives vs. delayed containment.
3. **SOAR governance:** Require playbook approval before `firewall-drop` in production; keep auto-block for lab.
4. **Runbook:** Publish steps for analysts when their IP is blocked (Run command vs. `iptables -D`).
5. **Testing:** Include SYN flood (`hping3`) in next exercise for rule **100101**.
6. **Cost control:** `terraform destroy` when lab completed.
7. **Documentation:** Maintain link between Task #1 repo (`miks-wazuh`) and this IR report for auditors.

---

# E. Annex A — Technical supporting data

## E.1 Infrastructure outputs (Terraform)

```text
wazuh_manager_public_ip   = "4.193.177.161"
agent_webserver_public_ip = "20.212.116.217"
agent_appserver_public_ip = "4.193.174.166"
wazuh_manager_private_ip  = "10.0.1.4"
dashboard_url             = "https://4.193.177.161"
```

## E.2 Agent status (representative)

```text
Wazuh agent_control. List of available agents:
   ID: 000, Name: vm-wazuh-manager (server), IP: 127.0.0.1, Active/Local
   ID: 001, Name: vm-agent-appserver, IP: any, Active
   ID: 002, Name: vm-agent-webserver, IP: any, Active
```

## E.3 Active response log (excerpt — 09:51:13 UTC)

```text
2026/06/01 09:51:13 active-response/bin/firewall-drop: Starting
..."rule":{"level":14,"description":"DDoS: Confirmed attack — correlated indicators (active response)","id":"100103"...
2026/06/01 09:51:13 active-response/bin/firewall-drop: Ended
```

## E.4 Active response log (excerpt — 15:25:18 UTC)

```text
2026/06/01 15:25:18 active-response/bin/firewall-drop: Starting
..."rule":{"level":14,"description":"DDoS: Confirmed attack — correlated indicators (active response)","id":"100103"...
"srcip":"10.0.2.4" ... "program":"active-response/bin/firewall-drop"
2026/06/01 15:25:18 active-response/bin/firewall-drop: Ended
```

## E.5 iptables (representative)

```text
Chain INPUT (policy ACCEPT)
 pkts bytes target  prot opt in  out  source          destination
   58  xxxx  DROP    all  --  *   *    36.71.166.91    0.0.0.0/0
    0     0  DROP    all  --  *   *    10.0.2.4        0.0.0.0/0
```

## E.6 Nginx access log (excerpt — 15:25 UTC)

```text
10.0.2.4 - - [01/Jun/2026:15:25:17 +0000] "GET / HTTP/1.1" 200 232 "-" "curl/7.81.0"
(repeated — burst pattern)
```

## E.7 Custom rule 100103 (reference)

```xml
<rule id="100103" level="14" frequency="5" timeframe="120">
  <if_matched_group>ddos</if_matched_group>
  <description>DDoS: Confirmed attack — correlated indicators (active response)</description>
  <group>ddos,attack,active_response,</group>
</rule>
```

## E.8 Dashboard query (Threat hunting)

```
rule.id:100103
```

Alternative:

```
rule.groups:ddos
```

## E.9 Simulation commands (authorised test)

**PowerShell (external):**

```powershell
1..200 | ForEach-Object {
  try { Invoke-WebRequest -Uri "http://20.212.116.217/" -UseBasicParsing -TimeoutSec 5 | Out-Null } catch {}
}
```

**Bash (internal — manager to web private IP):**

```bash
for i in $(seq 1 200); do curl -s -o /dev/null http://10.0.2.4/; done
```

## E.10 Screenshots (repository)

| File | Description |
|------|-------------|
| `screenshots/rule100103.png` | Dashboard alert rule 100103 |
| `screenshots/cek-soar-mitigasi.png` | SOAR / mitigation evidence |

## E.11 Related project documents

| Document | Path |
|----------|------|
| Architecture | `Architecture.md` |
| Implementation report (Task #1) | `LAPORAN.md` |
| Demo script | `DEMO-SKRIP.md`, `DEMO-SKRIP-AZURE-VM.md` |
| Wazuh rules | `config/wazuh/local_rules.xml` |
| Active response config | `config/wazuh/active-response.xml` |

---

<div align="center">

*— End of Incident Investigation Report —*

**Ahmad Ibnu Athaillah (5027241024) · Diva Aulia Rosa (5027241003)**

</div>

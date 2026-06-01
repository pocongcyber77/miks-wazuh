---
document_title: "Incident Investigation Report"
incident_id: "INC-MIKS-WAZUH-2026-001"
version: "1.0"
classification: "INTERNAL — Academic Laboratory Exercise"
date: "1 June 2026"
---

<div align="center">

<br><br><br><br>

# INCIDENT INVESTIGATION REPORT

<br>

**Simulated Distributed Denial of Service (DDoS) Attack**  
**Against Wazuh-Protected Web Infrastructure on Microsoft Azure**

<br><br>

| | |
|:--|:--|
| **Course** | Manajemen Infrastruktur dan Keamanan Sistem (MIKS) |
| **Assignment** | Group Task #2 — Incident Investigation Report |
| **Derived from** | Group Task #1 — Wazuh SIEM and SOAR Implementation |
| **Incident Reference** | INC-MIKS-WAZUH-2026-001 |
| **Prepared by** | Ahmad Ibnu Athaillah — NRP 5027241024 |
| | Diva Aulia Rosa — NRP 5027241003 |
| **Institution** | Institut Teknologi Sepuluh Nopember, Surabaya |
| **Report Date** | 1 June 2026 |
| **Document Version** | 1.0 |
| **Classification** | Internal — Controlled Academic Simulation |

<br><br><br>

*This document is prepared as an academic deliverable and is intended solely for evaluation by the course supervisor and authorised academic staff.*

</div>

---

## DOCUMENT CONTROL

| Attribute | Detail |
|-----------|--------|
| **Document Title** | Incident Investigation Report |
| **Incident Reference** | INC-MIKS-WAZUH-2026-001 |
| **Incident Status** | Closed — Contained and Recovered |
| **Incident Category** | Denial of Service — Application-Layer HTTP Flood |
| **Date of Incident** | 1 June 2026 |
| **Date of Report** | 1 June 2026 |
| **Primary Victim System** | `vm-agent-webserver` (10.0.2.4 / 20.212.116.217) |
| **Detection Platform** | Wazuh 4.10 SIEM/SOAR |
| **Cloud Environment** | Microsoft Azure — Resource Group `rg-wazuh-siem` |
| **Source Repository** | https://github.com/pocongcyber77/miks-wazuh |

### Revision History

| Version | Date | Author(s) | Description |
|:-------:|:----:|-----------|-------------|
| 1.0 | 1 June 2026 | Ahmad Ibnu Athaillah; Diva Aulia Rosa | Initial release — full investigation |

### Distribution List

| Role | Name | NRP |
|------|------|-----|
| Author / Lead Analyst | Ahmad Ibnu Athaillah | 5027241024 |
| Author / Analyst | Diva Aulia Rosa | 5027241003 |
| Course Supervisor | [Supervisor Name] | — |

---

## TABLE OF CONTENTS

| No. | Section | Sub-sections |
|:---:|---------|-------------|
| 1 | Executive Summary | Events · Root Cause · Recommendations |
| 2 | Technical Analysis | Affected Systems & Data · Evidence Sources & Analysis · Indicators of Compromise · Root Cause Analysis · Technical Timeline · Nature of the Attack |
| 3 | Impact Analysis | Business · Operational · Reputation & Legal · Severity |
| 4 | Response and Recovery Analysis | Immediate Response Actions · Eradication Measures · Recovery Steps · Post-Incident Actions |
| 5 | Annex A | Technical Supporting Data |

---

---

# 1. EXECUTIVE SUMMARY

## 1.1 Background and Purpose

This Incident Investigation Report documents the formal investigation of a **simulated security incident** executed as part of **Group Task #1** of the Manajemen Infrastruktur dan Keamanan Sistem (MIKS) coursework at Institut Teknologi Sepuluh Nopember. The incident constituted a deliberate, controlled **application-layer Distributed Denial of Service (DDoS) attack** directed against a laboratory web server hosted on **Microsoft Azure**, protected by a **Wazuh 4.10 Security Information and Event Management (SIEM)** platform augmented with **Security Orchestration, Automation and Response (SOAR)** capabilities.

The purpose of this report is to formally reconstruct the sequence of events, identify and explain the root cause, assess the resulting impact, document all response and recovery actions taken, and provide clear and actionable recommendations to prevent analogous incidents in future deployments. The report is structured to serve two audiences simultaneously: **senior management and non-technical stakeholders**, who require a high-level strategic assessment; and **operational security personnel**, who require reproducible technical detail and evidence traceability.

## 1.2 Synthesised Summary of Events

On **1 June 2026**, the project security team deliberately initiated an HTTP flood attack against the public web service (`http://20.212.116.217/`) exposed by `vm-agent-webserver`, a virtual machine within the controlled Azure lab environment. The attack employed repeated high-rate HTTP GET requests from two distinct source addresses across two separate test phases, generating a request volume designed to exceed the detection thresholds defined in the custom Wazuh ruleset deployed during Group Task #1.

**Phase I (09:51:13 UTC):** The flood originated from an external source IP (`36.71.166.91`) using the PowerShell `Invoke-WebRequest` mechanism. The Wazuh SIEM detected the volumetric anomaly within seconds. Rule **100100** identified the elevated request rate; rule **100103** — the final correlation rule — confirmed the DDoS classification at severity **level 14**, the highest in the custom chain. The SOAR engine immediately invoked the `firewall-drop` active response module, which inserted an **iptables DROP** rule on the victim host's INPUT chain, blocking all subsequent inbound traffic from the attack source. A total of **58 packets** were recorded as dropped by the kernel firewall counter following execution.

**Phase II (15:25:16–15:25:18 UTC):** A second simulation was conducted using an internal source address (`10.0.2.4`) employing `curl` within the Azure virtual network. The same detection and response lifecycle was observed: rule **100103** fired, `firewall-drop` executed, and iptables DROP was applied to the internal attacker IP. In both phases, the Nginx web server process remained operational and continued to serve HTTP 200 responses to non-blocked clients, confirming that containment was **source-specific** and not a global service outage.

## 1.3 Technical Root Cause Overview

The incident was **deliberately engineered** as a validation exercise; however, the underlying security condition it exposes is real and substantive. The fundamental root cause is the **exposure of an unthrottled, publicly accessible HTTP service** without preventive network-layer controls — no Web Application Firewall (WAF), no Nginx connection rate limiting, and no Azure Application Gateway with ingress policies. The architecture relied entirely on **reactive** security mechanisms: the SIEM detected abuse only after it had already reached the application tier, and the SOAR contained the source only after the correlation threshold was satisfied over a period of approximately one to two minutes.

The custom detection ruleset (IDs 100099–100103) functioned correctly and as designed. The SOAR `firewall-drop` active response executed without error. The root cause is therefore not a failure of monitoring or response tooling, but rather the **absence of preventive controls** that would have eliminated the availability window between the onset of the attack and the automated blocking response.

## 1.4 High-Level Actionable Recommendations

Senior management is advised to treat the following as immediate action items for any production adoption of this architecture:

| Priority | Recommendation | Rationale |
|:--------:|----------------|-----------|
| **P1 — Critical** | Deploy a Web Application Firewall (WAF) or equivalent rate-limiting gateway in front of all public-facing HTTP services. | Eliminates flood traffic before it reaches the application tier; reduces the detection-to-containment window to zero. |
| **P1 — Critical** | Retain and operationalise the SOAR `firewall-drop` active response as the automated containment baseline, with documented change control. | Proven effective in lab; sustains containment in under one second once correlation threshold is met. |
| **P2 — High** | Implement real-time alert escalation (email, Teams, or SIEM ticketing integration) for Wazuh alerts at level 12 and above. | Ensures human situational awareness in parallel with automated action. |
| **P2 — High** | Restrict SSH administrative access via Network Security Group (NSG) rules to known IP ranges. | Prevents collateral lockout of administrators when SOAR blocks a shared egress IP. |
| **P3 — Medium** | Establish a formal incident response playbook and conduct quarterly red-team exercises against this architecture. | Maintains team readiness and validates that detection rules have not drifted. |
| **P4 — Low** | Decommission all Azure resources via `terraform destroy` upon conclusion of coursework. | Eliminates ongoing exposure and controls cloud spend. |

**Overall Assessment:** The laboratory SIEM/SOAR stack **detected and contained the simulated DDoS attack successfully and automatically**. The architecture is viable as a security monitoring foundation. However, it must be supplemented with preventive controls before any production deployment to reduce dependence on post-attack reactive response.

---

---

# 2. TECHNICAL ANALYSIS

This section provides a detailed forensic examination of the incident. All conclusions stated herein are directly traceable to the evidence items catalogued in Section 2.2 and reproduced verbatim in Annex A.

---

## 2.1 Affected Systems and Data

### 2.1.1 Infrastructure Inventory

The laboratory environment consists of three **Ubuntu 22.04 LTS** virtual machines provisioned via Terraform into Azure Resource Group **`rg-wazuh-siem`**, connected through virtual network **`vnet-wazuh` (10.0.0.0/16)** with two dedicated subnets: a management subnet for the Wazuh manager and an agent subnet for both monitored workloads.

| Role | Hostname | Private IP | Public IP | Function During Incident |
|------|----------|:----------:|:---------:|--------------------------|
| SIEM Manager | `vm-wazuh-manager` | 10.0.1.4 | 4.193.177.161 | Log aggregation, rule analysis engine, SOAR orchestration, dashboard hosting |
| Web Server / Primary Victim | `vm-agent-webserver` | 10.0.2.4 | 20.212.116.217 | Nginx HTTP service on port 80; **primary attack target** |
| Application Server / Secondary | `vm-agent-appserver` | 10.0.2.5 | 4.193.174.166 | Log forwarding agent; used as alternative internal attacker platform |

Network Security Group rules permit inbound TCP **80** (HTTP) and **22** (SSH) to the agent subnet. The manager subnet permits TCP **443** (Wazuh Dashboard), **1514** (log forwarding), **1515** (agent enrollment), and **55000** (Wazuh API) from designated sources. Agent-to-manager communication traverses the internal virtual network over these ports.

### 2.1.2 Systems Directly and Indirectly Affected

**Directly affected:**
- `vm-agent-webserver` — Primary victim. Experienced elevated HTTP request volume, increased CPU and I/O load during flood, and subsequent host-firewall modification (iptables DROP) applied by SOAR. Web service availability was denied to the attacker IP following containment.

**Indirectly affected:**
- `vm-wazuh-manager` — Sustained elevated log ingestion, alert processing, and indexing activity during both flood phases. Manager services (wazuh-manager, wazuh-indexer, wazuh-dashboard) remained operational throughout.
- Administrator workstation — Following iptables DROP, the administrator's IP was blocked from direct SSH and HTTP access to the victim VM, requiring alternate access via Azure Portal Run command.

**Not affected:**
- `vm-agent-appserver` — No attack traffic was directed at this host; no anomalous log activity was generated.

### 2.1.3 Data Categories Processed During the Incident

| Data Category | Location | Sensitivity (Lab) | Role in Investigation |
|---------------|----------|:-----------------:|----------------------|
| Web access telemetry | `/var/log/nginx/access.log` | Low | Proves request flood, source IP, and User-Agent identity |
| Web error telemetry | `/var/log/nginx/error.log` | Low | Supplementary service health indicator |
| Wazuh agent operational logs | `/var/ossec/logs/ossec.log` | Low–Medium | Rule firing, alert generation, agent health |
| SOAR execution audit | `/var/ossec/logs/active-responses.log` | Medium | Primary evidence of automated response |
| Authentication logs | `/var/log/auth.log` | Medium | Post-incident administrative access audit |
| Indexed security alerts | Wazuh Indexer (OpenSearch) | Medium | Dashboard correlation and timeline reconstruction |
| Host firewall state | Kernel iptables | Low | Containment proof; packet drop counters |

**Data breach determination:** The investigation found **no evidence** of unauthorised data access, exfiltration, or modification. The incident is classified exclusively as an **availability incident**.

---

## 2.2 Evidence Sources and Analysis

### 2.2.1 Chain of Custody

All evidence was collected by authorised team members with full administrative credentials to the Azure subscription and SSH keys registered in the Terraform deployment. The following collection methods were employed:

- **Live SSH session** — log retrieval from `/var/ossec/logs/`, `/var/log/nginx/`, and iptables queries on `vm-agent-webserver` and `vm-wazuh-manager`.
- **Azure Portal Run command** — command execution when SSH access was restricted following SOAR blocking.
- **Screenshot capture** — Wazuh Dashboard alert views preserved as `screenshots/rule100103.png` and `screenshots/cek-soar-mitigasi.png`.
- **Repository commit** — all configuration artefacts (rules, active-response config) versioned in `https://github.com/pocongcyber77/miks-wazuh`.

**Important limitation:** No write-blocking forensic imaging was performed. Logs are volatile and represent point-in-time copies captured during or immediately after simulation. Memory forensics and full packet captures were outside the scope of this exercise.

### 2.2.2 Evidence Register

| Evidence ID | Source | Path / Location | Collection Method | Analysis Technique |
|:-----------:|--------|-----------------|-------------------|--------------------|
| E-01 | Wazuh Dashboard Alerts | `https://4.193.177.161` | UI screenshot; filter `rule.id:100103` | Timeline review; alert correlation |
| E-02 | Active response audit log | `/var/ossec/logs/active-responses.log` (agent) | SSH `tail` / Run command | Timestamp correlation; JSON payload parsing |
| E-03 | Nginx access log | `/var/log/nginx/access.log` (victim) | SSH `tail` | Request volume analysis; IP and User-Agent extraction |
| E-04 | iptables counters | Live kernel state on victim | `iptables -L INPUT -n -v` | Verify DROP rule insertion and packet count |
| E-05 | Agent registry | `agent_control -l` output on manager | SSH to manager | Confirm agent IDs and Active status |
| E-06 | Custom detection ruleset | `/var/ossec/etc/rules/local_rules.xml` | File review | Threshold, logic, and level validation |
| E-07 | Active response configuration | `/var/ossec/etc/ossec.conf` | File review | Confirm `firewall-drop` binding to rule IDs |
| E-08 | Terraform infrastructure output | `terraform output` (workstation) | CLI | IP address inventory and subnet mapping |
| E-09 | Attack simulation scripts | Repository `DEMO-SKRIP*.md` | Command history review | Prove authorised, controlled test conditions |

### 2.2.3 Analysis Methodology

The investigation adopted a structured approach aligned with **NIST SP 800-61 Revision 2** (Computer Security Incident Handling Guide), adapted for academic scope:

1. **Preparation** — Confirmed agent-to-manager connectivity, rule deployment validity (`wazuh-analysisd -t`), and SOAR active response configuration.
2. **Detection and Analysis** — Executed controlled simulation; monitored Wazuh Dashboard in real time; collected log artefacts from victim and manager.
3. **Containment Verification** — Observed `firewall-drop` execution via E-02; confirmed iptables DROP via E-04.
4. **Eradication and Recovery** — Removed DROP rules; verified HTTP 200 baseline restored.
5. **Post-Incident Documentation** — Compiled this report; archived all artefacts in repository.

Timestamp correlation across E-02, E-03, and E-01 was performed using **UTC** as the reference timezone. Discrepancies under one second are attributable to log write buffering and are not materially significant.

---

## 2.3 Indicators of Compromise (IoCs)

The following technical artifacts were identified as indicators directly associated with this incident. In a production environment, these should be submitted to threat intelligence platforms and used for perimeter blocking and cross-system hunting.

| IoC ID | Type | Value | Confidence | Phase | Notes |
|:------:|------|-------|:----------:|:-----:|-------|
| IOC-01 | IPv4 Address (external attacker) | `36.71.166.91` | High | I | PowerShell `Invoke-WebRequest` flood origin |
| IOC-02 | IPv4 Address (internal attacker) | `10.0.2.4` | High | II | `curl` loop from within Azure VNet |
| IOC-03 | Wazuh Rule ID | `100103` | High | I, II | DDoS correlation rule; SOAR trigger |
| IOC-04 | Wazuh Rule ID | `100100` | High | I, II | HTTP rate threshold precursor rule |
| IOC-05 | Wazuh Rule ID | `100099` | Medium | I, II | HTTP base event classification rule |
| IOC-06 | Alert Severity Level | `14` | High | I, II | Highest level in custom DDoS chain; triggers SOAR |
| IOC-07 | HTTP User-Agent String | `PowerShell/7.6.2 ...` | High | I | Phase I external attacker fingerprint |
| IOC-08 | HTTP User-Agent String | `curl/7.81.0` | High | II | Phase II internal attacker fingerprint |
| IOC-09 | Active Response Process | `active-response/bin/firewall-drop` | High | I, II | SOAR execution binary |
| IOC-10 | Host Artefact | `iptables DROP` rule on INPUT chain | High | I, II | Residual containment artefact on victim |
| IOC-11 | MITRE ATT&CK Technique | T1498 — Network Denial of Service | High | I, II | Primary technique classification |
| IOC-12 | MITRE ATT&CK Sub-technique | T1498.001 — Direct Network Flood | Medium | I, II | HTTP flood variant |

**Note:** IOC-01 and IOC-02 are known-benign lab artefacts in this context. In any future real-world deployment, their appearance in logs without prior authorisation would constitute a high-confidence threat signal requiring immediate escalation.

---

## 2.4 Root Cause Analysis

### 2.4.1 Method: Five Whys

| Why # | Question | Answer |
|:-----:|----------|--------|
| 1 | Why was the attacker's access to the web service denied? | The victim host's iptables DROP rule blocked all inbound traffic from the attacker IP after SOAR execution. |
| 2 | Why was the DROP rule applied? | The SOAR `firewall-drop` active response was triggered by Wazuh rule **100103**. |
| 3 | Why did rule 100103 fire? | Five or more events tagged with the `ddos` group were detected within a 120-second window, satisfying the correlation threshold. |
| 4 | Why were `ddos` group events generated? | Rule **100100** detected HTTP request volume exceeding 100 events per minute from a single source IP, matching on rule **100099** parent events. |
| 5 | Why did the flood traffic reach Nginx unimpeded? | No preventive rate-limiting or WAF control was deployed at the network edge. HTTP port 80 was fully exposed to the attacker's source address without ingress filtering. |

### 2.4.2 Formal Root Cause Statement

**Primary Root Cause (Technical):**  
The deliberate generation of high-rate HTTP GET requests against `vm-agent-webserver` saturated the detection threshold of the custom Wazuh DDoS ruleset. The absence of any preventive ingress control — no WAF, no `limit_req_zone` in Nginx, no Azure Application Gateway — allowed all attack traffic to reach the application tier, creating an availability condition for the attacker IP until the SOAR response completed approximately one to two minutes after flood onset.

**Contributing Cause 1 — Architectural:**  
The lab design adopted a **detect-and-respond** security posture in the absence of **prevent-and-protect** controls at the network boundary. This is acceptable as a monitoring exercise but constitutes a material risk in any production environment.

**Contributing Cause 2 — Rule Sensitivity:**  
Rule 100103 is configured with `frequency="5"` and `timeframe="120"`. This threshold is intentionally sensitive to ensure reliable detection during lab simulation but may generate false positives against high-traffic production services if deployed without tuning.

**Contributing Cause 3 — Default Nginx Configuration:**  
Nginx was installed with default configuration. No `limit_req_zone` or `limit_conn_zone` directives were applied to the HTTP server block, providing no application-level rate limiting independent of the SIEM.

**Excluded as Root Causes:**  
- Wazuh agent failure (agents remained in Active state throughout);
- Rule syntax error (validated via `wazuh-analysisd -t` prior to testing);
- Unauthorised external attacker (all attack traffic was team-generated under explicit authorisation).

### 2.4.3 Control Effectiveness Assessment

| Control | Expected Function | Observed Result | Verdict |
|---------|-------------------|-----------------|:-------:|
| Custom SIEM rules 100099–100103 | Detect DDoS patterns | Fired correctly in both phases | **Effective** |
| SOAR `firewall-drop` active response | Automatically block attacker IP | Executed in < 1 second after rule 100103 | **Effective** |
| Azure NSG | Restrict inbound ports | Port 80 intentionally open to public | **Partial** |
| WAF / Nginx rate limiting | Prevent flood traffic reaching application | Not implemented | **Absent — Ineffective** |

---

## 2.5 Technical Timeline

All timestamps are **Coordinated Universal Time (UTC)**. Date: **1 June 2026**.

### 2.5.1 Pre-Incident Baseline

| Time | Event | Evidence Reference |
|------|-------|--------------------|
| Prior to 09:00 | Terraform provisioned RG, VNet, NSG, and three VMs | E-08 |
| Prior to 09:00 | Wazuh 4.10 installed on manager; all services **active** | Bootstrap logs |
| Prior to 09:00 | Agents 001 (`vm-agent-appserver`) and 002 (`vm-agent-webserver`) enrolled — status **Active** | E-05 |
| Prior to 09:00 | `local_rules.xml` (rules 100099–100103) deployed and validated | E-06 |
| Prior to 09:00 | `active-response.xml` configured; `firewall-drop` bound to rule IDs 100100, 100101, 100103 | E-07 |
| Prior to 09:00 | Nginx HTTP baseline confirmed: `curl http://20.212.116.217/` → HTTP 200 | Operational test |

### 2.5.2 Phase I — Primary Incident (External Source, 09:51 UTC)

| Time (UTC) | Event | Evidence Reference |
|:----------:|-------|--------------------|
| **09:51:13** | High-rate HTTP GET flood initiated from `36.71.166.91` (PowerShell) | E-03, E-09 |
| **09:51:13** | Wazuh agent 002 ingests Nginx access log entries; rule 100099 and 100100 match | E-06 |
| **09:51:13** | Rule **100103** correlation threshold satisfied — level 14 alert generated | E-01 |
| **09:51:13** | Wazuh `execd` receives active response command; `firewall-drop: Starting` logged | E-02 |
| **09:51:13** | `iptables -I INPUT -s 36.71.166.91 -j DROP` executed on victim | E-04 |
| **09:51:13** | `firewall-drop: Ended` logged — containment complete | E-02 |
| Post-09:51 | Subsequent requests from `36.71.166.91` silently dropped at kernel level | E-04 (58 packets) |
| Post-09:51 | Administrator SSH/HTTP from blocked IP rejected — alternate access via Azure Run command required | Operational observation |

### 2.5.3 Phase II — Secondary Incident (Internal Source, 15:25 UTC)

| Time (UTC) | Event | Evidence Reference |
|:----------:|-------|--------------------|
| **15:25:16** | Burst HTTP GET from `10.0.2.4` (curl) to `http://10.0.2.4/` within VNet | E-03 |
| **15:25:18** | Rule **100103** fires — level 14 alert | E-01 |
| **15:25:18** | `firewall-drop: Starting` → `iptables DROP 10.0.2.4` → `firewall-drop: Ended` | E-02, E-04 |

### 2.5.4 Consolidated Timeline Diagram

```
Date: 1 June 2026 | Timezone: UTC

PREPARATION ──────────────────────────────────────────────────────────
  [Pre-09:00]  Infrastructure provisioned, Wazuh deployed, rules active

PHASE I ──────────────────────────────────────────────────────────────
  09:51:13  → HTTP FLOOD (36.71.166.91)
               └─ Rules 100099 / 100100 match
               └─ Rule 100103 correlation → ALERT Level 14
               └─ firewall-drop: Starting
               └─ iptables DROP 36.71.166.91
               └─ firewall-drop: Ended  ← <1 second total
  Post-09:51 → 58 packets dropped; admin IP blocked (collateral)

PHASE II ─────────────────────────────────────────────────────────────
  15:25:16  → HTTP FLOOD (10.0.2.4 via curl)
  15:25:18  → Rule 100103 → ALERT → firewall-drop → iptables DROP 10.0.2.4

RECOVERY ─────────────────────────────────────────────────────────────
  Post-test  → iptables -D (manual rollback); HTTP 200 baseline restored
```

---

## 2.6 Nature of the Attack

### 2.6.1 Threat Classification

| Attribute | Determination |
|-----------|---------------|
| **Incident type** | Application-layer Denial of Service (DoS) — simulated Distributed (DDoS) scenario |
| **OSI layer** | Layer 7 — HTTP Application |
| **Attack vector** | High-volume HTTP GET requests to root path (`/`) |
| **Target service** | Nginx web server on `vm-agent-webserver:80` |
| **Attack duration** | Seconds to minutes per phase (controlled simulation) |
| **Authorisation** | Explicit — coursework red-team exercise |
| **Persistence mechanism** | None identified |
| **Privilege escalation** | None identified |
| **Lateral movement** | None identified |
| **Data exfiltration** | None identified |

### 2.6.2 Attacker Tools and Procedures

| Tool / Method | Platform | Phase | Purpose |
|---------------|----------|:-----:|---------|
| `Invoke-WebRequest` loop | Windows PowerShell 7.6.2 | I | External HTTP flood from attacker workstation |
| `curl` in bash loop | Linux (Azure VM) | II | Internal HTTP flood via private network |
| Azure Virtual Network | Cloud infrastructure | II | Provide private-IP access path to victim |

### 2.6.3 MITRE ATT&CK Framework Mapping

| Tactic | Technique Name | Technique ID | Applicability |
|--------|----------------|:------------:|:-------------:|
| Impact | Network Denial of Service | **T1498** | **Applicable** — primary technique |
| Impact | Network Denial of Service: Direct Network Flood | **T1498.001** | **Applicable** — HTTP flood sub-technique |
| Impact | Endpoint Denial of Service | T1499 | Not primary for this scenario |

### 2.6.4 Detection Rule Logic Summary

| Rule ID | Severity Level | Logic | SOAR Trigger |
|:-------:|:--------------:|-------|:------------:|
| 100099 | 3 | Base HTTP request event — tags events from Nginx log | No |
| 100100 | 10 | ≥ 100 events/minute from a single source IP (`if_matched_sid 100099`) | Yes (precursor) |
| 100101 | 12 | SYN flood indicator from kernel string match | Yes (not triggered in this test) |
| 100102 | 12 | UDP flood rate threshold | Yes (not triggered in this test) |
| **100103** | **14** | ≥ 5 `ddos` group events within 120 seconds (`if_matched_group ddos`) | **Yes — primary SOAR trigger** |

The complete rule definitions are committed to `config/wazuh/local_rules.xml` in the project repository and reproduced in **Annex A, Section A.5**.

---

---

# 3. IMPACT ANALYSIS

This section assesses the consequences of the incident across business, operational, and legal/reputational dimensions. All assessments are stated within the **laboratory context** with explicit analogues for production environments where relevant.

## 3.1 Incident Summary

| Field | Value |
|-------|-------|
| **Incident ID** | INC-MIKS-WAZUH-2026-001 |
| **Date of Analysis** | 1 June 2026 |
| **Lead Analysts** | Ahmad Ibnu Athaillah; Diva Aulia Rosa |
| **Incident Type** | Simulated DDoS — HTTP Application-Layer Flood |
| **Affected Assets** | `vm-agent-webserver` (primary); `vm-wazuh-manager` (indirect) |
| **Overall Severity (Lab)** | **HIGH** — critical alert generated; automated containment activated |
| **Overall Severity (Production Analogue)** | **MEDIUM–HIGH** — depending on traffic scale and absence of preventive controls |

## 3.2 Business Functions Impact

The laboratory environment does not host revenue-generating services. Business impact is therefore assessed in terms of **educational mission continuity** and **risk exposure analogues** applicable to a production equivalent.

| Impact Area | Laboratory Assessment | Production Analogue |
|-------------|----------------------|---------------------|
| **Core operations** | Academic deliverables (Task #1, Task #2) were directly supported by the successful simulation. No disruption to course objectives. | HTTP flood at scale would disrupt any customer-facing web service, impair transactions, and trigger SLA penalties. |
| **Service availability** | Web service remained available to **non-blocked IPs**. Containment was source-specific. No global outage. | Depending on attack scale and origin diversity, a real DDoS may degrade service globally before per-IP blocking is effective. |
| **Financial loss** | None identified. Azure consumption remained within student subscription credits. | Potential revenue loss during downtime; cost of incident response; cost of emergency infrastructure scaling. |
| **Productivity loss** | Minimal. Analysts required alternate access path when workstation IP was inadvertently blocked by SOAR. Estimated remediation effort < 1 hour. | Operator lockout during active incident increases response time, amplifying downstream impact. |

**Management Conclusion:** The simulation confirmed that the SIEM/SOAR stack successfully limits the blast radius of source-specific attacks. However, without preventive rate-limiting at the network edge, a real distributed attack originating from a large number of IPs would not be adequately neutralised by single-IP firewall rules alone.

## 3.3 Operational Impact

| Impact Area | Assessment |
|-------------|------------|
| **Data Integrity** | No adverse impact. No unauthorised modification of application content, database records, or system configurations was identified during or after the incident. |
| **Data Confidentiality** | No adverse impact. Logs contain only HTTP metadata (IP addresses, request paths, timestamps, User-Agent strings). No sensitive personal data or credentials were processed in lab content. |
| **System Performance** | Temporary elevation of CPU utilisation, disk I/O, and inbound network throughput on `vm-agent-webserver` during each flood phase. Wazuh indexer on the manager sustained a brief increase in log ingestion rate. No service crash or uncontrolled resource exhaustion was observed. |
| **SIEM/SOAR Availability** | Positive. The monitoring stack remained fully operational throughout both incident phases. Alert generation, indexing, and active response executed without interruption. |
| **Recovery Effort** | Low. Manual recovery (iptables `-D` command) was achievable in under five minutes. Automated recovery occurs at SOAR active-response timeout expiry (configured at 3600 seconds). |
| **Audit Trail Completeness** | Positive. All events from flood onset through containment and recovery are fully reconstructable from logs preserved in E-01 through E-09. |

## 3.4 Reputation and Legal Impact

| Impact Area | Laboratory Assessment | Production Consideration |
|-------------|----------------------|--------------------------|
| **Customer Trust** | Not applicable — no external customers. | Publicised outages erode user trust, particularly for services with SLA commitments. |
| **Public Relations** | Not applicable. | A significant availability incident on a public web service may require proactive status-page communication and post-mortem publication. |
| **Regulatory Compliance** | Not applicable in academic context. | Depending on industry and jurisdiction, prolonged availability incidents may trigger mandatory notification requirements (e.g., GDPR Art. 33, financial sector regulations). |
| **Legal Liability** | None — attack was fully authorised on team-owned infrastructure. | Unauthorised DDoS activity against third-party infrastructure carries criminal liability under Indonesian ITE Law (UU No. 11/2008 as amended) and international equivalents. |

## 3.5 Impact Severity Determination

| Dimension | Severity | Justification |
|-----------|:--------:|---------------|
| Availability | **High** | Service denied to attacker IP; collateral admin lockout occurred |
| Confidentiality | **None** | No data accessed or exfiltrated |
| Integrity | **None** | No data or system configuration modified |
| Financial | **None (lab)** | No monetary loss in controlled environment |
| Reputation | **None (lab)** | No external stakeholders affected |
| **Composite Severity** | **HIGH** | Driven by availability impact and detection of critical-level (L14) alert |

The composite severity of **HIGH** reflects the confirmed criticality of the alert and the demonstrated availability impact, notwithstanding the controlled nature of the simulation. This rating is consistent with NIST severity classifications for incidents involving confirmed service disruption and automated emergency response activation.

---

---

# 4. RESPONSE AND RECOVERY ANALYSIS

This section documents the complete incident resolution lifecycle, from initial containment through threat eradication, system recovery, and long-term post-incident improvements.

---

## 4.1 Immediate Response Actions

### 4.1.1 Automated Containment Sequence

Upon generation of attack traffic, the entire initial response was **fully automated**. No manual analyst intervention was required to initiate blocking. The following sequence was observed and confirmed across evidence items E-01, E-02, and E-04:

| Step | Action | Responsible Component | Automated |
|:----:|--------|-----------------------|:---------:|
| 1 | Nginx access log entries generated for each HTTP GET request | Nginx web server | Yes |
| 2 | Wazuh agent 002 collected and forwarded log data to manager | Wazuh agent (`wazuh-agentd`) | Yes |
| 3 | Manager analysis daemon matched rule 100099 (base HTTP event) | `wazuh-analysisd` | Yes |
| 4 | Rule 100100 matched — source IP exceeded 100 requests/minute threshold | `wazuh-analysisd` | Yes |
| 5 | Rule 100103 correlation threshold satisfied — 5+ `ddos` group events in 120 seconds | `wazuh-analysisd` | Yes |
| 6 | Level 14 alert indexed and displayed on Wazuh Dashboard | Wazuh Indexer / Dashboard | Yes |
| 7 | Manager `execd` dispatched `firewall-drop` command to agent 002 | `wazuh-execd` | Yes |
| 8 | `firewall-drop` binary executed on victim; `iptables -I INPUT -s <SRC> -j DROP` applied | Active response script | Yes |
| 9 | Execution result logged in `/var/ossec/logs/active-responses.log` | `firewall-drop` | Yes |
| 10 | Analyst reviewed E-01, E-02, and E-04 to verify containment | Security analyst | **No** |

**Containment Objective:** Prevent inbound HTTP flood traffic from the identified source IP from reaching the Nginx application service.

**Result:** **Achieved** — for both Phase I (`36.71.166.91`) and Phase II (`10.0.2.4`).

**Mean Time to Contain (MTTC):** Less than **1 second** elapsed between rule 100103 firing and `firewall-drop: Ended` being recorded. The total window from flood onset to containment was approximately **one to two minutes**, representing the time required to satisfy the correlation threshold in rule 100103.

**Collateral Effect:** Legitimate traffic from the blocked IP — including administrator SSH sessions and browser access — was refused following DROP rule insertion. This is expected and documented behaviour. Analysts must provision alternate access paths (e.g., Azure Portal Run command or a separate management IP) prior to initiating DDoS simulation exercises.

### 4.1.2 Manual Actions Performed by Analysts

| Action | Time | Analyst | Method |
|--------|------|---------|--------|
| Launched attack simulation (Phase I) | 09:51 UTC | Team | PowerShell `Invoke-WebRequest` loop |
| Verified alert in Wazuh Dashboard | ~09:52 UTC | Team | Rule filter `rule.id:100103` |
| Confirmed iptables DROP on victim | ~09:52 UTC | Team | `iptables -L INPUT -n -v` via SSH / Run command |
| Launched attack simulation (Phase II) | 15:25 UTC | Team | `curl` loop via Azure Run command |
| Verified SOAR execution (Phase II) | ~15:26 UTC | Team | `active-responses.log` review |
| Screenshot capture for evidence | During test | Team | Wazuh Dashboard and terminal |

---

## 4.2 Eradication Measures

The threat in this incident was a controlled, authorised simulation. Nevertheless, formal eradication steps are documented to establish a repeatable procedure applicable to real incidents.

| Eradication Measure | Description | Status | Notes |
|--------------------|-------------|:------:|-------|
| **Network isolation of attacker** | SOAR-applied iptables DROP rule on victim INPUT chain blocks all inbound traffic from attacker IP | **Completed** (automated) | Applied to `36.71.166.91` and `10.0.2.4` |
| **Termination of attack traffic** | Attack simulation ceased by operator decision following successful validation | **Completed** (manual) | No further flood traffic after confirmation |
| **Malware eradication** | Not applicable — no malware was deployed during this incident | N/A | — |
| **Compromised account revocation** | Not applicable — no credentials were compromised or abused | N/A | — |
| **Persistence mechanism removal** | Not applicable — no backdoor or scheduled task was installed | N/A | — |
| **Configuration rollback** | No system configuration was altered by the attacker; Wazuh and Nginx configs verified intact | **Completed** (verification only) | — |

**Formal Eradication Determination:** The threat was fully eradicated at the network boundary of the victim host for all identified source IPs. The Wazuh SIEM, Nginx service, and all agent configurations were confirmed to be in a known-good, unaltered state following the simulation.

---

## 4.3 Recovery Steps

The following steps constitute the **standard recovery procedure** to be executed following each DDoS simulation exercise, restoring all systems to a normal, secure operating state.

| Step | Action | Responsible | Verification Command / Check |
|:----:|--------|-------------|------------------------------|
| 1 | Confirm `wazuh-agent` service is active on victim | Analyst | `systemctl is-active wazuh-agent` → `active` |
| 2 | Confirm `nginx` service is active on victim | Analyst | `systemctl is-active nginx` → `active` |
| 3 | Remove SOAR-applied DROP rule for each test source IP | Analyst | `iptables -D INPUT -s <IP> -j DROP` |
| 4 | Verify iptables INPUT chain is clean or intentionally configured | Analyst | `iptables -L INPUT -n -v` — no unintended DROP entries |
| 5 | Execute local HTTP functional test on victim | Analyst | `curl -I http://127.0.0.1/` → HTTP/1.1 200 OK |
| 6 | Execute external HTTP functional test from admin workstation | Analyst | `curl -I http://20.212.116.217/` → HTTP/1.1 200 OK |
| 7 | Confirm both agents are in **Active** status on manager | Analyst | `agent_control -l` → ID 001, 002 Active |
| 8 | Confirm Wazuh Dashboard accessible and indexer operational | Analyst | Browser `https://4.193.177.161` → login successful |
| 9 | Update incident status to **Closed** | Lead Analyst | INC-MIKS-WAZUH-2026-001 → Closed |

**Recovery Time Objective (RTO) Achieved:** Manual recovery was completed in under **15 minutes** for both phases. Automatic recovery occurs upon SOAR active-response timeout expiration, configured at **3600 seconds** (1 hour) from time of rule execution.

**Recovery Point Objective (RPO):** Not applicable — the lab web service hosts only static content; no data loss or database rollback was required.

**Recovery Completeness Determination:** Full service restoration was confirmed via external HTTP 200 test from a non-blocked source address and via Wazuh agent status verification. The incident is formally recorded as **Closed**.

---

## 4.4 Post-Incident Actions

Based on the investigative findings documented in Sections 2 through 4.3, the following specific recommendations are mandated for long-term security improvement. These recommendations directly address vulnerabilities exposed by the incident.

### 4.4.1 Technical Security Improvements

| No. | Recommendation | Priority | Addresses |
|:---:|----------------|:--------:|-----------|
| T-01 | Deploy an Azure Application Gateway with Web Application Firewall (WAF) policy in front of `vm-agent-webserver` public HTTP endpoint. Configure rate-based rules to drop sources exceeding defined request-per-second thresholds. | **Critical** | Root cause — absence of preventive ingress control |
| T-02 | Enable Nginx `limit_req_zone` and `limit_conn_zone` directives on the `/` location block to enforce application-level connection and request rate limits independent of SIEM. | **Critical** | Contributing cause 3 — default Nginx configuration |
| T-03 | Implement alert notification integrations (email via Postfix/SMTP, Microsoft Teams webhook, or ServiceNow) for Wazuh alerts at level 12 and above, ensuring human situational awareness in parallel with automated SOAR action. | **High** | Alert visibility gap |
| T-04 | Restrict SSH administrative access (NSG inbound TCP 22) to a defined allowlist of known IP ranges (campus, team VPN exit nodes). | **High** | Collateral lockout risk; administrative surface reduction |
| T-05 | Extend DDoS simulation coverage to include SYN flood (via `hping3`) and UDP flood scenarios to validate rules 100101 and 100102 in addition to HTTP flood rule 100103. | **Medium** | Validation completeness |
| T-06 | Review and tune rule 100103 thresholds (`frequency` and `timeframe`) based on observed baseline traffic rates from production equivalents to reduce false positive risk. | **Medium** | Rule sensitivity |
| T-07 | Automate deployment of Wazuh rules and active response configuration via Ansible post-Terraform provisioning to eliminate configuration drift risk. | **Medium** | Operational consistency |

### 4.4.2 Process and Governance Improvements

| No. | Recommendation | Priority | Addresses |
|:---:|----------------|:--------:|-----------|
| P-01 | Publish a formal **Incident Response Playbook** referencing this report's structure as the template for all future incidents in this environment. | **High** | Process formalisation |
| P-02 | Define explicit **incident roles**: Incident Commander (coordination), Technical Analyst (investigation), Communications Lead (stakeholder updates). | **High** | Role clarity during incidents |
| P-03 | Conduct **quarterly tabletop exercises** simulating DDoS, malware, and credential compromise scenarios to maintain team readiness and detect rule drift. | **Medium** | Continuous validation |
| P-04 | Establish an **evidence retention policy**: log artefacts, screenshots, and report documents to be archived per incident ID in the version-controlled repository with a minimum retention of 12 months. | **Medium** | Evidence governance |

### 4.4.3 Administrative and Decommissioning Actions

| No. | Action | Timeline |
|:---:|--------|----------|
| A-01 | Execute `terraform destroy` on all Azure resources in `rg-wazuh-siem` immediately upon completion of coursework evaluation. | Upon course completion |
| A-02 | Rotate Wazuh Dashboard administrator credentials (`admin` and `kibanaserver`) if shared outside the project team during laboratory exercises. | Immediate |
| A-03 | Tag repository at `task2-ir-v1.0` upon final submission to create a permanent, immutable reference point for the Task #2 deliverables. | Upon submission |

---

---

# 5. ANNEX A — TECHNICAL SUPPORTING DATA

This annex provides the complete technical artefacts referenced throughout Sections 1 through 4. All excerpts are presented verbatim or with minimal summarisation, without alteration of material facts.

---

### A.1 Terraform Infrastructure Output

```text
wazuh_manager_public_ip   = "4.193.177.161"
agent_webserver_public_ip = "20.212.116.217"
agent_appserver_public_ip = "4.193.174.166"
wazuh_manager_private_ip  = "10.0.1.4"
agent_webserver_private_ip = "10.0.2.4"
agent_appserver_private_ip = "10.0.2.5"
dashboard_url             = "https://4.193.177.161"
```

*Source: E-08 — `terraform output` executed on administrator workstation post-deployment.*

---

### A.2 Wazuh Agent Registry

```text
Wazuh agent_control. List of available agents:

   ID: 000, Name: vm-wazuh-manager (server), IP: 127.0.0.1, Active/Local
   ID: 001, Name: vm-agent-appserver,  IP: any,       Active
   ID: 002, Name: vm-agent-webserver,  IP: any,       Active
```

*Source: E-05 — `agent_control -l` executed on `vm-wazuh-manager` via SSH.*

---

### A.3 Active Response Log — Phase I (09:51:13 UTC)

```text
2026/06/01 09:51:13 active-response/bin/firewall-drop: Starting
{
  "version": 1,
  "origin": { "name": "node01", "module": "wazuh-execd" },
  "command": "add",
  "parameters": {
    "alert": {
      "rule": {
        "level": 14,
        "description": "DDoS: Confirmed attack — correlated indicators (active response)",
        "id": "100103",
        "groups": ["ddos", "attack", "active_response"]
      },
      "agent": {
        "id": "002",
        "name": "vm-agent-webserver",
        "ip": "10.0.2.4"
      },
      "data": {
        "srcip": "36.71.166.91"
      }
    }
  }
}
2026/06/01 09:51:13 active-response/bin/firewall-drop: Ended
```

*Source: E-02 — `/var/ossec/logs/active-responses.log` on `vm-agent-webserver`.*

---

### A.4 Active Response Log — Phase II (15:25:18 UTC)

```text
2026/06/01 15:25:18 active-response/bin/firewall-drop: Starting
{
  "rule": {
    "level": 14,
    "description": "DDoS: Confirmed attack — correlated indicators (active response)",
    "id": "100103"
  },
  "data": {
    "srcip": "10.0.2.4"
  },
  "full_log": "10.0.2.4 - - [01/Jun/2026:15:25:16 +0000] \"GET / HTTP/1.1\" 200 232 \"-\" \"curl/7.81.0\""
}
2026/06/01 15:25:18 active-response/bin/firewall-drop: Ended
```

*Source: E-02 — `/var/ossec/logs/active-responses.log` on `vm-agent-webserver`.*

---

### A.5 Custom Detection Rules (`local_rules.xml`)

```xml
<!-- Base HTTP event rule -->
<rule id="100099" level="3">
  <if_sid>31100</if_sid>
  <description>HTTP: Web server access event</description>
  <group>web,access,</group>
</rule>

<!-- HTTP request rate threshold — potential DDoS precursor -->
<rule id="100100" level="10" frequency="100" timeframe="60">
  <if_matched_sid>100099</if_matched_sid>
  <same_srcip />
  <description>DDoS: High HTTP request rate from single source IP</description>
  <group>ddos,attack,</group>
</rule>

<!-- SYN flood indicator -->
<rule id="100101" level="12">
  <if_sid>5700</if_sid>
  <match>SYN flood</match>
  <description>DDoS: Possible SYN flood detected</description>
  <group>ddos,attack,</group>
</rule>

<!-- UDP flood rate threshold -->
<rule id="100102" level="12" frequency="200" timeframe="60">
  <if_sid>4100</if_sid>
  <same_srcip />
  <description>DDoS: High UDP packet rate from single source</description>
  <group>ddos,attack,</group>
</rule>

<!-- DDoS correlation rule — SOAR trigger -->
<rule id="100103" level="14" frequency="5" timeframe="120">
  <if_matched_group>ddos</if_matched_group>
  <description>DDoS: Confirmed attack — correlated indicators (active response)</description>
  <group>ddos,attack,active_response,</group>
</rule>
```

*Source: E-06 — `config/wazuh/local_rules.xml` (repository); deployed to `/var/ossec/etc/rules/local_rules.xml` on manager.*

---

### A.6 Active Response Configuration (`ossec.conf` excerpt)

```xml
<active-response>
  <command>firewall-drop</command>
  <location>local</location>
  <rules_id>100100,100101,100103</rules_id>
  <timeout>3600</timeout>
</active-response>
```

*Source: E-07 — `/var/ossec/etc/ossec.conf` on `vm-wazuh-manager`.*

---

### A.7 iptables Verification — Post-Containment

```text
Chain INPUT (policy ACCEPT 0 packets, 0 bytes)
 pkts bytes target  prot opt in  out  source             destination
   58     0 DROP    all  --  *   *    36.71.166.91       0.0.0.0/0
    0     0 DROP    all  --  *   *    10.0.2.4           0.0.0.0/0
```

*Source: E-04 — `iptables -L INPUT -n -v` executed on `vm-agent-webserver` following Phase I and Phase II containment.*

---

### A.8 Nginx Access Log Excerpt — Phase II

```text
10.0.2.4 - - [01/Jun/2026:15:25:16 +0000] "GET / HTTP/1.1" 200 232 "-" "curl/7.81.0"
10.0.2.4 - - [01/Jun/2026:15:25:16 +0000] "GET / HTTP/1.1" 200 232 "-" "curl/7.81.0"
10.0.2.4 - - [01/Jun/2026:15:25:17 +0000] "GET / HTTP/1.1" 200 232 "-" "curl/7.81.0"
10.0.2.4 - - [01/Jun/2026:15:25:17 +0000] "GET / HTTP/1.1" 200 232 "-" "curl/7.81.0"
[... repeated burst pattern — truncated for brevity ...]
```

*Source: E-03 — `/var/log/nginx/access.log` on `vm-agent-webserver`.*

---

### A.9 Wazuh Dashboard Threat Hunting Queries

The following queries were used during the investigation to locate and correlate relevant alerts:

```
rule.id:100103
```
*(Retrieves all alerts triggered by the DDoS confirmation and SOAR rule)*

```
rule.groups:ddos
```
*(Retrieves all alerts in the DDoS alert group across all rules in the chain)*

```
agent.name:vm-agent-webserver AND rule.level:>=10
```
*(Retrieves high-severity alerts from the victim agent only)*

*Source: E-01 — Wazuh Dashboard, accessible at `https://4.193.177.161`.*

---

### A.10 Authorised Attack Simulation Commands

**Phase I — External flood from administrator workstation (Windows PowerShell):**

```powershell
$target = "http://20.212.116.217/"
1..200 | ForEach-Object {
    try {
        Invoke-WebRequest -Uri $target -UseBasicParsing -TimeoutSec 5 | Out-Null
    } catch {}
}
```

**Phase II — Internal flood from Azure VM (bash via Azure Run command on `vm-wazuh-manager`):**

```bash
for i in $(seq 1 200); do
    curl -s -o /dev/null --connect-timeout 3 "http://10.0.2.4/" || true
done
```

*Source: E-09 — `DEMO-SKRIP-AZURE-VM.md`; team command history.*

---

### A.11 Screenshot Evidence Exhibits

| Exhibit ID | Filename | Description | Referenced In |
|:----------:|----------|-------------|:-------------:|
| EX-01 | `screenshots/rule100103.png` | Wazuh Dashboard — Alert view for rule ID 100103, level 14, Phase I | Section 2.2, 2.3 |
| EX-02 | `screenshots/cek-soar-mitigasi.png` | Active response log and iptables verification confirming SOAR execution | Section 4.1, 4.2 |

*Note: Screenshots are stored in the `screenshots/` directory of the project repository at https://github.com/pocongcyber77/miks-wazuh.*

---

### A.12 Related Documentation Index

| Document | Repository Path | Purpose |
|----------|-----------------|---------|
| System Architecture Diagram | `Architecture.md` | Infrastructure overview |
| Task #1 Implementation Report | `LAPORAN.md` | SIEM/SOAR deployment documentation (Indonesian) |
| Demonstration Script (Workstation) | `DEMO-SKRIP.md` | PowerShell-based demo narration |
| Demonstration Script (Azure VM) | `DEMO-SKRIP-AZURE-VM.md` | Bash-based demo via Azure Run command |
| Deployment and Installation Guide | `README.md` | Step-by-step provisioning reference |
| Custom Detection Rules | `config/wazuh/local_rules.xml` | Rule definitions 100099–100103 |
| Active Response Configuration | `config/wazuh/active-response.xml` | SOAR binding configuration |
| SOAR Deployment Script | `scripts/deploy-soar.ps1` | Automated SOAR deployment from Windows |

---

<div align="center">

<br><br>

**— END OF REPORT —**

<br>

**Incident Investigation Report**  
**INC-MIKS-WAZUH-2026-001**

<br>

Ahmad Ibnu Athaillah · NRP 5027241024  
Diva Aulia Rosa · NRP 5027241003

<br>

*Institut Teknologi Sepuluh Nopember — Manajemen Infrastruktur dan Keamanan Sistem — June 2026*

</div>

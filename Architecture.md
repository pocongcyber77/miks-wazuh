# Wazuh SIEM Architecture — Azure Cloud Deployment

## 1. Infrastructure Architecture

```mermaid
graph TB
    subgraph azure ["AZURE CLOUD PLATFORM — Student Free Tier ($100 Credit)"]
        direction TB

        subgraph rg ["Resource Group: rg-wazuh-siem"]

            subgraph vnet ["Virtual Network: vnet-wazuh — 10.0.0.0/16"]

                subgraph sn1 ["Subnet: sn-manager — 10.0.1.0/24"]
                    VM1["VM: vm-wazuh-manager\nOS: Ubuntu Server 22.04 LTS\nSize: Standard_B2s\n2 vCPU | 4 GB RAM | 8 GB SSD\nPrivate IP: 10.0.1.4\nPublic IP: Assigned (Static)"]
                end

                subgraph sn2 ["Subnet: sn-agents — 10.0.2.0/24"]
                    VM2["VM: vm-agent-webserver\nOS: Ubuntu Server 22.04 LTS\nSize: Standard_B1s\n1 vCPU | 1 GB RAM | 4 GB SSD\nPrivate IP: 10.0.2.4\nPublic IP: Assigned (Static)"]

                    VM3["VM: vm-agent-appserver\nOS: Ubuntu Server 22.04 LTS\nSize: Standard_B1s\n1 vCPU | 1 GB RAM | 4 GB SSD\nPrivate IP: 10.0.2.5\nPublic IP: Assigned (Static)"]
                end

            end

            NSG1["NSG: nsg-manager\nInbound Rules:\n  ALLOW TCP 22 (SSH)\n  ALLOW TCP 443 (Dashboard)\n  ALLOW TCP 1514 (Agent Comm)\n  ALLOW TCP 1515 (Agent Enrollment)\n  ALLOW TCP 55000 (Wazuh API)\n  DENY * (Default)"]

            NSG2["NSG: nsg-agents\nInbound Rules:\n  ALLOW TCP 22 (SSH)\n  ALLOW TCP 80 (HTTP - Nginx)\n  DENY * (Default)"]

        end
    end

    NSG1 ---|"Attached"| sn1
    NSG2 ---|"Attached"| sn2
```

## 2. Wazuh Component Architecture

```mermaid
graph TB
    subgraph manager ["VM: vm-wazuh-manager — 10.0.1.4"]
        direction TB

        subgraph wazuhServer ["Wazuh Manager (wazuh-manager.service)"]
            ANALYSISD["analysisd\nLog Analysis Engine\nRule Matching and Decoding"]
            REMOTED["remoted\nAgent Communication\nListening on TCP 1514"]
            AUTHD["authd\nAgent Enrollment\nListening on TCP 1515"]
            EXECD["execd\nActive Response Execution"]
            APID["wazuh-apid\nRESTful API\nListening on TCP 55000"]
            MODULESD["modulesd\nVulnerability Detection\nSecurity Configuration Assessment"]
        end

        subgraph indexer ["Wazuh Indexer (wazuh-indexer.service)"]
            OPENSEARCH["OpenSearch 2.x Engine\nListening on TCP 9200\nData Path: /var/lib/wazuh-indexer"]
            INDICES["Indices:\n  wazuh-alerts-*\n  wazuh-archives-*\n  wazuh-monitoring-*\n  wazuh-statistics-*"]
        end

        subgraph dashboard ["Wazuh Dashboard (wazuh-dashboard.service)"]
            DASHSRV["OpenSearch Dashboards\nListening on TCP 443 (HTTPS)\nReverse Proxy: Nginx"]
        end

        ANALYSISD -->|"Decoded alerts"| OPENSEARCH
        OPENSEARCH --- INDICES
        INDICES -->|"Query and render"| DASHSRV
        REMOTED -->|"Received events"| ANALYSISD
        ANALYSISD -->|"Trigger command"| EXECD
        APID -->|"Management calls"| ANALYSISD
    end

    subgraph agent1 ["VM: vm-agent-webserver — 10.0.2.4"]
        direction TB
        AGENTD1["wazuh-agentd\nAgent Daemon\nConnects to Manager TCP 1514"]
        LOGC1["logcollector\nMonitored Files:\n  /var/log/syslog\n  /var/log/auth.log\n  /var/log/kern.log\n  /var/log/nginx/access.log\n  /var/log/nginx/error.log"]
        SYSC1["syscheck\nFile Integrity Monitoring\nMonitored: /etc, /usr/bin, /usr/sbin"]
        ROOTC1["rootcheck\nRootkit Detection\nSystem Auditing"]
        NGINXSVC["nginx.service\nListening on TCP 80\nDocRoot: /var/www/html"]
    end

    subgraph agent2 ["VM: vm-agent-appserver — 10.0.2.5"]
        direction TB
        AGENTD2["wazuh-agentd\nAgent Daemon\nConnects to Manager TCP 1514"]
        LOGC2["logcollector\nMonitored Files:\n  /var/log/syslog\n  /var/log/auth.log\n  /var/log/kern.log\n  /var/log/dpkg.log"]
        SYSC2["syscheck\nFile Integrity Monitoring\nMonitored: /etc, /usr/bin, /usr/sbin"]
        ROOTC2["rootcheck\nRootkit Detection\nSystem Auditing"]
    end

    LOGC1 --> AGENTD1
    SYSC1 --> AGENTD1
    ROOTC1 --> AGENTD1

    LOGC2 --> AGENTD2
    SYSC2 --> AGENTD2
    ROOTC2 --> AGENTD2

    AGENTD1 ==>|"AES-256 Encrypted\nTCP 1514"| REMOTED
    AGENTD2 ==>|"AES-256 Encrypted\nTCP 1514"| REMOTED

    EXECD -->|"firewall-drop\nCommand: iptables -I INPUT\n-s ATTACKER_IP -j DROP"| AGENTD1
    EXECD -->|"firewall-drop\nCommand: iptables -I INPUT\n-s ATTACKER_IP -j DROP"| AGENTD2
```

## 3. Network Communication Matrix

```mermaid
flowchart LR
    subgraph sources ["Source"]
        S1["Agent 1\n10.0.2.4"]
        S2["Agent 2\n10.0.2.5"]
        S3["Administrator\nExternal IP"]
        S4["Attacker\nExternal IP"]
    end

    subgraph protocols ["Protocol / Port"]
        P1["TCP 1514\nwazuh-remoted"]
        P2["TCP 1515\nwazuh-authd"]
        P3["TCP 443\nHTTPS"]
        P4["TCP 22\nSSH"]
        P5["TCP 55000\nWazuh API"]
        P6["TCP 80\nHTTP"]
        P7["TCP/UDP\nFlood Traffic"]
    end

    subgraph destinations ["Destination"]
        D1["Manager\n10.0.1.4"]
        D2["Agent 1\n10.0.2.4"]
        D3["Agent 2\n10.0.2.5"]
    end

    S1 --> P1 --> D1
    S2 --> P1
    S1 --> P2 --> D1
    S2 --> P2
    S3 --> P3 --> D1
    S3 --> P4 --> D1
    S3 --> P4 --> D2
    S3 --> P4 --> D3
    S3 --> P5 --> D1
    S4 --> P6 --> D2
    S4 --> P7 --> D2
    S4 --> P7 --> D3
```

## 4. Log Processing Pipeline

```mermaid
flowchart TB
    subgraph collection ["Phase 1: Collection"]
        direction LR
        L1["/var/log/syslog"]
        L2["/var/log/auth.log"]
        L3["/var/log/kern.log"]
        L4["/var/log/nginx/access.log"]
        L5["/var/log/nginx/error.log"]
    end

    subgraph transport ["Phase 2: Transport"]
        AGENTD["wazuh-agentd\nCompression: zlib\nEncryption: AES-256-CBC\nProtocol: Wazuh TCP 1514"]
    end

    subgraph decoding ["Phase 3: Decoding"]
        direction LR
        PREDEC["Pre-Decoding\nExtract: timestamp,\nhostname, program_name"]
        DEC["Decoding\nApply decoders:\n  decoder/syslog\n  decoder/nginx\n  decoder/sshd\n  decoder/kernel"]
    end

    subgraph analysis ["Phase 4: Rule Matching"]
        direction LR
        ATOMIC["Atomic Rules\nSingle-event match\nExample: Rule 5710\nSSH login attempt"]
        COMPOSITE["Composite Rules\nCorrelation across events\nExample: Rule 5712\nBrute-force (8 failures in 120s)"]
        CUSTOM["Custom DDoS Rules\nlocal_rules.xml\nThreshold-based detection\nFrequency and rate analysis"]
    end

    subgraph output ["Phase 5: Output"]
        direction LR
        ALERTS["/var/ossec/logs/alerts/\nalerts.json\nalerts.log"]
        INDEX["Wazuh Indexer\nIndex: wazuh-alerts-4.x-YYYY.MM.DD\nRetention: 90 days"]
        DASH["Wazuh Dashboard\nReal-time visualization\nSecurity Events module"]
        ACTRESP["Active Response\nfirewall-drop\nhost-deny\ndisable-account"]
    end

    L1 & L2 & L3 & L4 & L5 --> AGENTD
    AGENTD --> PREDEC --> DEC
    DEC --> ATOMIC & COMPOSITE & CUSTOM
    ATOMIC & COMPOSITE & CUSTOM --> ALERTS & INDEX
    INDEX --> DASH
    ATOMIC & COMPOSITE & CUSTOM -->|"Level >= 10"| ACTRESP
```

## 5. DDoS Attack Scenario — Execution Flow

```mermaid
sequenceDiagram
    autonumber
    participant ATK as Attacker Machine
    participant NG as Agent 1: Nginx (10.0.2.4)
    participant AG1 as Agent 1: wazuh-agentd
    participant MGR as Wazuh Manager: analysisd
    participant IDX as Wazuh Indexer
    participant DSH as Wazuh Dashboard
    participant AR as Active Response: execd

    Note over ATK,DSH: Phase 1 — Baseline (Normal Traffic ~10 req/s)
    ATK->>NG: GET /index.html (normal)
    NG-->>ATK: 200 OK
    AG1->>MGR: Log event (access.log entry)
    MGR->>IDX: Store (Level 0 — No alert)

    Note over ATK,DSH: Phase 2 — SYN Flood Attack Begins
    ATK->>NG: SYN packet (spoofed src) x 10,000/s
    ATK->>NG: SYN packet (spoofed src) x 10,000/s
    ATK->>NG: SYN packet (spoofed src) x 10,000/s
    NG-->>NG: Connection table saturated
    AG1->>MGR: kern.log: TCP backlog overflow
    AG1->>MGR: syslog: possible SYN flood
    MGR->>MGR: Match Rule 100002 (SYN Flood Detected)

    Note over ATK,DSH: Phase 3 — Detection and Alert
    MGR->>IDX: Store alert (Level 12 — High)
    IDX->>DSH: Index updated
    DSH-->>DSH: Real-time alert displayed

    Note over ATK,DSH: Phase 4 — Active Response
    MGR->>AR: Trigger firewall-drop (Attacker IP)
    AR->>AG1: Execute: iptables -I INPUT -s [ATK_IP] -j DROP
    AG1-->>AG1: Attacker IP blocked
    ATK--xNG: Packets dropped (connection refused)

    Note over ATK,DSH: Phase 5 — Post-Mitigation
    MGR->>IDX: Store response log
    DSH-->>DSH: Attack timeline complete
```

## 6. Logging Density and Distribution Model

```mermaid
graph TB
    subgraph density ["Logging Density Analysis"]
        direction TB
        subgraph normal ["Normal Operation"]
            N1["Agent 1: ~5 events/sec\nAgent 2: ~3 events/sec\nTotal: ~8 events/sec\n~28,800 events/hour"]
        end
        subgraph attack ["During DDoS Attack"]
            A1["Agent 1: ~500+ events/sec\nAgent 2: ~3 events/sec\nTotal: ~503 events/sec\n~1,810,800 events/hour"]
        end
        subgraph delta ["Delta"]
            D1["Increase: ~6,200%\nAgent 1 spike: ~10,000%\nAgent 2: unchanged (baseline)"]
        end
        normal --> delta
        attack --> delta
    end

    subgraph distribution ["Log Distribution Breakdown"]
        direction TB
        subgraph bySource ["Distribution by Source"]
            BS1["syslog: 35%"]
            BS2["auth.log: 15%"]
            BS3["kern.log: 20%"]
            BS4["nginx access.log: 25%"]
            BS5["nginx error.log: 5%"]
        end

        subgraph bySeverity ["Distribution by Severity Level"]
            BV1["Level 0-3 (Info): 60%"]
            BV2["Level 4-7 (Warning): 20%"]
            BV3["Level 8-11 (High): 12%"]
            BV4["Level 12-15 (Critical): 8%"]
        end

        subgraph byAgent ["Distribution by Agent"]
            BA1["Agent 1 (Web Server): 85%\nPrimary DDoS target"]
            BA2["Agent 2 (App Server): 15%\nSecondary / Baseline"]
        end
    end
```

## 7. Wazuh Custom Rules — DDoS Detection Logic

```mermaid
flowchart TB
    subgraph ruleChain ["Custom Rule Chain: local_rules.xml"]
        direction TB

        R1["Rule 100001\nLevel: 10\nDescription: High HTTP request rate detected\nMatch: Frequency > 100 req/min from single IP\nDecoder: nginx-access\nLog Source: /var/log/nginx/access.log"]

        R2["Rule 100002\nLevel: 12\nDescription: Possible SYN Flood detected\nMatch: kernel log contains\n'TCP: request_sock: possible SYN flood'\nDecoder: kernel\nLog Source: /var/log/kern.log"]

        R3["Rule 100003\nLevel: 12\nDescription: Possible UDP Flood detected\nMatch: Frequency > 500 UDP packets/sec\nfrom single source\nDecoder: iptables\nLog Source: /var/log/syslog"]

        R4["Rule 100004\nLevel: 14\nDescription: Confirmed DDoS attack\nCorrelation: Rules 100001 OR 100002\nOR 100003 triggered >= 5 times\nwithin 120 seconds\nAction: Active Response triggered"]
    end

    subgraph response ["Active Response Configuration"]
        direction TB
        AR1["Command: firewall-drop\nExecutable: firewall-drop\nTimeout: 3600 seconds\nScope: local (per agent)"]
        AR2["Execution:\niptables -I INPUT -s SRCIP -j DROP\niptables -I FORWARD -s SRCIP -j DROP"]
    end

    R1 -->|"Frequency escalation"| R4
    R2 -->|"Frequency escalation"| R4
    R3 -->|"Frequency escalation"| R4
    R4 ==>|"Trigger"| AR1
    AR1 --> AR2
```

## 8. Implementation Notes (Deployed Lab — June 2026)

Diagram §7 memakai **rule ID desain** (100001–100004). Implementasi aktual di `config/wazuh/local_rules.xml` memakai **100099–100103** agar tidak bentrok dengan ruleset bawaan dan memenuhi sintaks Wazuh 4.10 (`if_matched_sid`, `if_matched_group`).

| Design ID | Implemented ID | Notes |
|-----------|----------------|-------|
| 100001 | 100100 (+ base 100099) | HTTP rate / nginx |
| 100002 | 100101 | SYN flood → `firewall-drop` |
| 100003 | 100102 (+ base 100109) | UDP flood |
| 100004 | 100103 | Correlation → **SOAR verified** |

**SOAR chain (verified):** HTTP burst from lab workstation → rule **100103** (level 14) → manager `execd` → agent `firewall-drop` → `iptables DROP` source IP.

**Deployed endpoints (example):**

| Host | Public IP | Private IP |
|------|-----------|------------|
| vm-wazuh-manager | 4.193.177.161 | 10.0.1.4 |
| vm-agent-webserver | 20.212.116.217 | 10.0.2.4 |
| vm-agent-appserver | 4.193.174.166 | 10.0.2.5 |

Operational detail: [`README.md`](./README.md), academic report: [`LAPORAN.md`](./LAPORAN.md).
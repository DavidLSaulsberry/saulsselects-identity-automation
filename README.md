# SaulsSelects | Active Directory Identity Lifecycle Automation

## Overview

This project demonstrates the implementation of an enterprise-style Identity and Access Management (IAM) environment for **SaulsSelects**, a simulated e-commerce organization inspired by my personal eBay business.

I built an on-premises Active Directory environment and implemented PowerShell-based automation to manage employee identities throughout the **Joiner, Mover, Leaver (JML)** lifecycle. Instead of manually managing hundreds of accounts, I used CSV-driven workflows to provision identities, change departmental access, validate termination requests, revoke access, and generate audit evidence.

The project also demonstrates how I troubleshoot infrastructure and scripting issues, validate changes before execution, and respond to failures without automatically restoring potentially unauthorized access.

> This is an isolated project environment, not the production infrastructure of my eBay business. All employee roles and termination scenarios are simulated. Public data uses synthetic names and neutral employee identifiers.

## Project Results

| Metric | Result |
|---|---:|
| Employee identities successfully provisioned | 500 |
| Provisioning processing time | 66.76 seconds |
| Reported provisioning completion rate | 100% (500/500) |
| Average provisioning throughput | 7.49 identities/second |
| Existing identities skipped during subsequent preview | 500 |
| Business departments | 10 |
| Custom organizational units | 15 |
| RBAC security groups in the design | 12 |
| PowerShell files in the automation suite | 8 |
| Newly created, never-used accounts flagged for review | 498 |
| Records in the bulk termination test dataset | 108 |
| Successful bulk offboardings | 80 |
| Total successful offboardings across the single, bulk and recovery runs | 83 |
| Simulated failure with verified fail-closed recovery | 1 |
| Consecutive failures before circuit breaker activation | 3 |

Provisioning time is the script-reported processing duration (66.7555661 seconds), not a measured manual-versus-automated time reduction. The 83 successful offboardings are derived from the individual completion, bulk completion count and two successful recovery-test log entries. The supplied screenshots do not include a final independent account-count reconciliation or the complete 108-row validation summary.

---

## Project Objectives

- Deploy a Windows Server Active Directory domain and a Windows 11 domain workstation.
- Design departmental OUs and role-based access assignments.
- Provision 500 employee identities through CSV-driven PowerShell automation.
- Prevent duplicate account creation and unnecessary access assignments.
- Automate employee transfers while removing outdated departmental access.
- Identify inactive or never-used accounts for review.
- Validate bulk HR separation requests before authorized execution.
- Disable and quarantine terminated employee accounts while preserving evidence.
- Test error handling, fail-closed recovery and circuit breaker behavior.
- Generate identity audit and access review reports.
- Document troubleshooting, technical decisions and measured outcomes.

---

## Environment

| Component | Details |
|---|---|
| Organization | SaulsSelects (simulated e-commerce enterprise) |
| Domain | `saulsselects.test` |
| NetBIOS name | `SAULSSELECTS` |
| Domain controller | `SS-DC01` — Windows Server 2022 |
| Employee workstation | `SS-CLIENT01` — Windows 11 Pro |
| Directory and name resolution | Active Directory Domain Services (AD DS), DNS |
| Virtualization | Oracle VirtualBox |
| Virtual network | SaulsSelects-Network (NAT Network) |
| Network subnet | `192.168.50.0/24` |
| Domain controller IPv4 | `192.168.50.10` |
| Workstation IPv4 | `192.168.50.20` |
| Automation | Windows PowerShell 5.1, ActiveDirectory module |
| Input data | CSV files |
| Authorization | Simulated HR tickets and reviewed approval CSVs |
| Audit evidence | CSV reports, JSON snapshots, logs and transcripts |
| Documentation | GitHub |

This project uses on-premises Active Directory and Windows PowerShell. No Visual Studio Code, Microsoft Entra ID synchronization, ServiceNow instance, or actual VPN integration was required for this implementation.

## Identity Architecture

```text
Physical Host — Oracle VirtualBox
                |
        SaulsSelects-Network
         192.168.50.0/24
          /              \
 SS-DC01                 SS-CLIENT01
 Windows Server 2022     Windows 11 Pro
 192.168.50.10           192.168.50.20
 AD DS + DNS             Domain workstation
          \              /
         saulsselects.test
                |
       PowerShell Automation
                |
     +----------+-----------+
     |          |           |
   Joiner      Mover      Leaver
 Provision   Transfer    Revoke
     |          |           |
     +----------+-----------+
                |
       Audit and Access Reports
```

---

# Implementation Steps

## Step 1 — Virtual Machine Installation

I created two virtual machines in Oracle VirtualBox: a Windows Server 2022 domain controller and a Windows 11 Pro employee workstation. The client used 8 GB of RAM, four virtual processors, an 80 GB virtual disk, EFI, TPM 2.0 and Secure Boot.

I selected Windows 11 Pro because it supports traditional Active Directory domain joining. Two virtual machines were sufficient to simulate centralized identity administration and workstation authentication; provisioning 500 directory objects did not require 500 workstations.

![VirtualBox virtual machines and Windows 11 configuration](Screenshots/01-virtual-machine-installation.png)

*Figure 1 — SS-DC01 and SS-CLIENT01 in VirtualBox during installation.*

## Step 2 — Network Configuration and Connectivity Troubleshooting

I connected both VMs to the same NAT Network and configured static IPv4 addresses. The workstation uses the domain controller for DNS so it can resolve Active Directory service records.

| Configuration | SS-DC01 | SS-CLIENT01 |
|---|---|---|
| IPv4 address | 192.168.50.10 | 192.168.50.20 |
| Subnet mask | 255.255.255.0 | 255.255.255.0 |
| Default gateway | 192.168.50.1 | 192.168.50.1 |
| Preferred DNS | 192.168.50.10 | 192.168.50.10 |

### Problem

During initial testing, one adapter received a `169.254.x.x` link-local address. Ping requests returned `General failure` on the server and `Request timed out` on the client.

### Investigation and resolution

Because DHCP was disabled for the lab network, both machines required valid static addresses. I checked the adapter configuration, the shared virtual network, and the IPv4 settings rather than assuming the firewall was the only cause. I configured the static addresses, added a subnet-scoped inbound ICMP rule and restarted the Ethernet adapter.

```powershell
ipconfig /all
Get-NetAdapter
New-NetFirewallRule -DisplayName 'SaulsSelects Lab ICMP' `
    -Protocol ICMPv4 -IcmpType 8 -Direction Inbound `
    -RemoteAddress 192.168.50.0/24 -Action Allow
Restart-NetAdapter -Name 'Ethernet'
ping 192.168.50.10
ping 192.168.50.20
```

### Verification

Both virtual machines subsequently returned successful replies with **0% packet loss** in the captured tests. I kept Windows Firewall enabled and used a targeted ICMP rule instead of disabling host security.

![Successful server and client connectivity tests](Screenshots/02-network-connectivity.png)

*Figure 2 — Successful connectivity after correcting IPv4 settings and restarting the adapter.*

## Step 3 — Active Directory Domain Services Deployment

I installed Active Directory Domain Services, promoted SS-DC01 to a domain controller and configured the `saulsselects.test` forest with DNS.

The domain configuration was verified in Windows PowerShell and Active Directory Users and Computers (ADUC).

```powershell
Import-Module ActiveDirectory
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DistinguishedName
Get-ADDomainController | Select-Object HostName, IPv4Address
```

### Problem and resolution

An initial module-import attempt returned a PowerShell parameter-binding error because `Import-Module` received pipeline input from another command. I separated the module import from the directory queries and reran the commands. This distinguished a command-composition error from a failed Active Directory deployment.

### Verification

```text
DNSRoot:           saulsselects.test
NetBIOSName:       SAULSSELECTS
DistinguishedName: DC=saulsselects,DC=test
Domain Controller: SS-DC01.saulsselects.test
IPv4Address:       192.168.50.10
```

![Active Directory domain and controller verification](Screenshots/03-domain-controller-verification.png)

*Figure 3 — Server Manager, ADUC and successful PowerShell domain verification following the import error.*

## Step 4 — Organizational Unit Design and RBAC

I organized the domain into 10 business departments and five additional OUs for administration, service accounts, contractors, workstations and disabled identities.

```text
saulsselects.test
├── Executive
├── Human Resources
├── Finance
├── IT
├── Cybersecurity
├── Sales
├── Marketing
├── Inventory
├── Shipping
├── Customer Service
├── Contractors
├── Service Accounts
├── Disabled Users
├── Workstations
└── Security Groups
```

![SaulsSelects organizational units](Screenshots/04-organizational-units.png)

*Figure 4 — The 15 custom OUs in Active Directory Users and Computers.*

### Role-Based Access Control

The design maps departments to security groups instead of assigning each employee individual resource permissions.

| Department / access category | Security group |
|---|---|
| Executive | SS-Executive |
| Human Resources | SS-HR |
| Finance | SS-Finance |
| IT | SS-IT |
| Cybersecurity | SS-Cybersecurity |
| Sales | SS-Sales |
| Marketing | SS-Marketing |
| Inventory | SS-Inventory |
| Shipping | SS-Shipping |
| Customer Service | SS-CustomerService |
| Shared resources | SS-FileShare-Users |
| Remote access eligibility | SS-VPN-Users |

I used PowerShell to create the OU and group structure. The following examples illustrate the approach:

```powershell
$Domain = (Get-ADDomain).DistinguishedName
New-ADOrganizationalUnit -Name 'IT' -Path $Domain
New-ADGroup -Name 'SS-IT' -SamAccountName 'SS-IT' `
    -GroupScope Global -GroupCategory Security `
    -Path "OU=Security Groups,$Domain"
```

The intended baseline is one departmental group and one shared-resource group per employee. VPN membership is not assigned by default. Groups model access entitlements; the project does not configure actual business applications, file ACLs, or VPN connectivity.

## Step 5 — PowerShell Automation and Employee Dataset

I used Windows PowerShell to execute and test an eight-file automation suite. I organized input files, reports and audit logs separately so the same scripts could be reused across different HR scenarios.

| File | Responsibility |
|---|---|
| `SS-Common.ps1` | Shared configuration, domain safeguards, ticket validation, account eligibility and logging |
| `New-SSEmployees.ps1` | CSV-driven employee provisioning |
| `Move-SSEmployee.ps1` | Department transfers and access changes |
| `Find-SSStaleAccounts.ps1` | Inactive and never-used account reporting |
| `Offboard-SSUser.ps1` | Individual offboarding and recovery |
| `Invoke-SSBulkValidation.ps1` | Separation-request validation |
| `Invoke-SSBulkOffboarding.ps1` | Approved bulk offboarding and circuit breaker |
| `Get-SSOffboardingStatus.ps1` | Identity governance and group-membership reporting |

The input dataset contains 500 employee identities, initially distributed evenly across 10 departments. Each account has a unique ID, neutral username, UPN and department attribute. The public repository includes synthetic names rather than private connection data.

| Attribute | Example |
|---|---|
| Employee ID | SS-1004 |
| Username / SAM account name | e0004 |
| User Principal Name | e0004@saulsselects.test |
| Department | IT |
| Department group | SS-IT |
| Shared group | SS-FileShare-Users |

The scripts were adapted for this project from the identity automation design referenced below, with AI assistance. My implementation work consisted of configuring the environment, running the workflows, troubleshooting errors, validating outcomes and documenting the results.

## Step 6 — Automated Employee Provisioning (Joiner)

Manually creating hundreds of accounts would be repetitive and prone to inconsistent attributes and access assignments. I used a CSV-driven provisioning workflow to standardize account creation.

### Workflow

```text
Employees.csv
      |
Validate input and check existing identities
      |
Create account in department OU (initially disabled)
      |
Assign role group and shared group
      |
Enable account and verify memberships
      |
Record result in CSV and audit log
```

```powershell
Set-Location C:\SaulsSelects-Lab
.\Scripts\New-SSEmployees.ps1
```

### Results

- Successfully provisioned **500 of 500 identities**.
- Script-reported processing time: **66.7555661 seconds**.
- Average throughput: **7.49 identities per second**.
- Generated a provisioning report and audit log.

### Problem solving: unexpected skipped results

After the initial provisioning run, I executed the script with `-WhatIf` and expected a preview. Instead, it returned `Skipped: 500`.

```powershell
.\Scripts\New-SSEmployees.ps1 -WhatIf
```

I identified that all 500 usernames already existed. The script checks for existing identities before it reaches its preview branch, so the result confirmed duplicate-account prevention rather than a provisioning failure. I preserved the existing accounts and continued with verification rather than deleting and recreating them.

![Provisioning completion and skipped existing identities](Screenshots/05-bulk-provisioning-performance.png)

*Figure 5 — 500 completed identities in 66.76 seconds and a subsequent preview that skipped 500 existing usernames.*

This verifies duplicate detection on a subsequent preview; it does not establish that every possible partially provisioned account can be automatically repaired.

## Step 7 — Workstation Domain Integration and Authentication

I integrated SS-CLIENT01 into the SaulsSelects domain and moved its computer object into the Workstations OU. I used the domain workstation to generate authentication activity for the lifecycle tests.

```powershell
$Computer = Get-ADComputer -Identity SS-CLIENT01
Move-ADObject -Identity $Computer.ObjectGUID `
    -TargetPath 'OU=Workstations,DC=saulsselects,DC=test'
Get-ADUser e0002 -Properties LastLogonDate,lastLogon |
    Select-Object SamAccountName,LastLogonDate,lastLogon
```

I verified that employee `e0002` had a recorded logon date. This active test identity was useful for exercising the recent-authentication safeguard in the separation workflow.

![Workstation administration and recent employee authentication](Screenshots/06-workstation-and-logon-verification.png)

*Figure 6 — Provisioning audit entries, workstation OU move command and recorded authentication for e0002.*

The environment uses one domain controller. In a multi-controller environment, exact last-logon investigation would require collecting nonreplicated logon values from each relevant controller.

## Step 8 — Automated Department Transfer (Mover)

I simulated an employee transfer from IT to Inventory using ticket `SS-0001`. The objective was to prevent privilege creep by removing the original departmental entitlement before granting the new one.

| Attribute | Before | After / intended state |
|---|---|---|
| Username | e0004 | e0004 |
| Department | IT | Inventory |
| OU | IT | Inventory |
| Department group | SS-IT | SS-Inventory |
| Shared group | SS-FileShare-Users | SS-FileShare-Users |
| Primary group | Domain Users | Domain Users |

### Investigation and preview

I checked the existing department and memberships before executing the transfer.

```powershell
Get-ADUser e0004 -Properties Department |
    Select-Object SamAccountName,Department,DistinguishedName
Get-ADPrincipalGroupMembership e0004 | Select-Object Name
```

I initially launched the script without supplying its required parameters. PowerShell prompted for values, and the invalid ticket entered during that prompt was rejected. I corrected the invocation by supplying all three named parameters and previewed the operation first.

```powershell
.\Scripts\Move-SSEmployee.ps1 -Username e0004 `
    -NewDepartment Inventory -Ticket SS-0001 -WhatIf
```

![Mover investigation, rejected ticket and corrected dry run](Screenshots/07-mover-preview-and-ticket-validation.png)

*Figure 7 — Original IT membership, ticket-validation error and successful corrected preview.*

### Execution and verification

```powershell
.\Scripts\Move-SSEmployee.ps1 -Username e0004 `
    -NewDepartment Inventory -Ticket SS-0001
Get-ADPrincipalGroupMembership e0004 | Select-Object Name
```

The subsequent captured group list contained `Domain Users`, `SS-Inventory`, and `SS-FileShare-Users`, with `SS-IT` no longer present. The Reports folder also contained the mover's pre-change JSON evidence. The script includes department and OU verification and disables the account for review if the transfer fails.

## Step 9 — Stale Account Detection and Identity Governance

An account that has never authenticated is not automatically stale or abandoned. I ran read-only reports using both 90-day and 30-day thresholds to distinguish newly provisioned identities from potentially inactive accounts.

```powershell
.\Scripts\Find-SSStaleAccounts.ps1 -Days 90
.\Scripts\Find-SSStaleAccounts.ps1 -Days 30
Get-ChildItem .\Reports\SS_StaleAccounts*.csv
```

### Results and analysis

Both reports identified **498 accounts classified as `New / Never Logged In - Review`**. Because the accounts were newly provisioned, I did not classify them as having been inactive for 30 or 90 days, and the detection script did not disable them.

This separation between discovery and authorization prevents an inactivity indicator from automatically becoming an access-revocation decision.

![Inventory group membership and stale account report](Screenshots/08-mover-results-and-stale-account-review.png)

*Figure 8 — Post-transfer group memberships and two stale-account review reports, each containing 498 review candidates.*

## Step 10 — Individual Employee Offboarding (Leaver)

I simulated an authorized termination request for `e0001` using ticket `SS-0002`. The objective was to revoke direct departmental and shared access, disable the account, preserve evidence and move the object into the Disabled Users OU.

### Preview and execution

```powershell
.\Scripts\Offboard-SSUser.ps1 -Username e0001 `
    -Ticket SS-0002 -WhatIf
Get-ADUser e0001 | Select-Object SamAccountName,Enabled
.\Scripts\Offboard-SSUser.ps1 -Username e0001 -Ticket SS-0002
```

Before changes, the workflow exports account details and direct group membership information. It validates the evidence before performing directory modifications.

### Verification

```powershell
Get-ADUser e0001 -Properties Description |
    Select-Object SamAccountName,Enabled,DistinguishedName,Description
Get-ADPrincipalGroupMembership e0001 | Select-Object Name
```

| Control | Observed result |
|---|---|
| Preview | Account remained enabled |
| Account status after execution | Disabled |
| Organizational placement | Disabled Users OU |
| Direct access groups | SS-Executive and SS-FileShare-Users removed |
| Remaining primary group | Domain Users |
| Ticket reference | SS-0002 |

![Individual offboarding and Active Directory verification](Screenshots/09-single-user-offboarding.png)

*Figure 9 — Individual offboarding preview, successful execution, disabled status, quarantine and remaining group membership. The private display name has been redacted.*

Disabling the AD account prevents new online domain authentication, but existing sessions, offline cached credentials and cloud tokens require separate controls. The supplied screenshots establish directory-side revocation, not an independent failed sign-in test.

## Step 11 — Bulk Separation Request Validation

I used a 108-row simulated HR separation dataset to test how automation handles duplicate requests, invalid identities, missing usernames, an already-disabled account, a protected service account and a recently authenticated identity.

```powershell
Set-Location C:\SaulsSelects-Lab
.\Scripts\Invoke-SSBulkValidation.ps1 `
    -InputFile .\Data\Separations.csv `
    -OutputPath .\Reports\Separations\Run01
```

The validator generates `Candidates.csv` and `Validation-Report.csv`. The workflow deliberately separates technical eligibility from HR authorization. The intended dataset result is 80 ready-for-review records, 27 rejected records and one manual-review record. The full validation summary is not included among the supplied screenshots, so these category counts remain expected rather than independently verified.

### Problem: relative path resolution

While creating the approved list, PowerShell reported that it could not locate `Candidates.csv`. The error referenced:

```text
C:\Users\Administrator\Reports\Separations\Run01\Candidates.csv
```

The lab files were located under `C:\SaulsSelects-Lab`, but the PowerShell session was running from the Administrator profile. I also attempted to enter a directory path as a command, which resulted in `CommandNotFoundException`.

### Investigation and resolution

I identified the working directory mismatch and corrected the execution context before continuing the approval workflow.

```powershell
Set-Location C:\SaulsSelects-Lab
Test-Path .\Reports\Separations\Run01\Candidates.csv
Get-Location
```

For future executions, using `Join-Path`, absolute paths or an explicitly set working directory reduces reliance on the current session's location. I also learned to use `explorer.exe` when opening a folder rather than treating its path as an executable command.

![Relative path error during approval processing](Screenshots/10-relative-path-troubleshooting.png)

*Figure 10 — The CSV import failed because the relative path resolved under the Administrator profile. The later successful bulk run establishes that processing subsequently continued.*

### Approval control

The supplied bulk script requires an employee ID, an explicit `Approved` value, a matching ticket and an approver field. In the simulated workflow, HR approval was represented by a reviewed CSV using ticket `SS-0003`; no real HR platform or ServiceNow ticket was involved.

## Step 12 — Bulk Employee Offboarding

After the approved-list workflow, I executed the bulk offboarding script to process 80 test identities. The bulk script reuses the single-account offboarding workflow instead of implementing separate access-revocation logic for each employee.

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\Separations\Run01\Approved.csv `
    -Ticket SS-0003 -WhatIf
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\Separations\Run01\Approved.csv `
    -Ticket SS-0003
```

The bulk workflow revalidates identity and approval information, checks recent authentication, calls the individual offboarding script, and records each outcome in a CSV report and transcript.

### Results

```text
Completed: 80
Disabled Users OU count: 81
```

I independently checked the Disabled Users OU using PowerShell. The count of 81 included the first individually offboarded identity and the 80 bulk offboardings.

```powershell
Get-ADUser -Filter * `
    -SearchBase 'OU=Disabled Users,DC=saulsselects,DC=test' |
    Measure-Object
```

![80 bulk completions and 81 quarantined identities](Screenshots/11-bulk-offboarding-results.png)

*Figure 11 — 80 successful bulk offboardings and independent verification of 81 accounts in the Disabled Users OU.*

## Step 13 — Error Handling, Fail-Closed Recovery and Circuit Breaker

A bulk automation workflow needs to respond safely to partial failures instead of assuming that every identity operation will succeed. I used a three-employee recovery test and a separate circuit breaker preview to validate these controls.

### Recovery test

The recovery run used `e0101`, `e0102` and `e0103` under ticket `SS-0004`. The `-BreakOn` parameter deliberately triggered a failure during direct group removal for `e0102`.

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\RecoveryTest\Approved.csv `
    -Ticket SS-0004 -BreakOn e0102
```

| Employee | Observed log outcome |
|---|---|
| e0101 | Completed |
| e0102 | Recovery verified; disabled pending review |
| e0103 | Completed |

The recovery routine attempts to restore removed group memberships and original OU placement, verifies the recovered state, and keeps the account disabled pending investigation. The log reported `RECOVERY VERIFIED` for the failed identity.

I used a fail-closed approach because automatically enabling an account after a termination-related failure could restore access that should remain revoked. This is best-effort recovery rather than a fully atomic transaction.

### Circuit breaker test

I created a preview input with three nonexistent identities followed by one valid employee. This tested the behavior when a series of failures indicates a wider processing issue.

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\CircuitBreakerTest.csv `
    -Ticket SS-0005 -WhatIf
Get-ADUser e0104 | Select-Object SamAccountName,Enabled
```

| Identity | Observed result |
|---|---|
| e9001 | Failed — identity not found |
| e9002 | Failed — identity not found |
| e9003 | Failed — identity not found |
| e0104 | Not processed — circuit breaker |

After three consecutive failures, the workflow stopped processing further records. I independently verified that `e0104` remained enabled. This verified circuit breaker behavior in preview mode without making additional destructive changes.

![Verified recovery and circuit breaker preview](Screenshots/12-recovery-and-circuit-breaker.png)

*Figure 12 — Three consecutive lookup failures triggered the circuit breaker; e0104 remained enabled, and the audit log recorded verified recovery for e0102.*

## Step 14 — Identity Governance and Audit Reporting

I generated identity and access review reports to provide visibility into account status, departmental access and offboarding activity.

```powershell
.\Scripts\Get-SSOffboardingStatus.ps1
Get-ChildItem .\Reports\SS_IdentityAudit*.csv
Get-ChildItem .\Reports\SS_AccessReview*.csv
```

| Evidence type | Purpose |
|---|---|
| Provisioning CSV | Records account-processing outcomes |
| Mover JSON | Captures pre-transfer attributes and access |
| Stale account CSV | Identifies identities requiring review |
| Offboarding account/group CSVs | Preserves pre-revocation access evidence |
| Validation CSVs | Separates eligible and rejected requests |
| Bulk execution CSV and transcripts | Records individual processing results |
| Identity audit CSV | Classifies account status and OU placement |
| Access review CSV | Records primary and direct group memberships |
| Identity-Audit.log | Provides timestamped lifecycle operation records |

![Generated reports directory](Screenshots/13-generated-audit-reports.png)

*Figure 13 — Generated provisioning, mover, stale-account, identity audit and access review files.*

Based on the captured successful operations, the expected final reconciliation is 416 enabled identities, 83 successfully offboarded identities and one disabled identity awaiting review. The final audit and access review CSV files are visible in the screenshot, but their contents are not supplied, so these final state totals still require independent confirmation.

---

## Troubleshooting and Problem-Solving Summary

| Problem | Investigation and decision | Result |
|---|---|---|
| APIPA address and failed ping | Checked static IPv4 configuration, common network and adapter state; added targeted ICMP rule | Bidirectional connectivity, 0% packet loss |
| ActiveDirectory module import error | Distinguished pipeline parameter binding from AD DS availability; reran the commands separately | Domain and controller verified |
| 500 identities skipped in preview | Recognized existing usernames after successful initial provisioning; preserved valid accounts | Duplicate prevention demonstrated |
| Incorrect mover invocation and ticket | Identified missing parameters, supplied named arguments and ran preview before execution | Valid transfer preview and updated role membership |
| CSV path not found | Inspected the resolved path and corrected PowerShell's working directory | Bulk processing subsequently completed |
| Simulated partial offboarding failure | Preserved evidence, restored removed memberships where possible, verified recovery without re-enabling | One failed identity held disabled for review |
| Three consecutive bulk failures | Tested fail-stop behavior against nonexistent identities | Remaining valid employee not processed and remained enabled |

These scenarios reinforced my approach to IAM troubleshooting: verify the input and environment, isolate the failing component, make the smallest necessary correction, then independently validate the outcome.

## Security and Testing Evidence

| Control | Evidence |
|---|---|
| Duplicate-account prevention | 500 existing accounts skipped in subsequent preview |
| Ticket validation | Invalid mover ticket rejected |
| Dry-run safety | Individual offboarding preview left account enabled |
| RBAC transfer | IT group removed; Inventory and shared group present |
| Stale-account classification | 498 newly created accounts flagged for review, not automatic termination |
| Individual access revocation | Account disabled, quarantined, and direct memberships removed |
| Bulk processing | 80 completed; 81 total quarantined at that checkpoint |
| Recovery | `RECOVERY VERIFIED` logged for one disabled identity |
| Circuit breaker | Preview stopped after three consecutive failures |
| Audit reporting | Identity audit and access review files generated |

Additional planned checks include a full validation category reconciliation, direct service-account state verification, online post-offboarding sign-in testing, final account totals and a repeatable manual provisioning benchmark. These are not marked as passed without supporting evidence.

---

## Repository Structure

```text
saulsselects-identity-automation/
├── Data/
│   ├── Employees.csv              # Synthetic public dataset (500 identities)
│   ├── Separations.csv
│   ├── RecoveryTest.csv
│   └── Benchmark.csv              # Optional five-account benchmark
├── Documentation/
│   └── SS-SOP-IAM-001.md
├── Scripts/
│   ├── SS-Common.ps1
│   ├── New-SSEmployees.ps1
│   ├── Move-SSEmployee.ps1
│   ├── Find-SSStaleAccounts.ps1
│   ├── Offboard-SSUser.ps1
│   ├── Invoke-SSBulkValidation.ps1
│   ├── Invoke-SSBulkOffboarding.ps1
│   └── Get-SSOffboardingStatus.ps1
├── Screenshots/
│   └── 01–13 implementation and troubleshooting screenshots
├── .gitignore
└── README.md
```

Reports and Logs are generated locally and are not included in the public repository. Use only the synthetic dataset for public demonstrations. No private employee names, personal emails, real customer data, or credentials should be committed.

## Skills Demonstrated

- Active Directory administration and AD DS deployment
- Windows Server and DNS configuration
- Virtual networking and connectivity troubleshooting
- Identity and Access Management (IAM)
- Identity Governance and Administration (IGA) concepts
- Joiner, Mover, Leaver (JML) lifecycle automation
- Role-Based Access Control (RBAC) and least privilege
- PowerShell automation and CSV processing
- Bulk user provisioning and deprovisioning
- Duplicate-account detection and input validation
- Access reviews and audit evidence preservation
- Authorization checks, exception handling and fail-closed recovery
- Circuit breaker testing and operational resilience
- Root cause analysis, performance measurement and technical documentation

## Future Improvements

- Integrate Microsoft Entra ID to extend the workflow into hybrid identity.
- Implement stronger HR approval and ITSM integration with ServiceNow.
- Use delegated service identities instead of administrative interactive sessions.
- Replace shared temporary lab credentials with unique secure credential issuance.
- Extend offboarding to cloud session revocation, password reset and direct application entitlements.
- Implement automated mover recovery and a controlled reactivation workflow.
- Add privileged access and separation-of-duties controls.
- Test against a multi-domain-controller environment.
- Repeat manual and automated provisioning benchmarks to quantify a defensible time reduction.
- Expand unit and integration testing and secure audit-log storage.

## References

- [NMG Identity Automation — Diego Mora-Sanchez](https://github.com/diego-morasanchez/nmg-identity-automation): inspiration for stale-account detection, evidence-first offboarding, bulk validation and recovery workflows.
- [Active Directory Project — Avulman](https://github.com/avulman/active-directory-project): inspiration for chronological, screenshot-based implementation documentation.
- [Microsoft Active Directory PowerShell module](https://learn.microsoft.com/en-us/powershell/module/activedirectory/): cmdlet reference.

---

**David Saulsberry**

[LinkedIn](https://www.linkedin.com/in/david-saulsberry/) · [GitHub](https://github.com/DavidLSaulsberry)

# SaulsSelects | Active Directory Identity Lifecycle Automation

## Overview

This project demonstrates the implementation of an enterprise-style Identity and Access Management (IAM) environment for **SaulsSelects**, a simulated e-commerce organization inspired by my personal eBay business.

I built an on-premises Active Directory environment and implemented PowerShell-based automation to manage employee identities throughout the **Joiner, Mover, Leaver (JML)** lifecycle.

Instead of manually managing hundreds of accounts, I used CSV-driven workflows to provision identities, change departmental access, validate termination requests, revoke access, and generate audit evidence.

The project also demonstrates how I troubleshoot infrastructure and scripting issues, validate changes before execution, and respond to failures without automatically restoring potentially unauthorized access.

This environment demonstrates real-world IAM concepts, including:

- Active Directory Domain Services (AD DS)
- Organizational Unit (OU) design
- Role-Based Access Control (RBAC)
- Identity lifecycle management
- Identity Governance and Administration (IGA)
- PowerShell automation
- Bulk user provisioning and deprovisioning
- Least privilege
- Access reviews
- Audit logging
- Error handling and recovery
- Circuit breaker controls

This project simulates responsibilities commonly performed by IAM Analysts, Identity Engineers, Identity Governance Analysts, and System Administrators.

> SaulsSelects is an isolated project environment, not the production infrastructure of my eBay business. All employee roles and termination scenarios are simulated. Public data uses synthetic names and neutral employee identifiers.

---

# Project Results

| Metric | Result |
|---|---:|
| Employee identities successfully provisioned | 500 |
| Provisioning processing time | 66.76 seconds |
| Reported provisioning completion rate | 100% |
| Average provisioning throughput | 7.49 identities per second |
| Existing identities skipped during subsequent preview | 500 |
| Business departments | 10 |
| Custom Organizational Units | 15 |
| RBAC security groups in the design | 12 |
| PowerShell files | 8 |
| Newly created, never-used accounts identified for review | 498 |
| Bulk termination test records | 108 |
| Successful bulk offboardings | 80 |
| Total successful offboardings across all runs | 83 |
| Verified fail-closed recovery | 1 |
| Consecutive failures before circuit breaker activation | 3 |

The provisioning time represents the script-reported processing duration of 66.7555661 seconds.

The total of 83 successful offboardings was determined from the individual offboarding, 80 successful bulk offboardings, and two successful offboardings during recovery testing.

The manual-versus-automated time reduction, final independent account reconciliation, and complete validation category counts require additional verification.

---

# Project Objectives

- Build a Windows Server Active Directory domain from scratch
- Configure a Windows 11 domain workstation
- Design department-based Organizational Units
- Implement Role-Based Access Control
- Automate provisioning of 500 employee identities
- Prevent duplicate account creation
- Automate employee department transfers
- Prevent privilege creep
- Identify inactive and never-used accounts
- Validate bulk employee termination requests
- Automate individual and bulk employee offboarding
- Preserve account information and access evidence
- Implement fail-closed error recovery
- Implement circuit breaker controls
- Generate identity governance and access review reports
- Troubleshoot identity, network, and PowerShell issues
- Document technical decisions and measurable results

---

# Environment

| Component | Details |
|---|---|
| Organization | SaulsSelects |
| Industry | E-commerce and Retail |
| Domain | saulsselects.test |
| NetBIOS Name | SAULSSELECTS |
| Domain Controller | SS-DC01 |
| Client Workstation | SS-CLIENT01 |
| Server Operating System | Windows Server 2022 |
| Client Operating System | Windows 11 Pro |
| Directory Service | Active Directory Domain Services |
| Name Resolution | DNS |
| Virtualization | Oracle VirtualBox |
| Virtual Network | SaulsSelects-Network |
| Network Type | NAT Network |
| Network Subnet | 192.168.50.0/24 |
| Domain Controller IP | 192.168.50.10 |
| Client IP | 192.168.50.20 |
| Automation | Windows PowerShell 5.1 |
| PowerShell Module | ActiveDirectory |
| Input Data | CSV |
| Authorization | Simulated HR Tickets |
| Audit Evidence | CSV, JSON, Logs, and Transcripts |
| Documentation | GitHub |

This project was implemented using Windows PowerShell and Active Directory administrative tools. No Visual Studio Code, Microsoft Entra ID synchronization, or ServiceNow instance was used.

---

# Identity Infrastructure Architecture

The environment consists of two virtual machines connected through a dedicated VirtualBox NAT Network.

Windows Server 2022 serves as the centralized identity provider, while Windows 11 Pro represents an employee workstation used to test domain authentication.

Architecture:

```text
                  Physical Host
                 Oracle VirtualBox
                        |
              SaulsSelects-Network
                 192.168.50.0/24
                        |
             +----------+----------+
             |                     |
          SS-DC01              SS-CLIENT01
    Windows Server 2022        Windows 11 Pro
       192.168.50.10           192.168.50.20
             |                     |
          AD DS + DNS        Domain Workstation
             |                     |
             +----------+----------+
                        |
                saulsselects.test
                        |
               PowerShell Automation
                        |
          +-------------+-------------+
          |             |             |
        Joiner        Mover         Leaver
     Provisioning    Transfers    Offboarding
          |             |             |
          +-------------+-------------+
                        |
               Identity Governance
                        |
          +-------------+-------------+
          |             |             |
     Access Reviews  Audit Logs   CSV Reports
```

This architecture simulates how organizations centrally manage employee identities, authentication, and access throughout the employee lifecycle.

---

# Business Scenario

SaulsSelects is a simulated growing e-commerce company supporting 500 employees across 10 business departments.

As the organization grows, manually managing employee identities introduces several security and operational challenges.

These challenges include:

- Delays in provisioning new employee accounts
- Inconsistent security group assignments
- Duplicate employee accounts
- Employees retaining access after department transfers
- Former employees retaining active accounts
- Inaccurate bulk termination requests
- Accidental modification of protected accounts
- Insufficient audit documentation
- Failed automation workflows

The objective of this project was to address these challenges by implementing a standardized and automated identity lifecycle management solution.

---

# Implementation Steps

# Step 1 — Virtual Machine Installation

I began by creating two virtual machines using Oracle VirtualBox.

The first virtual machine serves as the organization's domain controller, while the second represents an employee workstation.

## Domain Controller

| Configuration | Details |
|---|---|
| Virtual Machine | SS-DC01 |
| Operating System | Windows Server 2022 |
| Role | Active Directory Domain Controller |
| Services | AD DS and DNS |

## Employee Workstation

| Configuration | Details |
|---|---|
| Virtual Machine | SS-CLIENT01 |
| Operating System | Windows 11 Pro |
| RAM | 8 GB |
| Processors | 4 |
| Virtual Hard Disk | 80 GB |
| TPM | 2.0 |
| EFI | Enabled |
| Secure Boot | Enabled |

Windows 11 Pro was selected because it supports traditional Active Directory domain joining.

Rather than creating hundreds of virtual machines, I used a single workstation to simulate employee authentication. Active Directory can manage hundreds of identities independently of the number of workstations.

![Virtual Machine Installation](Screenshots/01-virtual-machine-installation.png)

**Figure 1:** Windows Server 2022 and Windows 11 Pro virtual machines configured in Oracle VirtualBox.

---

# Step 2 — Network Configuration and Troubleshooting

Both virtual machines were connected to a dedicated NAT Network named `SaulsSelects-Network`.

Static IPv4 addresses were configured to establish consistent communication between the domain controller and employee workstation.

## Network Configuration

| Configuration | SS-DC01 | SS-CLIENT01 |
|---|---|---|
| IPv4 Address | 192.168.50.10 | 192.168.50.20 |
| Subnet Mask | 255.255.255.0 | 255.255.255.0 |
| Default Gateway | 192.168.50.1 | 192.168.50.1 |
| Preferred DNS | 192.168.50.10 | 192.168.50.10 |
| DHCP | Disabled | Disabled |

The client workstation uses the domain controller as its DNS server to locate Active Directory services.

## Problem Encountered

During initial network testing, the virtual machines were unable to communicate.

One network adapter displayed an Automatic Private IP Addressing (APIPA) address within the `169.254.x.x` range.

The following errors occurred:

```text
PING: transmit failed. General failure.
```

```text
Request timed out.
```

## Investigation

I investigated the issue by reviewing:

- IPv4 configuration
- DHCP settings
- VirtualBox network configuration
- Ethernet adapter status
- Windows Firewall configuration
- Network connectivity

I used the following commands to examine the network configuration:

```powershell
ipconfig /all
```

```powershell
Get-NetAdapter
```

The APIPA address indicated that the adapter had not received a usable IP address.

Because DHCP was disabled for the SaulsSelects virtual network, both machines required valid static IPv4 configurations.

## Resolution

I corrected the static IPv4 configurations, verified that both virtual machines were connected to the same NAT Network, and restarted the Ethernet adapter.

```powershell
Restart-NetAdapter -Name "Ethernet"
```

I also configured a targeted Windows Firewall rule to allow inbound ICMP requests from the lab subnet.

```powershell
New-NetFirewallRule `
    -DisplayName "SaulsSelects Lab ICMP" `
    -Protocol ICMPv4 `
    -IcmpType 8 `
    -Direction Inbound `
    -RemoteAddress 192.168.50.0/24 `
    -Action Allow
```

Instead of disabling Windows Firewall completely, I restricted the rule to the network used by the project environment.

## Verification

I tested communication between both virtual machines.

```powershell
ping 192.168.50.10
```

```powershell
ping 192.168.50.20
```

Results:

```text
Packets Sent: 4
Packets Received: 4
Packets Lost: 0
Packet Loss: 0%
```

Both virtual machines successfully communicated after correcting the network configuration.

![Network Connectivity Verification](Screenshots/02-network-connectivity.png)

**Figure 2:** Successful bidirectional network communication with 0% packet loss.

## Skills Demonstrated

- Network troubleshooting
- Static IPv4 configuration
- APIPA troubleshooting
- Firewall administration
- Root cause analysis
- Virtual network configuration

---

# Step 3 — Active Directory Domain Services Deployment

After establishing network connectivity, I installed Active Directory Domain Services on Windows Server 2022.

The server was configured as the first domain controller in the SaulsSelects Active Directory forest.

## Domain Configuration

```text
Domain Name:
saulsselects.test

NetBIOS Name:
SAULSSELECTS

Domain Controller:
SS-DC01

Distinguished Name:
DC=saulsselects,DC=test
```

Active Directory Domain Services provides centralized management of:

- Employee identities
- Authentication
- Security groups
- Organizational Units
- Computer accounts
- Directory attributes

## Verification

I imported the Active Directory PowerShell module and verified the domain configuration.

```powershell
Import-Module ActiveDirectory
```

```powershell
Get-ADDomain |
    Select-Object DNSRoot,NetBIOSName,DistinguishedName
```

```powershell
Get-ADDomainController |
    Select-Object HostName,IPv4Address
```

## Problem Encountered

During the initial verification, PowerShell returned a parameter-binding error while importing the Active Directory module.

```text
ParameterBindingException
```

## Investigation and Resolution

The error occurred because the module import received pipeline input from another command.

I separated the module import from the Active Directory queries and executed the commands again.

This allowed me to distinguish between a PowerShell command-composition issue and a potential Active Directory deployment failure.

## Results

```text
DNSRoot:
saulsselects.test

NetBIOSName:
SAULSSELECTS

DistinguishedName:
DC=saulsselects,DC=test

Domain Controller:
SS-DC01.saulsselects.test

IPv4Address:
192.168.50.10
```

![Active Directory Deployment](Screenshots/03-domain-controller-verification.png)

**Figure 3:** Active Directory Domain Services, DNS, Server Manager, and successful domain verification through PowerShell.

---

# Step 4 — Active Directory Organizational Structure

The Active Directory environment was organized using department-based Organizational Units to improve administration, identity management, and access control.

A total of 15 custom Organizational Units were configured.

```text
saulsselects.test
│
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
│
├── Contractors
├── Service Accounts
├── Disabled Users
├── Workstations
└── Security Groups
```

## Department Distribution

| Department | Initial Employees |
|---|---:|
| Executive | 50 |
| Human Resources | 50 |
| Finance | 50 |
| IT | 50 |
| Cybersecurity | 50 |
| Sales | 50 |
| Marketing | 50 |
| Inventory | 50 |
| Shipping | 50 |
| Customer Service | 50 |
| **Total** | **500** |

The employee dataset was designed to distribute 50 identities into each department before lifecycle changes were performed.

Additional OUs were created for specialized account management.

| Organizational Unit | Purpose |
|---|---|
| Contractors | External worker identities |
| Service Accounts | Non-human application identities |
| Disabled Users | Quarantined employee accounts |
| Workstations | Domain-joined computers |
| Security Groups | Centralized access group management |

The Disabled Users OU allows terminated employee accounts to be retained for investigation and auditing without immediately deleting them.

![Organizational Unit Configuration](Screenshots/04-organizational-units.png)

**Figure 4:** SaulsSelects organizational structure within Active Directory Users and Computers.

---

# Role-Based Access Control (RBAC)

RBAC was implemented using Active Directory security groups.

Rather than assigning permissions individually, employees receive group memberships based on their department and intended business responsibilities.

## Security Groups

| Department or Access Category | Security Group |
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
| Shared Resources | SS-FileShare-Users |
| Remote Access Eligibility | SS-VPN-Users |

## PowerShell Configuration

Organizational Units and security groups were created through PowerShell.

Example:

```powershell
$Domain = (Get-ADDomain).DistinguishedName

New-ADOrganizationalUnit `
    -Name "IT" `
    -Path $Domain
```

```powershell
New-ADGroup `
    -Name "SS-IT" `
    -SamAccountName "SS-IT" `
    -GroupScope Global `
    -GroupCategory Security `
    -Path "OU=Security Groups,$Domain"
```

## Least Privilege

Employees receive the security group associated with their department and the shared file access group.

Example:

```text
Employee: e0004

Department: IT

Group Memberships:

Domain Users
SS-IT
SS-FileShare-Users
```

VPN access is not assigned automatically.

This prevents employees from receiving unnecessary access and follows the principle of least privilege.

The security groups represent simulated access entitlements. Actual VPN services, business applications, and file-level permissions were not configured in this project.

## Benefits of RBAC

- Standardized access assignments
- Improved identity administration
- Reduced access management complexity
- Scalable employee provisioning
- Simplified access revocation
- Reduced privilege creep
- Support for access reviews
- Enforcement of least-privilege principles

---

# Step 5 — PowerShell Automation Configuration

Windows PowerShell was used to execute and test identity lifecycle workflows.

The project directory was organized to separate automation scripts, employee data, documentation, reports, and logs.

```text
C:\SaulsSelects-Lab
│
├── Data
├── Scripts
├── Documentation
├── Evidence
├── Reports
└── Logs
```

## Automation Scripts

Eight PowerShell files support the identity automation workflow.

| Script | Purpose |
|---|---|
| SS-Common.ps1 | Shared configuration, validation, and logging |
| New-SSEmployees.ps1 | Automated employee provisioning |
| Move-SSEmployee.ps1 | Automated department transfers |
| Find-SSStaleAccounts.ps1 | Stale and never-used account identification |
| Offboard-SSUser.ps1 | Individual employee offboarding |
| Invoke-SSBulkValidation.ps1 | Bulk termination request validation |
| Invoke-SSBulkOffboarding.ps1 | Automated bulk employee offboarding |
| Get-SSOffboardingStatus.ps1 | Identity governance and access reporting |

The scripts were adapted for SaulsSelects from the referenced identity automation design with AI assistance. My implementation work consisted of deploying the infrastructure, executing the workflows, troubleshooting issues, validating results, and documenting the implementation.

## Employee Naming Convention

To maintain consistent identity records and prevent username collisions, each employee was assigned a standardized employee ID and username.

```text
Employee IDs:

SS-1001
SS-1002
SS-1003
...
SS-1500
```

```text
Usernames:

e0001
e0002
e0003
...
e0500
```

Example employee identity:

```text
Employee ID:
SS-1004

Username:
e0004

User Principal Name:
e0004@saulsselects.test

Department:
IT

Organizational Unit:
IT

Department Security Group:
SS-IT
```

Each employee account was configured with:

- First name
- Last name
- Display name
- Employee ID
- Username
- User Principal Name
- Department
- Organizational Unit
- Security group membership
- Password settings
- Enabled account status

The public repository contains synthetic employee names and neutral identifiers to protect personal information.

---

# Step 6 — Automated Employee Provisioning (Joiner)

The Joiner stage of identity lifecycle management focuses on creating employee identities and assigning approved access when employees join an organization.

Manually creating 500 employee accounts would be repetitive and introduce opportunities for inconsistent account configuration.

To address this challenge, I used a CSV-driven PowerShell provisioning workflow.

## Provisioning Workflow

```text
HR Employee Dataset
         |
    Employees.csv
         |
 Validate Employee Data
         |
 Check Existing Accounts
         |
 Create Disabled Account
         |
 Assign Department OU
         |
 Assign Security Groups
         |
    Enable Account
         |
 Verify Account Access
         |
 Generate Audit Evidence
```

The automation creates accounts in a disabled state before assigning their intended access.

Once the required security groups have been assigned, the accounts are enabled.

This reduces the risk of employees receiving partially configured access.

## Execute Automated Provisioning

```powershell
Set-Location C:\SaulsSelects-Lab
```

```powershell
.\Scripts\New-SSEmployees.ps1
```

## Provisioning Results

```text
Name          Count
----          -----
Completed       500

Processing seconds: 66.7555661
```

The automation successfully provisioned 500 employee identities.

| Metric | Result |
|---|---:|
| Accounts Processed | 500 |
| Accounts Completed | 500 |
| Reported Completion Rate | 100% |
| Processing Time | 66.76 seconds |
| Average Throughput | 7.49 accounts per second |

The script also generated a CSV provisioning report and recorded timestamped account creation events.

## Problem Encountered — Duplicate Account Prevention

After successfully provisioning the employee identities, I executed the provisioning script using the `-WhatIf` parameter.

```powershell
.\Scripts\New-SSEmployees.ps1 -WhatIf
```

I expected the script to return a preview of the employee accounts.

Instead, the following result appeared:

```text
Name        Count
----        -----
Skipped       500
```

## Investigation

I investigated whether the unexpected result represented a provisioning failure.

The original execution had already reported that all 500 employee accounts were successfully created.

The automation checks for existing usernames before reaching its preview logic.

Because the employee accounts already existed, the script skipped all 500 identities.

## Resolution

Rather than deleting the existing accounts and repeating the provisioning process, I preserved the accounts and continued with identity verification.

This demonstrated duplicate-account prevention and the importance of checking the current directory state before executing automation.

## Verification

```powershell
$Users = @(
    Get-ADUser -Filter * `
        -Properties EmployeeID,Department,MemberOf |
        Where-Object EmployeeID -match '^SS-\d{4}$'
)

$Users.Count
```

Department distribution can also be verified using:

```powershell
$Users |
    Group-Object Department |
    Select-Object Name,Count
```

![Automated Employee Provisioning Results](Screenshots/05-bulk-provisioning-performance.png)

**Figure 5:** Successful provisioning of 500 employee identities in 66.76 seconds and subsequent duplicate-account prevention.

This test verified duplicate detection during a subsequent preview. It does not establish that every partially provisioned account can automatically be repaired.

## Skills Demonstrated

- PowerShell automation
- Bulk user provisioning
- CSV processing
- Identity lifecycle management
- Input validation
- Duplicate-account prevention
- Performance measurement
- Access provisioning

---

# Step 7 — Workstation Domain Integration

The Windows 11 workstation was integrated into the SaulsSelects Active Directory domain.

This allows employees to authenticate using centrally managed Active Directory identities.

## Domain Configuration

```text
Computer Name:
SS-CLIENT01

Domain:
saulsselects.test
```

The workstation's preferred DNS server was configured to use the domain controller.

```text
192.168.50.10
```

## Computer Account Management

After integrating the workstation into the domain, I moved its Active Directory computer object into the Workstations OU.

```powershell
$Computer = Get-ADComputer `
    -Identity SS-CLIENT01
```

```powershell
Move-ADObject `
    -Identity $Computer.ObjectGUID `
    -TargetPath "OU=Workstations,DC=saulsselects,DC=test"
```

This provides a dedicated location for managing company workstations.

## Authentication Testing

Employee authentication activity was generated through the domain workstation.

I verified the authentication activity associated with employee `e0002`.

```powershell
Get-ADUser e0002 `
    -Properties LastLogonDate,lastLogon |
    Select-Object SamAccountName,LastLogonDate,lastLogon
```

The account returned a recorded authentication timestamp.

This employee was later used as a recently authenticated identity in the bulk termination validation workflow.

![Workstation Integration and Authentication Verification](Screenshots/06-workstation-and-logon-verification.png)

**Figure 6:** Provisioning audit logs, workstation OU management, and verified employee authentication activity.

## Technical Consideration

This environment uses a single domain controller.

In a production environment containing multiple domain controllers, determining an exact last-logon timestamp would require collecting the appropriate nonreplicated logon values from the relevant domain controllers.

---

# Step 8 — Automated Employee Department Transfers (Mover)

The Mover stage of identity lifecycle management occurs when employees change roles or departments.

If outdated permissions are not removed, employees may accumulate access that is no longer required.

This security issue is known as privilege creep.

## Employee Transfer Scenario

A simulated Human Resources request was created to transfer employee `e0004` from IT to Inventory.

| Attribute | Details |
|---|---|
| Ticket | SS-0001 |
| Employee ID | SS-1004 |
| Username | e0004 |
| Current Department | IT |
| New Department | Inventory |
| Request Type | Department Transfer |

## Investigation

Before executing the transfer, I reviewed the employee's existing department, Organizational Unit, and security group memberships.

```powershell
Get-ADUser e0004 `
    -Properties Department |
    Select-Object SamAccountName,Department,DistinguishedName
```

```powershell
Get-ADPrincipalGroupMembership e0004 |
    Select-Object Name
```

Existing group memberships:

```text
Domain Users
SS-IT
SS-FileShare-Users
```

## Problem Encountered — Invalid Script Parameters

During my initial attempt to execute the department transfer script, I launched it without providing the required parameters.

PowerShell prompted me to enter the missing information.

The automation rejected the invalid ticket and returned:

```text
Invalid ticket format. Expected SS-0000.
```

## Investigation and Resolution

I identified that the script required the following parameters:

- Username
- New Department
- Ticket

I corrected the script invocation by supplying all three named parameters.

Before modifying the account, I executed a dry run.

```powershell
.\Scripts\Move-SSEmployee.ps1 `
    -Username e0004 `
    -NewDepartment Inventory `
    -Ticket SS-0001 `
    -WhatIf
```

The preview displayed the intended access changes.

```text
PREVIEW: e0004

Remove SS-IT

Add SS-Inventory

Move to:
OU=Inventory,DC=saulsselects,DC=test
```

This verified that the automation was targeting the correct employee and departmental access assignments.

![Employee Transfer Validation and Preview](Screenshots/07-mover-preview-and-ticket-validation.png)

**Figure 7:** Investigation of existing access, rejection of an invalid authorization ticket, and successful transfer preview.

## Execute Employee Transfer

```powershell
.\Scripts\Move-SSEmployee.ps1 `
    -Username e0004 `
    -NewDepartment Inventory `
    -Ticket SS-0001
```

The automation is designed to perform the following actions:

- Preserve existing employee information
- Remove the original department security group
- Assign the new department security group
- Update the Department attribute
- Move the account into the destination OU
- Preserve shared access
- Record the operation in the audit log

## Verification

```powershell
Get-ADPrincipalGroupMembership e0004 |
    Select-Object Name
```

Observed group memberships:

```text
Domain Users
SS-Inventory
SS-FileShare-Users
```

## Before and After

| Attribute | Before | After / Intended State |
|---|---|---|
| Department | IT | Inventory |
| Organizational Unit | IT | Inventory |
| Department Group | SS-IT | SS-Inventory |
| Shared Access | SS-FileShare-Users | SS-FileShare-Users |
| Account Status | Enabled | Enabled |

The captured group membership output confirmed that the previous IT access was removed and the new Inventory group was assigned.

A JSON evidence file containing pre-change employee information was also generated.

## Security Impact

This workflow demonstrates how automated employee transfers can prevent privilege creep by removing access that is no longer required.

The script also includes post-change verification and attempts to disable a partially transferred account if the operation fails.

---

# Step 9 — Stale Account Detection and Identity Governance

Inactive employee accounts can introduce security risks when identities remain enabled despite no longer requiring access.

However, accounts that have never authenticated should not automatically be classified as terminated or abandoned.

To address this issue, I implemented a read-only identity governance reporting workflow.

## Detection Workflow

```text
Active Directory Users
         |
Retrieve Authentication Data
         |
Evaluate Account Creation Date
         |
Compare Inactivity Threshold
         |
Classify Review Candidates
         |
Generate CSV Report
```

## Execute Stale Account Detection

I first ran the script using a 90-day inactivity threshold.

```powershell
.\Scripts\Find-SSStaleAccounts.ps1 -Days 90
```

I then tested a 30-day threshold.

```powershell
.\Scripts\Find-SSStaleAccounts.ps1 -Days 30
```

## Results

Both reports identified:

```text
Name                              Count
----                              -----
New / Never Logged In - Review      498
```

Total review candidates:

```text
498
```

## Analysis

The 498 employee accounts were recently provisioned and had not yet generated authentication activity.

Because the identities were newly created, it would be inaccurate to claim that they had been inactive for 30 or 90 days.

Instead, the automation classified them as newly created, never-used accounts requiring review.

## Security Decision

I separated account discovery from automatic access revocation.

The identification of an inactive or never-used account should initiate investigation rather than automatically disable the account.

Potential explanations include:

- Recently hired employees
- Employees on leave
- Delayed onboarding
- Inactive contractors
- Unused accounts
- Employees who have left the organization

Additional authorization is required before determining whether access should be revoked.

## Review Generated Reports

```powershell
Get-ChildItem .\Reports\SS_StaleAccounts*.csv
```

The script generated separate timestamped CSV reports.

![Employee Transfer Results and Stale Account Detection](Screenshots/08-mover-results-and-stale-account-review.png)

**Figure 8:** Verified Inventory group membership and two stale-account reports identifying 498 newly created accounts for review.

## Skills Demonstrated

- Identity Governance and Administration
- Account activity analysis
- Stale account detection
- Access reviews
- Risk-based decision-making
- Audit reporting

---

# Step 10 — Individual Employee Offboarding (Leaver)

The Leaver stage of identity lifecycle management focuses on removing access when an employee leaves an organization.

Leaving former employee accounts enabled creates unnecessary security risks.

I implemented an offboarding workflow that preserves evidence before disabling accounts and removing access.

## Employee Termination Scenario

| Attribute | Details |
|---|---|
| Ticket | SS-0002 |
| Employee ID | SS-1001 |
| Username | e0001 |
| Department | Executive |
| Request | Employee Offboarding |
| Authorization | Simulated Human Resources |

## Offboarding Workflow

```text
Authorized HR Request
         |
Validate Ticket
         |
Validate Employee Identity
         |
Check Account Eligibility
         |
Export Existing Account Information
         |
Export Group Memberships
         |
Verify Audit Evidence
         |
Disable Account
         |
Remove Direct Group Memberships
         |
Move to Disabled Users OU
         |
Verify Final Account State
         |
Generate Audit Log
```

## Review Existing Access

```powershell
Get-ADPrincipalGroupMembership e0001 |
    Select-Object Name
```

Before offboarding:

```text
Domain Users
SS-Executive
SS-FileShare-Users
```

## Perform a Dry Run

```powershell
.\Scripts\Offboard-SSUser.ps1 `
    -Username e0001 `
    -Ticket SS-0002 `
    -WhatIf
```

The preview displayed the intended account changes.

```text
PREVIEW: e0001

Disable Account

Remove 2 Direct Groups

Quarantine Account

Ticket: SS-0002
```

I verified that the account remained enabled after the preview.

```powershell
Get-ADUser e0001 |
    Select-Object SamAccountName,Enabled
```

```text
SamAccountName    Enabled
--------------    -------
e0001             True
```

## Execute Employee Offboarding

```powershell
.\Scripts\Offboard-SSUser.ps1 `
    -Username e0001 `
    -Ticket SS-0002
```

## Verify Account Status

```powershell
Get-ADUser e0001 `
    -Properties Description |
    Select-Object SamAccountName,Enabled,
    DistinguishedName,Description
```

Observed result:

```text
Username:
e0001

Enabled:
False

DistinguishedName:
CN=e0001,OU=Disabled Users,DC=saulsselects,DC=test

Ticket:
SS-0002
```

## Verify Access Revocation

```powershell
Get-ADPrincipalGroupMembership e0001 |
    Select-Object Name
```

Remaining group membership:

```text
Domain Users
```

## Before and After

| Security Control | Before | After |
|---|---|---|
| Account Status | Enabled | Disabled |
| Organizational Unit | Executive | Disabled Users |
| SS-Executive | Assigned | Removed |
| SS-FileShare-Users | Assigned | Removed |
| Domain Users | Assigned | Retained |
| Audit Evidence | Existing Access | Preserved |
| Authorization Ticket | Pending | SS-0002 Recorded |

![Individual Employee Offboarding](Screenshots/09-single-user-offboarding.png)

**Figure 9:** Successful employee offboarding, account disablement, group membership removal, and quarantine in Active Directory.

The employee's private display name has been redacted from the public screenshot.

## Security Considerations

Disabling an Active Directory account prevents new online domain authentication.

However, additional controls may be required to revoke:

- Existing authentication sessions
- Cached offline credentials
- Cloud application tokens
- VPN connections
- Direct application permissions

The captured evidence verifies directory-side access revocation. An independent failed sign-in test is not included in the supplied screenshots.

---

# Step 11 — Bulk Employee Termination Validation

Enterprise organizations may need to process multiple employee termination requests simultaneously.

Processing inaccurate HR records without validation could result in unauthorized account changes or disruption to business operations.

To address this challenge, I implemented a bulk employee separation validation workflow.

## Separation Dataset

The simulated Human Resources dataset contains 108 termination records.

| Request Category | Records |
|---|---:|
| Eligible Employee Requests | 80 |
| Duplicate Requests | 10 |
| Nonexistent Employee Accounts | 5 |
| Invalid Usernames | 5 |
| Missing Usernames | 5 |
| Previously Disabled Employee | 1 |
| Service Account | 1 |
| Recently Authenticated Employee | 1 |
| **Total** | **108** |

The inaccurate records were intentionally included to test security controls and input validation.

## Bulk Validation Workflow

```text
Separations.csv
       |
Validate Username
       |
Validate Employee Identity
       |
Detect Duplicate Requests
       |
Check Account Status
       |
Check Service Account Indicators
       |
Check Authentication Activity
       |
Classify Request
       |
+------+------+------+
|             |      |
Ready       Review  Rejected
|             |      |
+------+------+------+
       |
Generate Validation Report
       |
Human Authorization
       |
Approved.csv
```

## Execute Validation

```powershell
Set-Location C:\SaulsSelects-Lab
```

```powershell
.\Scripts\Invoke-SSBulkValidation.ps1 `
    -InputFile .\Data\Separations.csv `
    -OutputPath .\Reports\Separations\Run01
```

The script generates:

```text
Candidates.csv

Validation-Report.csv
```

## Expected Validation Distribution

| Validation Status | Records |
|---|---:|
| Ready for Review | 80 |
| Rejected | 27 |
| Manual Review | 1 |
| Total | 108 |

These counts represent the intended test dataset results. The complete validation summary was not included in the captured screenshots, so the category totals require independent verification.

The subsequent bulk execution confirmed that 80 employee identities were successfully offboarded.

## Authorization Controls

Technical validation does not automatically authorize employee termination.

The approved separation workflow requires:

- Employee username
- Employee ID
- Explicit approval
- Matching authorization ticket
- Approver information

Human Resources authorization was simulated using a reviewed CSV file.

No actual HR system or ServiceNow platform was connected.

---

# Problem Encountered — PowerShell File Path Resolution

During the bulk approval process, PowerShell returned an error indicating that `Candidates.csv` could not be located.

```text
Import-Csv:
Could not find a part of the path.
```

The error referenced the following directory:

```text
C:\Users\Administrator\Reports\Separations\Run01\Candidates.csv
```

However, the actual project files were located under:

```text
C:\SaulsSelects-Lab\Reports\Separations\Run01
```

I also attempted to enter a directory path directly into PowerShell, which resulted in:

```text
CommandNotFoundException
```

## Investigation

I reviewed the error message and identified that the current PowerShell working directory was:

```text
C:\Users\Administrator
```

Because the script used relative paths, PowerShell attempted to locate the CSV inside the Administrator profile rather than the SaulsSelects project directory.

The issue was related to the execution context, not the Active Directory infrastructure.

## Resolution

I corrected the PowerShell working directory.

```powershell
Set-Location C:\SaulsSelects-Lab
```

I then checked the required file.

```powershell
Test-Path .\Reports\Separations\Run01\Candidates.csv
```

The current directory can also be verified using:

```powershell
Get-Location
```

To open a directory in File Explorer, the following command can be used:

```powershell
explorer.exe C:\SaulsSelects-Lab\Reports\Separations\Run01
```

After correcting the execution context, I continued with the approval and bulk offboarding workflow.

![PowerShell Relative Path Troubleshooting](Screenshots/10-relative-path-troubleshooting.png)

**Figure 10:** Troubleshooting the CSV import failure caused by an incorrect PowerShell working directory.

## Lessons Learned

- Verify the current working directory before executing scripts.
- Understand the difference between relative and absolute paths.
- Use `Test-Path` to verify required files.
- Review error messages to identify where PowerShell is searching.
- Use `Join-Path` or absolute paths when appropriate.
- Correct the failing component instead of rebuilding the entire environment.

---

# Step 12 — Automated Bulk Employee Offboarding

After the separation approval workflow, I executed automated offboarding against 80 employee identities.

The bulk automation reuses the individual employee offboarding script instead of duplicating the access revocation logic.

This improves maintainability and consistency across individual and bulk identity operations.

## Bulk Offboarding Architecture

```text
Approved.csv
      |
Validate Employee Identity
      |
Validate Authorization
      |
Check Current Account State
      |
Execute Individual Offboarding Script
      |
Verify Account Changes
      |
Record Processing Result
      |
Continue to Next Employee
```

## Perform Bulk Preview

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\Separations\Run01\Approved.csv `
    -Ticket SS-0003 `
    -WhatIf
```

## Execute Bulk Offboarding

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\Separations\Run01\Approved.csv `
    -Ticket SS-0003
```

The automation performs the individual offboarding workflow for each authorized employee.

The workflow includes:

- Identity validation
- Authorization verification
- Authentication activity checks
- Account evidence preservation
- Account disablement
- Security group removal
- Account quarantine
- Final account verification
- Audit logging

## Results

```text
Name          Count
----          -----
Completed        80
```

All 80 submitted bulk offboarding operations were reported as completed.

## Independent Verification

To verify that the employee accounts were moved into the Disabled Users OU, I executed:

```powershell
Get-ADUser -Filter * `
    -SearchBase "OU=Disabled Users,DC=saulsselects,DC=test" |
    Measure-Object
```

Observed result:

```text
Count : 81
```

The 81 accounts consisted of:

| Offboarding Workflow | Accounts |
|---|---:|
| Individual Offboarding | 1 |
| Bulk Offboarding | 80 |
| Total Quarantined Accounts | 81 |

![Bulk Employee Offboarding Results](Screenshots/11-bulk-offboarding-results.png)

**Figure 11:** Successful bulk offboarding of 80 employee identities and independent verification of 81 quarantined accounts.

## Business Impact

The automation demonstrates how an IAM team can process multiple authorized separation requests through a consistent workflow rather than manually disabling accounts and removing permissions individually.

---

# Step 13 — Error Handling and Fail-Closed Recovery

Identity automation must account for unexpected failures.

For example, an employee account may be disabled successfully, but an error could occur while removing its group memberships.

Without appropriate error handling, the account could remain in an inconsistent state.

To test operational resilience, I simulated a failure during an employee offboarding workflow.

## Recovery Test Scenario

| Username | Employee ID |
|---|---|
| e0101 | SS-1101 |
| e0102 | SS-1102 |
| e0103 | SS-1103 |

Authorization ticket:

```text
SS-0004
```

The automation was configured to intentionally fail while processing employee `e0102`.

## Execute Recovery Test

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\RecoveryTest\Approved.csv `
    -Ticket SS-0004 `
    -BreakOn e0102
```

## Failure Scenario

```text
Employee Account Disabled
          |
Group Membership Removed
          |
Simulated Failure Occurs
          |
Exception Handling Triggered
          |
Attempt to Restore Removed Access
          |
Verify Recovery State
          |
Account Remains Disabled
          |
Manual Investigation Required
```

## Recovery Results

| Employee | Observed Result |
|---|---|
| e0101 | Completed |
| e0102 | Recovery Verified — Disabled Pending Review |
| e0103 | Completed |

The audit log recorded the following result:

```text
RECOVERY VERIFIED | e0102 | Disabled pending review | SS-0004
```

## Security Decision — Fail Closed

Rather than automatically re-enabling an employee account following a failed offboarding operation, the workflow keeps the account disabled pending investigation.

Automatically restoring authentication could unintentionally allow a terminated employee to regain access.

The recovery workflow attempts to:

- Restore removed group memberships
- Restore original organizational placement where necessary
- Verify the recovered state
- Preserve the disabled account status
- Document the failure
- Require additional investigation

This is a best-effort recovery mechanism rather than a fully atomic transaction.

---

# Circuit Breaker Implementation

A circuit breaker prevents an automation workflow from continuing when repeated failures indicate a potentially larger operational issue.

The bulk offboarding automation was configured to stop after three consecutive failures.

## Circuit Breaker Test

I created a test dataset containing three nonexistent employee accounts followed by one valid employee.

| Username | Account State |
|---|---|
| e9001 | Nonexistent |
| e9002 | Nonexistent |
| e9003 | Nonexistent |
| e0104 | Existing Enabled Employee |

## Execute Circuit Breaker Preview

```powershell
.\Scripts\Invoke-SSBulkOffboarding.ps1 `
    -ApprovedList .\Reports\CircuitBreakerTest.csv `
    -Ticket SS-0005 `
    -WhatIf
```

## Observed Results

```text
e9001 | Failed | Cannot find an object with identity

e9002 | Failed | Cannot find an object with identity

e9003 | Failed | Cannot find an object with identity

WARNING: Circuit breaker: 3 consecutive failures;
remaining rows will not be processed.

e0104 | Not processed | Circuit breaker
```

The automation stopped after identifying three consecutive failures.

## Verification

I independently verified that the remaining employee account had not been modified.

```powershell
Get-ADUser e0104 |
    Select-Object SamAccountName,Enabled
```

Observed result:

```text
SamAccountName    Enabled
--------------    -------
e0104             True
```

![Error Recovery and Circuit Breaker Verification](Screenshots/12-recovery-and-circuit-breaker.png)

**Figure 12:** Verified fail-closed recovery, three consecutive account lookup failures, circuit breaker activation, and confirmation that the remaining employee was not processed.

## Skills Demonstrated

- PowerShell exception handling
- Failure simulation
- Fail-closed security
- Operational resilience
- Circuit breaker testing
- Root cause analysis
- Account recovery
- Audit logging
- Change verification

The circuit breaker was verified using preview mode without making additional directory changes.

---

# Step 14 — Identity Governance and Audit Reporting

Identity governance provides visibility into the current state of employee identities and their assigned access.

To support auditing and access reviews, I implemented an automated identity status reporting workflow.

## Execute Identity Status Report

```powershell
.\Scripts\Get-SSOffboardingStatus.ps1
```

The automation generates reports containing information such as:

- Employee identity
- Department
- Account status
- Authentication activity
- Organizational Unit
- Security group membership
- Offboarding status
- Authorization information

## Generated Reports

| Report | Purpose |
|---|---|
| Provisioning CSV | Documents employee account creation |
| Mover JSON | Preserves pre-transfer account information |
| Stale Account CSV | Identifies identities requiring review |
| Offboarding CSV | Preserves account information and group memberships |
| Validation CSV | Classifies separation requests |
| Bulk Execution CSV | Documents bulk processing results |
| Identity Audit CSV | Provides account status and directory placement |
| Access Review CSV | Documents primary and direct group memberships |
| Identity-Audit.log | Records timestamped identity operations |
| Transcripts | Preserves execution details |

## Review Identity Reports

```powershell
Get-ChildItem .\Reports\SS_IdentityAudit*.csv
```

```powershell
Get-ChildItem .\Reports\SS_AccessReview*.csv
```

The generated reports provide evidence supporting identity governance, access reviews, and security investigations.

![Generated Identity Governance Reports](Screenshots/13-generated-audit-reports.png)

**Figure 13:** Generated provisioning reports, employee transfer evidence, stale account reports, identity audit reports, and access review documentation.

## Expected Final Identity Reconciliation

Based on the captured successful identity operations, the expected final employee distribution is:

| Account Status | Expected Count |
|---|---:|
| Enabled Employee Accounts | 416 |
| Successfully Offboarded Accounts | 83 |
| Disabled Pending Investigation | 1 |
| Total Employee Identities | 500 |

The 83 successful offboardings consist of:

```text
Individual Offboarding: 1

Bulk Offboarding: 80

Recovery Test Completions: 2

Total Successful Offboardings: 83
```

The final identity audit and access review reports were generated successfully.

However, the contents of the final CSV files were not provided with the captured screenshots. The expected final account distribution requires independent reconciliation.

---

# Identity Lifecycle Management Summary

The project demonstrates the three primary stages of employee identity lifecycle management.

## Joiner

When a new employee joins SaulsSelects:

```text
HR Request
     |
Create Employee Account
     |
Assign Department
     |
Assign Role-Based Access
     |
Enable Account
     |
Record Provisioning
```

## Mover

When an employee changes departments:

```text
Authorized Transfer Request
     |
Review Existing Access
     |
Remove Previous Department Access
     |
Assign New Department Access
     |
Update Directory Attributes
     |
Record Access Changes
```

## Leaver

When an employee leaves SaulsSelects:

```text
Authorized Termination Request
     |
Preserve Audit Evidence
     |
Disable Account
     |
Remove Direct Group Access
     |
Move to Disabled Users OU
     |
Verify Offboarding
     |
Record Results
```

These automated workflows support consistent employee access management throughout the identity lifecycle.

---

# Troubleshooting and Problem-Solving Summary

Throughout this project, I encountered several infrastructure, automation, and identity management challenges.

Rather than restarting the environment whenever an issue occurred, I reviewed error messages, isolated the failing component, implemented targeted corrections, and verified the results.

| Problem | Investigation and Resolution | Result |
|---|---|---|
| APIPA address | Investigated DHCP and static IPv4 configuration | Corrected network configuration |
| Failed network communication | Reviewed network adapters, firewall rules, and virtual network settings | 0% packet loss |
| Active Directory module import error | Identified incorrect PowerShell pipeline usage | Successfully verified domain |
| 500 accounts skipped | Identified that the employee accounts already existed | Verified duplicate prevention |
| Invalid mover parameters | Corrected script invocation and authorization ticket | Successful transfer preview |
| CSV file not found | Identified incorrect PowerShell working directory | Continued bulk processing |
| Simulated offboarding failure | Tested exception handling and recovery logic | Account remained disabled pending review |
| Repeated bulk processing failures | Tested circuit breaker behavior | Remaining employee protected |

## My Troubleshooting Approach

```text
Identify the Problem
         |
Review Error Messages
         |
Investigate the Root Cause
         |
Determine the Appropriate Correction
         |
Implement a Targeted Solution
         |
Verify the Outcome
         |
Document the Results
```

This approach allowed me to resolve issues while preserving previously completed infrastructure and identity configurations.

---

# Security Controls Implemented

| Security Control | Purpose |
|---|---|
| Role-Based Access Control | Standardizes departmental access |
| Least Privilege | Limits unnecessary access assignments |
| Duplicate Detection | Prevents duplicate account creation |
| Ticket Validation | Rejects incorrectly formatted requests |
| Employee ID Validation | Verifies expected identity records |
| Domain Validation | Restricts automation to the intended domain |
| Dry-Run Preview | Previews changes before execution |
| Service Account Eligibility Checks | Protects non-human identities |
| Bulk Input Validation | Rejects inaccurate separation records |
| Human Authorization | Separates validation from approval |
| Audit Evidence Preservation | Records access before revocation |
| Account Quarantine | Retains disabled accounts for review |
| Fail-Closed Recovery | Prevents automatic restoration of sign-in |
| Circuit Breaker | Stops processing after repeated failures |
| Access Reporting | Supports identity governance |

---

# Security Testing Results

| Test | Observed Result |
|---|---|
| Network Connectivity | Successful |
| Active Directory Domain Verification | Successful |
| Organizational Unit Configuration | Successful |
| Employee Provisioning | 500 Completed |
| Duplicate Account Prevention | 500 Skipped During Preview |
| Workstation Directory Integration | Computer Object Located and Managed |
| Employee Authentication Activity | Verified |
| Invalid Mover Ticket | Rejected |
| Employee Transfer Preview | Successful |
| Department Group Transfer | Verified |
| Stale Account Reporting | 498 Review Candidates |
| Individual Offboarding Preview | Account Remained Enabled |
| Individual Account Disablement | Verified |
| Individual Group Membership Removal | Verified |
| Individual Account Quarantine | Verified |
| Bulk Employee Offboarding | 80 Completed |
| Disabled Users OU Verification | 81 Accounts at Bulk Checkpoint |
| Simulated Failure Recovery | Verified |
| Circuit Breaker Preview | Activated After 3 Failures |
| Remaining Account Protection | Verified |
| Identity Audit Report Generation | Successful |
| Access Review Report Generation | Successful |

Additional planned validation includes:

- Full bulk validation category reconciliation
- Independent service account status verification
- Post-offboarding online authentication testing
- Final employee account reconciliation
- Manual-versus-automated provisioning benchmarking

Tests are not marked as passed without supporting evidence.

---

# Repository Structure

```text
saulsselects-identity-automation
│
├── Data
│   ├── Employees.csv
│   ├── Separations.csv
│   ├── RecoveryTest.csv
│   └── Benchmark.csv
│
├── Documentation
│   └── SS-SOP-IAM-001.md
│
├── Scripts
│   ├── SS-Common.ps1
│   ├── New-SSEmployees.ps1
│   ├── Move-SSEmployee.ps1
│   ├── Find-SSStaleAccounts.ps1
│   ├── Offboard-SSUser.ps1
│   ├── Invoke-SSBulkValidation.ps1
│   ├── Invoke-SSBulkOffboarding.ps1
│   └── Get-SSOffboardingStatus.ps1
│
├── Screenshots
│   ├── 01-virtual-machine-installation.png
│   ├── 02-network-connectivity.png
│   ├── 03-domain-controller-verification.png
│   ├── 04-organizational-units.png
│   ├── 05-bulk-provisioning-performance.png
│   ├── 06-workstation-and-logon-verification.png
│   ├── 07-mover-preview-and-ticket-validation.png
│   ├── 08-mover-results-and-stale-account-review.png
│   ├── 09-single-user-offboarding.png
│   ├── 10-relative-path-troubleshooting.png
│   ├── 11-bulk-offboarding-results.png
│   ├── 12-recovery-and-circuit-breaker.png
│   └── 13-generated-audit-reports.png
│
├── .gitignore
└── README.md
```

Reports and logs are generated locally when the PowerShell scripts are executed.

The public repository uses synthetic employee information and does not include private identity records, credentials, or unsanitized audit logs.

---

# Skills Demonstrated

- Identity and Access Management (IAM)
- Identity Governance and Administration (IGA)
- Active Directory Administration
- Active Directory Domain Services (AD DS)
- Windows Server 2022
- Windows 11 Administration
- DNS Configuration
- Network Troubleshooting
- Virtualization
- PowerShell Automation
- Joiner, Mover, Leaver (JML)
- Identity Lifecycle Management
- Role-Based Access Control (RBAC)
- Least Privilege
- Automated User Provisioning
- Automated User Deprovisioning
- Bulk Identity Management
- Employee Transfer Automation
- Security Group Management
- Organizational Unit Management
- Stale Account Detection
- Access Reviews
- Privilege Creep Prevention
- Account Quarantine
- CSV Data Processing
- Input Validation
- Authorization Controls
- Audit Logging
- Exception Handling
- Fail-Closed Recovery
- Circuit Breaker Testing
- Operational Resilience
- Performance Measurement
- Root Cause Analysis
- Technical Documentation

---

# Lessons Learned

This project strengthened my understanding of how identity management extends beyond creating employee accounts and assigning security groups.

Enterprise identity management requires consistent processes for validating requests, enforcing least privilege, preserving audit evidence, managing access changes, and responding safely to automation failures.

One of the most important lessons was the distinction between identifying an account that requires investigation and having authorization to modify that account.

For example, the stale account detection workflow identified 498 newly created accounts that had never authenticated. Automatically disabling those accounts would have created unnecessary disruption without establishing that their access was no longer required.

I also learned the importance of independently verifying automation results rather than relying exclusively on successful script output.

By verifying account status, security group memberships, Organizational Unit placement, and directory object counts, I was able to establish evidence that the intended identity operations were completed.

Finally, implementing fail-closed recovery and circuit breaker controls demonstrated the importance of designing identity automation around unexpected failures rather than assuming that every operation will succeed.

---

# Future Improvements

Future enhancements for the SaulsSelects environment include:

## Hybrid Identity

- Microsoft Entra ID integration
- Microsoft Entra Connect synchronization
- Hybrid identity lifecycle management
- Conditional Access policies
- Multi-Factor Authentication
- Passwordless authentication

## Identity Governance

- Microsoft Entra ID Governance
- SailPoint integration
- Automated access certifications
- Entitlement management
- Separation of Duties (SoD)
- Recurring access reviews

## Privileged Access Management

- CyberArk integration
- Privileged account discovery
- Privileged credential management
- Just-in-Time privileged access

## IT Service Management

- ServiceNow integration
- Automated employee onboarding requests
- Approval workflow integration
- Automated ticket updates
- Identity-related incident management

## Automation and Security

- Delegated automation service accounts
- Unique initial employee credentials
- Automated password resets during offboarding
- Cloud session revocation
- Automated mover recovery
- Controlled account reactivation
- Multi-domain-controller testing
- Secure centralized audit storage
- Additional PowerShell integration tests
- Group Policy security hardening
- Manual versus automated provisioning benchmarks

---

**David Saulsberry**

[LinkedIn](https://www.linkedin.com/in/david-saulsberry/) · [GitHub](https://github.com/DavidLSaulsberry)

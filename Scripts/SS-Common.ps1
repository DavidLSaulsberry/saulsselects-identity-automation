Import-Module ActiveDirectory -ErrorAction Stop
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$AD = Get-ADDomain
if ($AD.DNSRoot -ne 'saulsselects.test') { throw 'Wrong domain. Use only the isolated SaulsSelects domain.' }
$Domain = $AD.DistinguishedName
$DNSRoot = $AD.DNSRoot
$Server = $AD.PDCEmulator
$PSDefaultParameterValues['*-AD*:Server'] = $Server
$DisabledOU = "OU=Disabled Users,$Domain"
$GroupOU = "OU=Security Groups,$Domain"
$DepartmentGroups = [ordered]@{
    'Executive' = 'SS-Executive'
    'Human Resources' = 'SS-HR'
    'Finance' = 'SS-Finance'
    'IT' = 'SS-IT'
    'Cybersecurity' = 'SS-Cybersecurity'
    'Sales' = 'SS-Sales'
    'Marketing' = 'SS-Marketing'
    'Inventory' = 'SS-Inventory'
    'Shipping' = 'SS-Shipping'
    'Customer Service' = 'SS-CustomerService'
}
$SharedGroups = @('SS-VPN-Users','SS-FileShare-Users')
foreach ($Folder in @('Logs','Reports','Reports\Offboarding','Reports\Separations','Reports\Benchmarks')) {
    New-Item -ItemType Directory -Path (Join-Path $Root $Folder) -Force | Out-Null
}
function Write-SSLog {
    param([string]$Message)
    $Entry = "$(Get-Date -Format o) | $Message"
    Add-Content (Join-Path $Root 'Logs\Identity-Audit.log') $Entry
    Write-Host $Entry
}
function Assert-SSTicket {
    param([string]$Ticket)
    if ($Ticket -notmatch '^SS-\d{4}$') { throw 'Invalid ticket format. Expected SS-0000.' }
}
function Get-SSEmployee {
    param([string]$Username)
    if ($Username -notmatch '^e\d{4}$') { throw 'Not a permitted employee username.' }
    $User = Get-ADUser -Identity $Username -Properties EmployeeID,Department,MemberOf,LastLogonDate,lastLogon,Description,AdminCount,PrimaryGroupID,ServicePrincipalName,DisplayName,whenCreated
    if ($User.EmployeeID -notmatch '^SS-\d{4}$' -or $User.AdminCount -eq 1 -or $User.PrimaryGroupID -ne 513 -or $User.ServicePrincipalName) { throw 'Account is not an eligible employee.' }
    if (-not $User.Department -or -not $DepartmentGroups.Contains($User.Department)) { throw 'Unrecognized department.' }
    $ExpectedOU = "OU=$($User.Department),$Domain"
    if ($User.Enabled -and $User.DistinguishedName -notlike "*,$ExpectedOU") { throw 'Enabled employee is outside the expected department OU.' }
    # This lab uses a single DC, so its non-replicated lastLogon is useful for immediate tests.
    return $User
}
function Get-SSLastActivity {
    param($User)
    $Dates = @($User.LastLogonDate)
    if ($User.lastLogon -gt 0) { $Dates += [DateTime]::FromFileTimeUtc([long]$User.lastLogon).ToLocalTime() }
    $Dates | Where-Object { $_ } | Sort-Object -Descending | Select-Object -First 1
}
function Get-SSAllowedDNs {
    foreach ($Name in (@($DepartmentGroups.Values) + $SharedGroups)) {
        (Get-ADGroup -Identity $Name).DistinguishedName
    }
}
function Assert-SSDirectGroups {
    param($User)
    $Allowed = @(Get-SSAllowedDNs)
    foreach ($DN in @($User.MemberOf | Where-Object { $_ })) {
        if ($DN -notin $Allowed) { throw 'Unexpected group membership. Manual review required.' }
    }
    # Ensure none of the lab groups is nested in another group.
    foreach ($DN in $Allowed) {
        if ((Get-ADGroup -Identity $DN -Properties MemberOf).MemberOf) { throw 'Unexpected nested role group. Manual review required.' }
    }
}
function Export-SSCsv {
    param([object[]]$Rows,[string]$Path,[string[]]$Columns)
    if ($Rows.Count -gt 0) { $Rows | Select-Object $Columns | Export-Csv $Path -NoTypeInformation -Encoding UTF8 }
    else { ($Columns -join ',') | Set-Content $Path -Encoding UTF8 }
}

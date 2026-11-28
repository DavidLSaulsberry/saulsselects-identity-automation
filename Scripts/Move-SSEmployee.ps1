param([Parameter(Mandatory)][string]$Username,[Parameter(Mandatory)][string]$NewDepartment,[Parameter(Mandatory)][string]$Ticket,[switch]$WhatIf)
. "$PSScriptRoot\SS-Common.ps1"
Assert-SSTicket $Ticket
$User = Get-SSEmployee $Username
if (-not $User.Enabled -or -not $DepartmentGroups.Contains($NewDepartment) -or $NewDepartment -eq $User.Department) { throw 'Invalid transfer.' }
Assert-SSDirectGroups $User
$OldGroup = Get-ADGroup -Identity $DepartmentGroups[$User.Department]
$NewGroup = Get-ADGroup -Identity $DepartmentGroups[$NewDepartment]
$Target = "OU=$NewDepartment,$Domain"
Get-ADOrganizationalUnit -Identity $Target | Out-Null
if ($OldGroup.DistinguishedName -notin $User.MemberOf -or $NewGroup.DistinguishedName -in $User.MemberOf) { throw 'Unexpected role assignments.' }
$RoleDNs = @($DepartmentGroups.Values | ForEach-Object { (Get-ADGroup $_).DistinguishedName })
if (@($User.MemberOf | Where-Object { $_ -in $RoleDNs }).Count -ne 1) { throw 'Multiple or missing role groups.' }
if ($WhatIf) { Write-Host "PREVIEW: $Username | Remove $($OldGroup.Name) | Add $($NewGroup.Name) | Move to $Target"; return }
$Before = Join-Path $Root "Reports\Mover_${Username}_$(Get-Date -Format yyyyMMdd-HHmmssfff).json"
$User | Select-Object SamAccountName,Department,DistinguishedName,Description,MemberOf,Enabled | ConvertTo-Json -Depth 4 | Set-Content $Before -Encoding UTF8
try {
    Remove-ADGroupMember -Identity $OldGroup -Members $User.ObjectGUID -Confirm:$false
    Add-ADGroupMember -Identity $NewGroup -Members $User.ObjectGUID
    Set-ADUser -Identity $User.ObjectGUID -Department $NewDepartment -Description "Transfer | $Ticket"
    Move-ADObject -Identity $User.ObjectGUID -TargetPath $Target
    $Final = Get-SSEmployee $Username
    if ($Final.Department -ne $NewDepartment -or $OldGroup.DistinguishedName -in $Final.MemberOf -or $NewGroup.DistinguishedName -notin $Final.MemberOf) { throw 'Transfer verification failed.' }
    Write-SSLog "MOVER | $Username | $($User.Department) to $NewDepartment | $Ticket"
} catch {
    try { Disable-ADAccount -Identity $User.ObjectGUID } catch { Write-Warning 'Unable to disable account; urgent manual review.' }
    Write-SSLog "MOVER FAILED | $Username | $($_.Exception.Message) | Review before restoring access"
    throw
}

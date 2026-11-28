param([Parameter(Mandatory)][string]$Username,[Parameter(Mandatory)][string]$Ticket,[switch]$WhatIf,[switch]$SimulateFailure)
. "$PSScriptRoot\SS-Common.ps1"
Assert-SSTicket $Ticket
$User = Get-SSEmployee $Username
if (-not $User.Enabled) { throw 'Account is already disabled. Use manual recovery review.' }
Assert-SSDirectGroups $User
Get-ADOrganizationalUnit -Identity $DisabledOU | Out-Null
$Groups = @($User.MemberOf | Where-Object { $_ })
if ($WhatIf) { Write-Host "PREVIEW: $Username | Disable | Remove $($Groups.Count) direct groups | Quarantine | $Ticket"; return }
$Stamp = Get-Date -Format yyyyMMdd-HHmmssfff
$AccountPath = Join-Path $Root "Reports\Offboarding\${Username}_${Stamp}_Account.csv"
$GroupPath = Join-Path $Root "Reports\Offboarding\${Username}_${Stamp}_Groups.csv"
$User | Select-Object SamAccountName,EmployeeID,Department,DistinguishedName,Enabled,Description,ObjectGUID | Export-Csv $AccountPath -NoTypeInformation -Encoding UTF8
$GroupRows = @(foreach ($Group in $Groups) { [pscustomobject]@{Username=$Username;GroupDN=$Group} })
Export-SSCsv $GroupRows $GroupPath @('Username','GroupDN')
if (@(Import-Csv $AccountPath).Count -ne 1 -or @(Import-Csv $GroupPath).Count -ne $Groups.Count) { throw 'Evidence verification failed.' }
$OriginalOU = "OU=$($User.Department),$Domain"
$Removed = @()
try {
    Disable-ADAccount -Identity $User.ObjectGUID
    Set-ADUser -Identity $User.ObjectGUID -Description "Offboarded | $Ticket | $(Get-Date -Format yyyy-MM-dd)"
    foreach ($Group in $Groups) {
        Remove-ADGroupMember -Identity $Group -Members $User.ObjectGUID -Confirm:$false
        $Removed += $Group
        if ($SimulateFailure) { throw 'Simulated group removal failure.' }
    }
    if ($SimulateFailure) { throw 'Simulated failure (no groups).' }
    Move-ADObject -Identity $User.ObjectGUID -TargetPath $DisabledOU
    $Final = Get-ADUser -Identity $User.ObjectGUID -Properties MemberOf
    if ($Final.Enabled -or @($Final.MemberOf | Where-Object { $_ }).Count -ne 0 -or $Final.DistinguishedName -notlike "*,$DisabledOU") { throw 'Offboarding verification failed.' }
    Write-SSLog "LEAVER | $Username | Completed | $Ticket"
} catch {
    $Failure = $_.Exception.Message
    try {
        Disable-ADAccount -Identity $User.ObjectGUID
        $Current = Get-ADUser -Identity $User.ObjectGUID
        if ($Current.DistinguishedName -like "*,$DisabledOU") { Move-ADObject -Identity $User.ObjectGUID -TargetPath $OriginalOU }
        foreach ($Group in $Removed) { Add-ADGroupMember -Identity $Group -Members $User.ObjectGUID }
        Set-ADUser -Identity $User.ObjectGUID -Description "OFFBOARDING FAILED - REVIEW | $Ticket"
        $Recovered = Get-ADUser -Identity $User.ObjectGUID -Properties MemberOf
        if ($Recovered.Enabled -or $Recovered.DistinguishedName -notlike "*,$OriginalOU" -or ((@($Groups | Sort-Object) -join "|") -ne (@($Recovered.MemberOf | Where-Object { $_ } | Sort-Object) -join "|"))) { throw 'Recovery verification failed.' }
        Write-SSLog "RECOVERY VERIFIED | $Username | Disabled pending review | $Ticket"
    } catch { Write-SSLog "RECOVERY FAILED | $Username | Urgent manual review | $($_.Exception.Message)" }
    throw "Offboarding failed: $Username | $Failure"
}

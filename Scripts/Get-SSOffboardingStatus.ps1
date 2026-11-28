. "$PSScriptRoot\SS-Common.ps1"
$Users = @(Get-ADUser -Filter * -Properties EmployeeID,Department,MemberOf,LastLogonDate,lastLogon,Description,PrimaryGroupID | Where-Object { $_.SamAccountName -match '^e\d{4}$' -and $_.EmployeeID -match '^SS-\d{4}$' })
$Stamp = Get-Date -Format yyyyMMdd-HHmmssfff
$Rows = @(foreach ($U in $Users) {
    $State = if ($U.Enabled) {'Enabled'} elseif ($U.DistinguishedName -like "*,$DisabledOU" -and -not $U.MemberOf) {'Offboarded'} else {'Disabled - Review'}
    [pscustomobject]@{Username=$U.SamAccountName;EmployeeID=$U.EmployeeID;Department=$U.Department;Enabled=$U.Enabled;State=$State;LastActivity=(Get-SSLastActivity $U);DirectGroupCount=@($U.MemberOf | Where-Object { $_ }).Count;Description=$U.Description}
})
$Access = @(foreach ($U in $Users) {
    [pscustomobject]@{Username=$U.SamAccountName;EmployeeID=$U.EmployeeID;Department=$U.Department;Enabled=$U.Enabled;Group="Primary group RID $($U.PrimaryGroupID)"}
    foreach ($DN in @($U.MemberOf | Where-Object { $_ })) { [pscustomobject]@{Username=$U.SamAccountName;EmployeeID=$U.EmployeeID;Department=$U.Department;Enabled=$U.Enabled;Group=$DN} }
})
Export-SSCsv $Rows (Join-Path $Root "Reports\SS_IdentityAudit_$Stamp.csv") @('Username','EmployeeID','Department','Enabled','State','LastActivity','DirectGroupCount','Description')
Export-SSCsv $Access (Join-Path $Root "Reports\SS_AccessReview_$Stamp.csv") @('Username','EmployeeID','Department','Enabled','Group')
Write-Host "SAULSSELECTS | Total employees: $($Users.Count)"
$Rows | Group-Object State | Select-Object Name,Count | Format-Table

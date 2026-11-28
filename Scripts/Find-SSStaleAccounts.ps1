param([ValidateRange(1,3650)][int]$Days=90,[switch]$IncludeDisabled)
. "$PSScriptRoot\SS-Common.ps1"
$Cutoff = (Get-Date).AddDays(-$Days)
$Users = Get-ADUser -Filter * -Properties EmployeeID,Department,LastLogonDate,lastLogon,whenCreated
$Rows = @(foreach ($U in $Users) {
    if ($U.SamAccountName -notmatch '^e\d{4}$' -or $U.EmployeeID -notmatch '^SS-\d{4}$' -or (-not $U.Enabled -and -not $IncludeDisabled)) { continue }
    $Last = Get-SSLastActivity $U
    if (-not $Last -or $Last -lt $Cutoff) {
        $Finding = if ($Last) {'Inactive - Review'} elseif ($U.whenCreated -gt $Cutoff) {'New / Never Logged In - Review'} else {'Never Logged In - Review'}
        [pscustomobject]@{Username=$U.SamAccountName;EmployeeID=$U.EmployeeID;Department=$U.Department;Enabled=$U.Enabled;Created=$U.whenCreated;LastActivity=$Last;Finding=$Finding}
    }
})
$Path = Join-Path $Root "Reports\SS_StaleAccounts_$(Get-Date -Format yyyyMMdd-HHmmssfff).csv"
Export-SSCsv $Rows $Path @('Username','EmployeeID','Department','Enabled','Created','LastActivity','Finding')
$Rows | Group-Object Finding | Select-Object Name,Count | Format-Table
Write-Host "Total review candidates: $($Rows.Count) | Report: $Path"

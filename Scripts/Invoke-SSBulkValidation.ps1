param([Parameter(Mandatory)][string]$InputFile,[Parameter(Mandatory)][string]$OutputPath)
. "$PSScriptRoot\SS-Common.ps1"
New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
# Refuse to reuse a directory containing a previous approval.
if (Test-Path (Join-Path $OutputPath 'Approved.csv')) { throw 'Use a fresh validation directory to prevent stale approvals.' }
$Seen = @{}
$Cutoff = (Get-Date).AddDays(-14)
$Rows = @(foreach ($Record in (Import-Csv $InputFile)) {
    $Username = ([string]$Record.Username).Trim().ToLowerInvariant()
    $Status = 'Ready for Review'; $Reason = ''
    try {
        if (-not $Username) { throw 'Missing username' }
        if ($Seen.ContainsKey($Username)) { throw 'Duplicate username' }
        $Seen[$Username] = $true
        $User = Get-SSEmployee $Username
        if ($Record.EmployeeID -ne $User.EmployeeID) { throw 'Employee ID mismatch' }
        if (-not $User.Enabled) { throw 'Already disabled' }
        Assert-SSDirectGroups $User
        $Last = Get-SSLastActivity $User
        if ($Last -and $Last -ge $Cutoff) { $Status = 'Manual Review'; $Reason = 'Recent authentication' }
    } catch { $Status = 'Rejected'; $Reason = $_.Exception.Message }
    [pscustomobject]@{Username=$Username;EmployeeID=$Record.EmployeeID;Status=$Status;Reason=$Reason}
})
$Columns = @('Username','EmployeeID','Status','Reason')
Export-SSCsv $Rows (Join-Path $OutputPath 'Validation-Report.csv') $Columns
$Candidates = @($Rows | Where-Object Status -eq 'Ready for Review')
Export-SSCsv $Candidates (Join-Path $OutputPath 'Candidates.csv') $Columns
$Rows | Group-Object Status | Select-Object Name,Count | Format-Table
Write-SSLog "VALIDATION | $($Rows.Count) submitted | $($Candidates.Count) candidates | $OutputPath"

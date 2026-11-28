param([Parameter(Mandatory)][string]$ApprovedList,[Parameter(Mandatory)][string]$Ticket,[string]$BreakOn='', [switch]$WhatIf)
. "$PSScriptRoot\SS-Common.ps1"
Assert-SSTicket $Ticket
$Rows = @(Import-Csv $ApprovedList)
if (-not $Rows.Count -or ($Rows | Group-Object Username | Where-Object Count -gt 1)) { throw 'Empty or duplicate approved list.' }
$Stamp = Get-Date -Format yyyyMMdd-HHmmssfff
$Report = Join-Path $Root "Reports\Offboarding\BulkRun_$Stamp.csv"
$Columns = @('Username','EmployeeID','Ticket','Status','Details')
$Failures = 0; $Stopped = $false
$Cutoff = (Get-Date).AddDays(-14)
if (-not $WhatIf) { Start-Transcript -Path (Join-Path $Root "Logs\BulkRun_$Stamp.txt") | Out-Null }
try {
    foreach ($Record in $Rows) {
        $Username = $Record.Username; $Details = ''
        if ($Stopped) { $Status = 'Not processed'; $Details = 'Circuit breaker' }
        else {
            try {
                if ($Record.Approved -ne 'Yes' -or $Record.Ticket -ne $Ticket -or -not $Record.ApprovedBy) { throw 'Explicit approval and matching ticket required.' }
                $User = Get-SSEmployee $Username
                if ($User.EmployeeID -ne $Record.EmployeeID -or -not $User.Enabled) { throw 'Identity mismatch or account disabled.' }
                $Last = Get-SSLastActivity $User
                if ($Last -and $Last -ge $Cutoff) { throw 'Recent authentication: manual review required.' }
                & "$PSScriptRoot\Offboard-SSUser.ps1" -Username $Username -Ticket $Ticket -WhatIf:$WhatIf -SimulateFailure:($BreakOn -eq $Username)
                $Status = if ($WhatIf) {'Preview'} else {'Completed'}
                $Failures = 0
            } catch { $Status = 'Failed'; $Details = $_.Exception.Message; $Failures++ }
        }
        $Result = [pscustomobject]@{Username=$Username;EmployeeID=$Record.EmployeeID;Ticket=$Ticket;Status=$Status;Details=$Details}
        if ($WhatIf) { Write-Host "$Username | $Status | $Details" }
        else { $Result | Select-Object $Columns | Export-Csv $Report -NoTypeInformation -Encoding UTF8 -Append; Write-SSLog "BULK | $Username | $Status | $Ticket" }
        if ($Failures -ge 3 -and -not $Stopped) { $Stopped = $true; Write-Warning 'Circuit breaker: 3 consecutive failures; remaining rows will not be processed.' }
    }
} finally { if (-not $WhatIf) { Stop-Transcript | Out-Null } }
if (-not $WhatIf) { Import-Csv $Report | Group-Object Status | Select-Object Name,Count | Format-Table; Write-Host "Report: $Report" }

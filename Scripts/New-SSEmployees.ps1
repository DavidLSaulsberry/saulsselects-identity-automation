param([string]$InputFile,[switch]$WhatIf)
. "$PSScriptRoot\SS-Common.ps1"
if (-not $InputFile) { $InputFile = Join-Path $Root 'Data\Employees.csv' }
$Rows = @(Import-Csv $InputFile)
if (-not $Rows.Count) { throw 'Empty employee list.' }
foreach ($Column in @('Username','EmployeeID')) {
    if ($Rows | Group-Object $Column | Where-Object Count -gt 1) { throw "Duplicate $Column in input." }
}
$Existing = @(Get-ADUser -Filter * -Properties EmployeeID)
$ExistingIDs = @{}
foreach ($U in $Existing) { if ($U.EmployeeID) { $ExistingIDs[$U.EmployeeID] = $U.SamAccountName } }
$Password = $null
if (-not $WhatIf) { $Password = Read-Host 'Enter a strong temporary LAB password' -AsSecureString }
$Timer = [Diagnostics.Stopwatch]::StartNew()
$Results = foreach ($Employee in $Rows) {
    $Username = [string]$Employee.Username
    $Status = 'Failed'; $Details = ''
    $Created = $false
    try {
        if ($Username -notmatch '^e\d{4}$' -or $Employee.EmployeeID -notmatch '^SS-\d{4}$' -or -not $Employee.Department -or -not $DepartmentGroups.Contains($Employee.Department) -or -not $Employee.FirstName -or -not $Employee.LastName) { throw 'Invalid input row.' }
        if ($Existing | Where-Object SamAccountName -eq $Username) { $Status = 'Skipped'; $Details = 'Existing username; inspect before retry.' }
        elseif ($ExistingIDs.ContainsKey($Employee.EmployeeID)) { throw 'Employee ID already in use.' }
        elseif ($WhatIf) { $Status = 'Preview' }
        else {
            $Group = $DepartmentGroups[$Employee.Department]
            New-ADUser -Name $Username -DisplayName "$($Employee.FirstName) $($Employee.LastName)" -GivenName $Employee.FirstName -Surname $Employee.LastName -SamAccountName $Username -UserPrincipalName "$Username@$DNSRoot" -EmployeeID $Employee.EmployeeID -Department $Employee.Department -Path "OU=$($Employee.Department),$Domain" -AccountPassword $Password -Enabled $false -ChangePasswordAtLogon $true
            $Created = $true
            Add-ADGroupMember -Identity $Group -Members $Username
            Add-ADGroupMember -Identity 'SS-FileShare-Users' -Members $Username
            Enable-ADAccount -Identity $Username
            $Final = Get-SSEmployee $Username
            $Expected = @((Get-ADGroup -Identity $Group).DistinguishedName; (Get-ADGroup -Identity 'SS-FileShare-Users').DistinguishedName)
            if (-not $Final.Enabled -or @($Final.MemberOf).Count -ne 2 -or ($Expected | Where-Object { $_ -notin $Final.MemberOf })) { throw 'Provisioning verification failed.' }
            $Status = 'Completed'
        }
    } catch {
        $Details = $_.Exception.Message
        if ($Created) { try { Disable-ADAccount -Identity $Username } catch { $Details += ' | Disable failed: manual intervention required.' } }
    }
    if (-not $WhatIf) { Write-SSLog "JOINER | $Username | $Status | $Details" }
    [pscustomobject]@{Username=$Username;Status=$Status;Details=$Details}
}
$Timer.Stop()
$Results | Group-Object Status | Select-Object Name,Count | Format-Table
if (-not $WhatIf) {
    $Path = Join-Path $Root "Reports\Provisioning_$(Get-Date -Format yyyyMMdd-HHmmssfff).csv"
    Export-SSCsv @($Results) $Path @('Username','Status','Details')
    Write-Host "Processing seconds: $($Timer.Elapsed.TotalSeconds) | Report: $Path"
}

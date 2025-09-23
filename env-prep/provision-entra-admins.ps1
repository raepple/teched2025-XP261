param(
    [string]$GroupName = "XP261Admins",
    [string]$TenantId = "85642982-0095-4777-a3e2-147c5c95af60",
    [string]$TenantDomain = "bestruncorp.onmicrosoft.com",
    [string]$UserPrefix = "admin",
    [int]$UserCount = 2,
    [string]$DefaultPassword = "Welcome25#",
    [string]$CsvPath = ".\CreatedUsers.csv"
)

# -----------------------------------------------------------------------
# Check for required modules and install if not present 
# -----------------------------------------------------------------------

if (Get-Module -Name Microsoft.Entra -ListAvailable) {
    # Get the installed version of the Microsoft Entra PowerShell module
    $moduleVersion = (Get-Module -Name Microsoft.Entra -ListAvailable).Version
    Write-Output "Microsoft Entra PowerShell module version $moduleVersion is installed."
} else {
    Write-Output "Installing Microsoft Entra PowerShell module..."
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
    Install-Module -Name Microsoft.Entra -Repository PSGallery -Scope CurrentUser -Force -AllowClobber
}

# Connect to Entra
Connect-Entra -TenantId $TenantId -NoWelcome

# 1. Create Security Group
$groupParams = @{
    DisplayName     = $GroupName
    MailEnabled     = $false
    SecurityEnabled = $true
    MailNickname    = ($GroupName -replace '\s','')
    IsAssignableToRole = $true
}
$group = New-EntraGroup @groupParams
$GroupId = $group.Id
Write-Host "Created group: $GroupName (ID: $GroupId)"

# 2. Assign Application Administrator Role to Group
$roleDef = Get-EntraDirectoryRoleDefinition -Filter "DisplayName eq 'Application Administrator'"
if (-not $roleDef) {
    Write-Error "Could not find Application Administrator role definition."
    exit 1
}
New-EntraDirectoryRoleAssignment -RoleDefinitionId $roleDef.Id -PrincipalId $GroupId -DirectoryScopeId '/'
Write-Host "Assigned Application Administrator role to group."

# 3. Create Users, Add to Group, and Collect for CSV
$userList = @()
for ($i = 1; $i -le $UserCount; $i++) {
    $userName = "$UserPrefix$i"
    $userPrincipalName = "$userName@$TenantDomain"
    $passwordProfile = New-Object -TypeName Microsoft.Open.AzureAD.Model.PasswordProfile
    $passwordProfile.Password = $DefaultPassword
    $passwordProfile.ForceChangePasswordNextLogin = $false
    $user = New-EntraUser -DisplayName $userName `
        -UserPrincipalName $userPrincipalName `
        -AccountEnabled $true `
        -MailNickname $userName `
        -PasswordProfile $passwordProfile

    Write-Host "Created user: $userPrincipalName"

    # Add user to group
    Add-EntraGroupMember -GroupId $GroupId -MemberId $user.Id
    Write-Host "Added $userPrincipalName to group."

    # Add to list for CSV
    $userList += [PSCustomObject]@{
        UserName = $userName
        UserPrincipalName = $userPrincipalName
        Password = $DefaultPassword
        Group = $GroupName
    }
}

# Export to CSV
$userList | Export-Csv -Path $CsvPath -NoTypeInformation -Encoding UTF8
Write-Host "User details exported to $CsvPath"
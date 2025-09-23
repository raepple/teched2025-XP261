param(
    [string]$GroupName = "XP261Admins",
    [string]$TenantId = "85642982-0095-4777-a3e2-147c5c95af60",
    [string]$TenantDomain = "bestruncorp.onmicrosoft.com",
    [string]$UserPrefix = "admin",
    [int]$UserCount = 2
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

# 1. Delete Users from Group and Remove Users
for ($i = 1; $i -le $UserCount; $i++) {
    $userPrincipalName = "$UserPrefix$i@$TenantDomain"
    $user = Get-EntraUser -UserPrincipalName $userPrincipalName -ErrorAction SilentlyContinue
    if ($user) {
        # Remove user from group
        $group = Get-EntraGroup -Filter "displayName eq '$GroupName'"
        if ($group) {
            Remove-EntraGroupMember -GroupId $group.Id -MemberId $user.Id -ErrorAction SilentlyContinue
            Write-Host "Removed user $userPrincipalName from group $GroupName."
        } else {
            Write-Warning "Group $GroupName not found."
        }

        # Delete the user
        Remove-EntraUser -UserId $user.Id -ErrorAction SilentlyContinue
        Write-Host "Deleted user: $userPrincipalName"
    } else {
        Write-Warning "User $userPrincipalName not found."
    }
}

# 2.Delete Group
$group = Get-EntraGroup -Filter "displayName eq '$GroupName'"
if ($group) {
    Remove-EntraGroup -GroupId $group.Id -ErrorAction SilentlyContinue
    Write-Host "Deleted group: $GroupName"
} else {
    Write-Warning "Group $GroupName not found."
}


# Set-UserPreference.ps1
# Public function to set user preferences

function Set-UserPreference {
    <#
    .SYNOPSIS
        Sets user preferences for the module.

    .DESCRIPTION
        This function allows users to set various preferences that affect the module's behavior.

    .PARAMETER DefaultGreeting
        The default greeting style to use.

    .PARAMETER Language
        The language for greetings.

    .PARAMETER PassThru
        Return the preference object after setting.

    .EXAMPLE
        Set-UserPreference -DefaultGreeting "Formal" -Language "English"
        
        Sets the default greeting style to formal and language to English.

    .OUTPUTS
        PSCustomObject with the current preferences if PassThru is specified.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet("Casual", "Formal", "Friendly")]
        [string]$DefaultGreeting = "Friendly",

        [Parameter(Mandatory = $false)]
        [ValidateSet("English", "Spanish", "French")]
        [string]$Language = "English",

        [Parameter(Mandatory = $false)]
        [switch]$PassThru
    )

    # Store preferences in module variable
    $script:ModulePreferences = @{
        DefaultGreeting = $DefaultGreeting
        Language = $Language
        LastUpdated = Get-Date
    }

    Write-Verbose "User preferences updated: DefaultGreeting=$DefaultGreeting, Language=$Language"

    if ($PassThru) {
        return [PSCustomObject]$script:ModulePreferences
    }
}


# Get-Greeting.ps1
# Public function to get a greeting message

function Get-Greeting {
    <#
    .SYNOPSIS
        Gets a greeting message.

    .DESCRIPTION
        This function returns a personalized greeting message based on the provided name.

    .PARAMETER Name
        The name to include in the greeting.

    .PARAMETER TimeOfDay
        The time of day for the greeting (Morning, Afternoon, Evening).

    .EXAMPLE
        Get-Greeting -Name "John"
        
        Returns a greeting message for John.

    .EXAMPLE
        Get-Greeting -Name "Jane" -TimeOfDay "Evening"
        
        Returns an evening greeting message for Jane.

    .OUTPUTS
        String with the greeting message.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [ValidateSet("Morning", "Afternoon", "Evening")]
        [string]$TimeOfDay = "Day"
    )

    $greeting = switch ($TimeOfDay) {
        "Morning" { "Good morning" }
        "Afternoon" { "Good afternoon" }
        "Evening" { "Good evening" }
        default { "Hello" }
    }

    return "$greeting, $Name!"
}

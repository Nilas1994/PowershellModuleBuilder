# Get-CurrentTime.ps1
# Private function to get current time

function Get-CurrentTime {
    <#
    .SYNOPSIS
        Gets the current time in a formatted string.

    .DESCRIPTION
        This private function returns the current time formatted for display.
        This function is not exported and is only available within the module.

    .PARAMETER Format
        The format for the time string.

    .OUTPUTS
        String with the formatted current time.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Format = "yyyy-MM-dd HH:mm:ss"
    )

    return (Get-Date).ToString($Format)
}

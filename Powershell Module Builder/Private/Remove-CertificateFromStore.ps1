# Remove-CertificateFromStore.ps1
# Removes a certificate from the Windows certificate store

function Remove-CertificateFromStore {
    <#
    .SYNOPSIS
        Removes a certificate from the Windows certificate store.

    .DESCRIPTION
        This function removes a certificate from the specified Windows certificate store
        using either the certificate's thumbprint or subject name.

    .PARAMETER Thumbprint
        The thumbprint of the certificate to remove.

    .PARAMETER SubjectName
        The subject name of the certificate to remove.

    .PARAMETER StoreLocation
        The certificate store location. Defaults to CurrentUser.

    .PARAMETER StoreName
        The certificate store name. Defaults to My (Personal).

    .PARAMETER Force
        Force removal without confirmation.

    .EXAMPLE
        Remove-CertificateFromStore -Thumbprint "1234567890ABCDEF1234567890ABCDEF12345678"
        
        Removes a certificate by thumbprint from the current user's personal store.

    .EXAMPLE
        Remove-CertificateFromStore -SubjectName "PowerShell Code Signing Certificate" -StoreLocation LocalMachine -Force
        
        Removes a certificate by subject name from the local machine store without confirmation.

    .OUTPUTS
        System.Security.Cryptography.X509Certificates.X509Certificate2
        The removed certificate object, or null if not found.

    .NOTES
        Removing certificates from the LocalMachine store requires administrative privileges.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'ByThumbprint')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ByThumbprint')]
        [string]$Thumbprint,

        [Parameter(Mandatory = $true, ParameterSetName = 'BySubject')]
        [string]$SubjectName,

        [Parameter(Mandatory = $false)]
        [System.Security.Cryptography.X509Certificates.StoreLocation]$StoreLocation = [System.Security.Cryptography.X509Certificates.StoreLocation]::CurrentUser,

        [Parameter(Mandatory = $false)]
        [string]$StoreName = "My",

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    try {
        Write-Host "Removing certificate from store..." -ForegroundColor Yellow

        # Open certificate store
        $store = [System.Security.Cryptography.X509Certificates.X509Store]::new($StoreName, $StoreLocation)
        $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)

        # Find the certificate
        $certificate = $null
        if ($PSCmdlet.ParameterSetName -eq 'ByThumbprint') {
            $certificate = $store.Certificates | Where-Object { $_.Thumbprint -eq $Thumbprint } | Select-Object -First 1
        } else {
            $certificate = $store.Certificates | Where-Object { $_.Subject -eq $SubjectName } | Select-Object -First 1
        }

        if (-not $certificate) {
            $searchTerm = if ($PSCmdlet.ParameterSetName -eq 'ByThumbprint') { $Thumbprint } else { $SubjectName }
            Write-Warning "Certificate not found in $StoreLocation\$StoreName store: $searchTerm"
            $store.Close()
            return $null
        }

        # Confirm removal unless Force is specified
        if (-not $Force -and -not $PSCmdlet.ShouldProcess($certificate.Subject, "Remove certificate from $StoreLocation\$StoreName store")) {
            $store.Close()
            return $null
        }

        # Remove the certificate
        $store.Remove($certificate)
        $store.Close()

        Write-Host "✓ Certificate removed from $StoreLocation\$StoreName store" -ForegroundColor Green
        Write-Host "  Subject: $($certificate.Subject)" -ForegroundColor White
        Write-Host "  Thumbprint: $($certificate.Thumbprint)" -ForegroundColor White

        return $certificate
    }
    catch {
        Write-Error "Failed to remove certificate from store: $($_.Exception.Message)"
        throw
    }
}

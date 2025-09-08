# Add-CertificateToStore.ps1
# Adds a certificate to the Windows certificate store

function Add-CertificateToStore {
    <#
    .SYNOPSIS
        Adds a certificate to the Windows certificate store.

    .DESCRIPTION
        This function adds a certificate from a file or certificate object to the specified
        Windows certificate store. It supports both .pfx and .cer file formats.

    .PARAMETER CertificatePath
        Path to the certificate file (.pfx or .cer).

    .PARAMETER Certificate
        A certificate object to add to the store.

    .PARAMETER Password
        Password for the .pfx file (if applicable).

    .PARAMETER StoreLocation
        The certificate store location. Defaults to CurrentUser.

    .PARAMETER StoreName
        The certificate store name. Defaults to My (Personal).

    .PARAMETER FriendlyName
        A friendly name for the certificate in the store.

    .EXAMPLE
        Add-CertificateToStore -CertificatePath "C:\Certs\MyCert.pfx" -Password $securePassword
        
        Adds a certificate from a .pfx file to the current user's personal store.

    .EXAMPLE
        Add-CertificateToStore -Certificate $certObject -StoreLocation LocalMachine -StoreName Root
        
        Adds a certificate object to the local machine's trusted root store.

    .OUTPUTS
        System.Security.Cryptography.X509Certificates.X509Certificate2
        The added certificate object.

    .NOTES
        Adding certificates to the LocalMachine store requires administrative privileges.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'FromFile')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'FromFile')]
        [ValidateScript({Test-Path $_})]
        [string]$CertificatePath,

        [Parameter(Mandatory = $true, ParameterSetName = 'FromObject')]
        [System.Security.Cryptography.X509Certificates.X509Certificate2]$Certificate,

        [Parameter(Mandatory = $false, ParameterSetName = 'FromFile')]
        [SecureString]$Password,

        [Parameter(Mandatory = $false)]
        [System.Security.Cryptography.X509Certificates.StoreLocation]$StoreLocation = [System.Security.Cryptography.X509Certificates.StoreLocation]::CurrentUser,

        [Parameter(Mandatory = $false)]
        [string]$StoreName = "My",

        [Parameter(Mandatory = $false)]
        [string]$FriendlyName
    )

    try {
        Write-Host "Adding certificate to store..." -ForegroundColor Yellow

        # Load certificate from file if needed
        if ($PSCmdlet.ParameterSetName -eq 'FromFile') {
            $fileExtension = [System.IO.Path]::GetExtension($CertificatePath).ToLower()
            
            switch ($fileExtension) {
                '.pfx' {
                    if ($Password) {
                        $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($CertificatePath, $Password)
                    } else {
                        $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($CertificatePath)
                    }
                }
                '.cer' {
                    $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($CertificatePath)
                }
                default {
                    throw "Unsupported certificate file format: $fileExtension. Supported formats: .pfx, .cer"
                }
            }
        }

        # Set friendly name if provided
        if ($FriendlyName) {
            $certificate.FriendlyName = $FriendlyName
        }

        # Add to certificate store
        $store = [System.Security.Cryptography.X509Certificates.X509Store]::new($StoreName, $StoreLocation)
        $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)

        if ($PSCmdlet.ShouldProcess($certificate.Subject, "Add certificate to $StoreLocation\$StoreName store")) {
            $store.Add($certificate)
            Write-Host "✓ Certificate added to $StoreLocation\$StoreName store" -ForegroundColor Green
        }

        $store.Close()

        Write-Host "✓ Certificate successfully added to store" -ForegroundColor Green
        Write-Host "  Subject: $($certificate.Subject)" -ForegroundColor White
        Write-Host "  Thumbprint: $($certificate.Thumbprint)" -ForegroundColor White
        Write-Host "  Store: $StoreLocation\$StoreName" -ForegroundColor White

        return $certificate
    }
    catch {
        Write-Error "Failed to add certificate to store: $($_.Exception.Message)"
        throw
    }
}

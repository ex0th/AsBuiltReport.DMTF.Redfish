function New-RfHttpClient {
    <#
    .SYNOPSIS
        Creates the HttpClient for one Redfish service.
    .DESCRIPTION
        HttpClient works in Windows PowerShell 5.1 (.NET Framework 4.7.1 or later) and PowerShell 7. Skipping the
        certificate check applies to this client only and not to the whole PowerShell process. Redirects are not
        followed automatically, so the session token never reaches another host.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object in memory only')]
    [CmdletBinding()]
    param (
        [Switch] $SkipCertificateCheck,
        [Int] $TimeoutSec = 60
    )

    if ($PSVersionTable.PSEdition -ne 'Core') {
        Add-Type -AssemblyName System.Net.Http
    }
    $Handler = New-Object -TypeName System.Net.Http.HttpClientHandler
    $Handler.AllowAutoRedirect = $false
    $Handler.UseProxy = $false
    $Handler.UseCookies = $false
    if ($PSVersionTable.PSEdition -ne 'Core') {
        # Windows PowerShell 5.1 still offers old protocol versions by default.
        $Handler.SslProtocols = [System.Security.Authentication.SslProtocols]::Tls12
    }
    if ($SkipCertificateCheck) {
        if ($PSVersionTable.PSEdition -eq 'Core') {
            $Handler.ServerCertificateCustomValidationCallback = [System.Net.Http.HttpClientHandler]::DangerousAcceptAnyServerCertificateValidator
        } else {
            # The callback runs on a thread without a runspace, so a script block does not work here.
            if (-not ('AsBuiltReport.Redfish.CertificateValidator' -as [Type])) {
                Add-Type -ReferencedAssemblies 'System.Net.Http' -TypeDefinition @'
namespace AsBuiltReport.Redfish {
    public static class CertificateValidator {
        public static readonly System.Func<System.Net.Http.HttpRequestMessage, System.Security.Cryptography.X509Certificates.X509Certificate2, System.Security.Cryptography.X509Certificates.X509Chain, System.Net.Security.SslPolicyErrors, bool> AcceptAny = delegate { return true; };
    }
}
'@
            }
            $Handler.ServerCertificateCustomValidationCallback = [AsBuiltReport.Redfish.CertificateValidator]::AcceptAny
        }
    }
    $Client = New-Object -TypeName System.Net.Http.HttpClient -ArgumentList $Handler
    $Client.Timeout = [TimeSpan]::FromSeconds($TimeoutSec)
    $Client
}

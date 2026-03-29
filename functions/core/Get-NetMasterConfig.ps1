# ==============================================================================
# LDL NetMaster - Core Configuration
# ==============================================================================

function Get-NetMasterConfig {
    <#
    .SYNOPSIS
        Returns the global configuration hashtable for NetMaster.
    #>
    return @{
        Version       = "5.0"
        AppName       = "LDL NETMASTER"
        # Gateway IPs (kept for internal logic, NOT shown in UI per spec)
        FiberGateway  = "192.168.1.254"
        DongleGateway = "192.168.1.1"
        Metrics       = @{ Primary = 10; Backup = 20 }
        # Public IP check endpoints
        PublicIpV4Url = "https://api4.ipify.org"
        PublicIpV6Url = "https://api6.ipify.org"
        # DNS Providers
        DNS           = @{
            Google        = @("8.8.8.8", "8.8.4.4", "2001:4860:4860::8888", "2001:4860:4860::8844")
            Cloudflare    = @("1.1.1.1", "1.0.0.1", "2606:4700:4700::1111", "2606:4700:4700::1001")
            Quad9         = @("9.9.9.9", "149.112.112.112", "2620:fe::fe", "2620:fe::9")
            CFPlusGoogle  = @("1.1.1.1", "8.8.8.8", "2606:4700:4700::1111", "2001:4860:4860::8888")
        }
    }
}

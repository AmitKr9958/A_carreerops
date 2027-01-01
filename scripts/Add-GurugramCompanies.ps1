<#
.SYNOPSIS
    Adds 50+ big and mid-size MNC companies having offices in Gurugram, India
    to portals.yml tracked_companies for career-ops automated job scanning.

.DESCRIPTION
    Appends Gurugram-based MNC entries to portals.yml under tracked_companies.
    The script is idempotent: it skips any company already present (matched by
    name, case-insensitive) so re-running it never creates duplicates.

    Each company entry uses the websearch scan method with a Gurugram-scoped
    query targeting Power BI / BI / Data Analytics roles, matching the user's
    target roles in config/profile.yml.

.PARAMETER PortalsPath
    Path to portals.yml (default: <repo-root>/portals.yml).

.PARAMETER DryRun
    Preview what would be added without modifying portals.yml.

.EXAMPLE
    .\scripts\Add-GurugramCompanies.ps1
    Adds all missing Gurugram companies to portals.yml.

.EXAMPLE
    .\scripts\Add-GurugramCompanies.ps1 -DryRun
    Lists companies that would be added without writing anything.

.NOTES
    Requires PowerShell 5.1+.
#>
[CmdletBinding()]
param(
    [string]$PortalsPath = $null,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

# Resolve portals.yml relative to this script's location (scripts/..).
if ([string]::IsNullOrWhiteSpace($PortalsPath)) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
    $PortalsPath = Join-Path $scriptDir '..\portals.yml'
}
$portalsPath = Resolve-Path $PortalsPath -ErrorAction Stop

# 50+ big and mid-size MNC companies with offices in Gurugram, India.
# Each entry: name, scan_query for Gurugram-targeted roles.
$gurugramCompanies = @(
    @{ name = "Microsoft"; query = "site:careers.microsoft.com Gurugram Power BI OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Google"; query = "site:careers.google.com Gurugram 'Business Intelligence' OR 'Data Analytics' OR 'Power BI'" },
    @{ name = "Amazon"; query = "site:amazon.jobs Gurugram 'Business Intelligence' OR 'Data Analytics' OR 'Power BI'" },
    @{ name = "Deloitte"; query = "site:deloitte.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Accenture"; query = "site:accenture.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Cognizant"; query = "site:cognizant.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "IBM"; query = "site:ibm.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Oracle"; query = "site:oracle.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Adobe"; query = "site:adobe.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "SAP"; query = "site:sap.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Salesforce"; query = "site:salesforce.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "VMware"; query = "site:vmware.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Intel"; query = "site:intel.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Cisco"; query = "site:cisco.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Hewlett Packard Enterprise"; query = "site:hpe.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Juniper Networks"; query = "site:juniper.net Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "American Express"; query = "site:americanexpress.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Wells Fargo"; query = "site:wellsfargo.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Capital One"; query = "site:capitalone.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Fidelity Investments"; query = "site:fidelity.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "HSBC"; query = "site:hsbc.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Standard Chartered"; query = "site:sc.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Barclays"; query = "site:barclays.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Deutsche Bank"; query = "site:db.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Genpact"; query = "site:genpact.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "TCS"; query = "site:tcs.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Infosys"; query = "site:infosys.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Wipro"; query = "site:wipro.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "HCL Technologies"; query = "site:hcltech.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Tech Mahindra"; query = "site:techmahindra.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "LTIMindtree"; query = "site:ltimindtree.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Mphasis"; query = "site:mphasis.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Persistent Systems"; query = "site:persistent.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Birlasoft"; query = "site:birlasoft.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Zensar Technologies"; query = "site:zensar.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Expedia"; query = "site:expedia.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Uber"; query = "site:uber.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Oyo"; query = "site:oyorooms.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Paytm"; query = "site:paytm.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Flipkart"; query = "site:flipkart.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "PhonePe"; query = "site:phonepe.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Razorpay"; query = "site:razorpay.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "PolicyBazaar"; query = "site:policybazaar.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Zomato"; query = "site:zomato.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Swiggy"; query = "site:swiggy.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Byju's"; query = "site:byjus.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Unacademy"; query = "site:unacademy.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Urban Company"; query = "site:urbancompany.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Delhivery"; query = "site:delhivery.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Tata Communications"; query = "site:tatacommunications.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Bharti Airtel"; query = "site:airtel.in Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Ericsson"; query = "site:ericsson.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Nokia"; query = "site:nokia.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Samsung"; query = "site:samsung.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "LG Electronics"; query = "site:lg.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Honda"; query = "site:honda.co.in Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Maruti Suzuki"; query = "site:marutisuzuki.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" },
    @{ name = "Hero MotoCorp"; query = "site:heromotocorp.com Gurugram 'Power BI' OR 'Business Intelligence' OR 'Data Analytics'" }
)

$existing = Get-Content $portalsPath -Raw
$existingNames = @()
foreach ($line in ($existing -split "`n")) {
    if ($line -match '^\s*-\s*name:\s*(.+)$') {
        $existingNames += $matches[1].Trim()
    }
}

$newEntries = @()
foreach ($company in $gurugramCompanies) {
    $name = $company.name
    if ($existingNames -contains $name) {
        Write-Host "  SKIP (already tracked): $name"
        continue
    }
    $newEntries += $company
}

if ($newEntries.Count -eq 0) {
    Write-Host "All $($gurugramCompanies.Count) Gurugram companies are already tracked in portals.yml."
    exit 0
}

Write-Host "Found $($newEntries.Count) new Gurugram companies to add (out of $($gurugramCompanies.Count) total)."

# Build YAML entries.
$yaml = @()
foreach ($company in $newEntries) {
    $yaml += "  - name: ""$($company.name)"" "
    $yaml += "    scan_method: websearch"
    $yaml += "    scan_query: ""$($company.query)"""
    $yaml += "    enabled: true"
    $yaml += "    target_roles:"
    $yaml += "      - Power BI Developer"
    $yaml += "      - BI Team Lead"
    $yaml += "      - Data Analytics Engineer"
    $yaml += ""
}

if ($DryRun) {
    Write-Host "`n--- Dry run: entries that would be appended to portals.yml ---"
    $yaml | Write-Host
    Write-Host "--- End dry run (`$newEntries.Count entries) ---"
    exit 0
}

# Insert new entries before the "portals:" section (end of tracked_companies block).
$marker = "`nportals:"
$idx = $existing.IndexOf($marker)
if ($idx -lt 0) {
    Write-Error "Could not locate 'portals:' section in $portalsPath."
    exit 1
}

$prefix = $existing.Substring(0, $idx)
$suffix = $existing.Substring($idx)

$append = @"

# === Gurugram MNC companies added by Add-GurugramCompanies.ps1 on $(Get-Date -Format 'yyyy-MM-dd') ===
$($yaml -join "`n")
"@

$newContent = $prefix + $append + $suffix

try {
    Set-Content -Path $portalsPath -Value $newContent -Encoding UTF8
    Write-Host "`nSuccessfully added $($newEntries.Count) Gurugram companies to portals.yml."
    Write-Host "Run 'node validate-portals.mjs' to verify the new entries."
} catch {
    Write-Error ("Failed to write to " + $portalsPath + ": " + $_)
    exit 1
}
# Get-ESAT-Files.ps1
# Downloads the free official ESAT preparation files into the official-files folder
# at the top of this repository. Git ignores that folder, so the PDFs stay local.
# Author: Joshua Stafford-Haworth (JSHPhysics / @educatorJSH)
#
# STATUS: not yet run. Check download-log.csv after the first run.
#
# How to use:
#   1. Right-click this file and choose "Run with PowerShell".
#   2. Read official-files\download-log.csv to see what arrived and what failed.
#
# The script reads the official pages and follows the PDF links it finds there,
# so it keeps working if UAT-UK or Oxford re-upload a file under a new address.
# It never overwrites a file that is already in the folder.

param(
    # Base address of the UAT-UK site (only changed when testing).
    [string]$UatBase = "https://esat-tmua.ac.uk",
    # Base address of the Oxford Physics site (only changed when testing).
    [string]$OxBase = "https://www.physics.ox.ac.uk",
    # Folder to save into. Leave empty to use official-files at the top of the repository.
    [string]$Root = ""
)

# Work out the default save folder: one level up from scripts, then official-files.
if ($Root -eq "") {
    $repoRoot = Split-Path -Parent $PSScriptRoot
    $Root = Join-Path $repoRoot "official-files"
}

# Create the save folder if it is not there yet.
if (-not (Test-Path -LiteralPath $Root)) {
    [void](New-Item -ItemType Directory -Path $Root)
}

# Older Windows PowerShell needs to be told to use TLS 1.2.
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Hide the progress bar. It makes downloads many times slower in Windows PowerShell.
$ProgressPreference = "SilentlyContinue"

# Folder names, one per kind of resource.
$FolderSpec   = "01 Specification and guides"
$FolderEngaa  = "02 ENGAA past papers (Section 1)"
$FolderNsaa   = "03 NSAA past papers (Section 1)"
$FolderPat    = "04 Oxford PAT past papers"
$FolderScores = "05 Scores and technical reports"
$FolderCourse = "06 Course requirements"

# Every download attempt is recorded here and written to download-log.csv at the end.
$Log = New-Object System.Collections.ArrayList

# ---------------------------------------------------------------------------
# Return every PDF link found on a web page, as absolute addresses.
# ---------------------------------------------------------------------------
function Get-PdfLinks {
    param([string]$PageUrl)

    $found = New-Object System.Collections.ArrayList

    try {
        $response = Invoke-WebRequest -Uri $PageUrl -UseBasicParsing -TimeoutSec 60
    }
    catch {
        Write-Host "  Could not read page: $PageUrl" -ForegroundColor Yellow
        Write-Host "  Reason: $($_.Exception.Message)" -ForegroundColor Yellow
        return $found
    }

    # Match href="...pdf" or href='...pdf', allowing a query string after .pdf
    $pattern = 'href\s*=\s*["'']([^"'']+?\.pdf(\?[^"'']*)?)["'']'
    $regexOptions = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    $linkMatches = [regex]::Matches($response.Content, $pattern, $regexOptions)

    $baseUri = New-Object System.Uri($PageUrl)

    foreach ($m in $linkMatches) {
        $raw = $m.Groups[1].Value
        # Pages write "&" as "&amp;" inside links.
        $raw = $raw.Replace("&amp;", "&")
        # Turn a relative link such as /system/files/x.pdf into a full address.
        $absolute = New-Object System.Uri($baseUri, $raw)
        $text = $absolute.AbsoluteUri
        if (-not $found.Contains($text)) {
            [void]$found.Add($text)
        }
    }

    return $found
}

# ---------------------------------------------------------------------------
# Download one file into a subfolder, unless it is already there.
# ---------------------------------------------------------------------------
function Save-File {
    param([string]$Url, [string]$Subfolder)

    # Work out the file name from the address.
    $uri = New-Object System.Uri($Url)
    $name = [System.IO.Path]::GetFileName($uri.LocalPath)
    $name = [System.Uri]::UnescapeDataString($name)

    $folder = Join-Path $Root $Subfolder
    if (-not (Test-Path -LiteralPath $folder)) {
        [void](New-Item -ItemType Directory -Path $folder)
    }
    $target = Join-Path $folder $name

    $status = ""

    if (Test-Path -LiteralPath $target) {
        $status = "already present"
    }
    else {
        try {
            Invoke-WebRequest -Uri $Url -OutFile $target -UseBasicParsing -TimeoutSec 300
            $status = "downloaded"
        }
        catch {
            $status = "FAILED: $($_.Exception.Message)"
        }
    }

    # A real PDF starts with the four characters %PDF. Anything else is an error page.
    if ($status -eq "downloaded") {
        $stream = [System.IO.File]::OpenRead($target)
        $buffer = New-Object byte[] 4
        [void]$stream.Read($buffer, 0, 4)
        $stream.Close()
        $header = [System.Text.Encoding]::ASCII.GetString($buffer)
        if ($header -ne "%PDF") {
            $status = "FAILED: file is not a PDF (kept for inspection)"
        }
    }

    Write-Host "  [$status] $name"

    $row = New-Object PSObject -Property @{
        Folder = $Subfolder
        File   = $name
        Status = $status
        Source = $Url
    }
    [void]$Log.Add($row)
}

# ---------------------------------------------------------------------------
# Download every link whose file name matches a pattern.
# Returns how many links matched, so the caller can tell if a page came up empty.
# ---------------------------------------------------------------------------
function Save-Matching {
    param($Links, [string]$NamePattern, [string]$Subfolder)

    $count = 0
    foreach ($link in $Links) {
        $uri = New-Object System.Uri($link)
        $name = [System.IO.Path]::GetFileName($uri.LocalPath)
        if ($name -match $NamePattern) {
            Save-File -Url $link -Subfolder $Subfolder
            $count = $count + 1
        }
    }
    return $count
}

Write-Host ""
Write-Host "Saving into: $Root"

# --- 1. ESAT guides and the ENGAA / NSAA archive ---------------------------
Write-Host ""
Write-Host "ESAT guides and past paper archive (UAT-UK)"
$prepLinks = Get-PdfLinks -PageUrl "$UatBase/esat-preparation-materials/"
$guideCount = Save-Matching -Links $prepLinks -NamePattern "^(ESAT_Guide|Notes_on_Mathematics)" -Subfolder $FolderSpec
$engaaCount = Save-Matching -Links $prepLinks -NamePattern "^ENGAA_" -Subfolder $FolderEngaa
$nsaaCount  = Save-Matching -Links $prepLinks -NamePattern "^NSAA_" -Subfolder $FolderNsaa

# --- 2. ESAT content specification -----------------------------------------
Write-Host ""
Write-Host "ESAT content specification (UAT-UK)"
$prepareLinks = Get-PdfLinks -PageUrl "$UatBase/prepare/"
$specCount = Save-Matching -Links $prepareLinks -NamePattern "^ESAT_Content_Specification" -Subfolder $FolderSpec

# --- 3. Score explanation, technical reports, candidate data ---------------
Write-Host ""
Write-Host "Scores and technical reports (UAT-UK)"
$resultLinks = Get-PdfLinks -PageUrl "$UatBase/test-results/"
$explainCount = Save-Matching -Links $resultLinks -NamePattern "ESAT.*Explanation" -Subfolder $FolderScores
$reportLinks = Get-PdfLinks -PageUrl "$UatBase/about-uat-uk/annual-reports/"
$reportCount = Save-Matching -Links $reportLinks -NamePattern "(ESAT.*Technical|Candidate.?Data)" -Subfolder $FolderScores

# --- 4. Which courses need which modules -----------------------------------
Write-Host ""
Write-Host "Course list (UAT-UK)"
$testPageLinks = Get-PdfLinks -PageUrl "$UatBase/about-the-tests/esat-test/"
$courseCount = Save-Matching -Links $testPageLinks -NamePattern "^Course_List" -Subfolder $FolderCourse

# --- 5. Oxford PAT past papers and sample solutions ------------------------
Write-Host ""
Write-Host "Oxford PAT past papers (Oxford Physics)"
$patPage = "$OxBase/study/undergraduates/how-apply/physics-aptitude-test-pat/pat-past-papers"
$patLinks = Get-PdfLinks -PageUrl $patPage
$patCount = Save-Matching -Links $patLinks -NamePattern "^pat-" -Subfolder $FolderPat

# --- 6. Fallbacks ----------------------------------------------------------
# If a page layout changed and nothing matched, fetch the core files from the
# addresses that were checked by hand on 26 November 2026.
$s3 = "https://uat-wp.s3.eu-west-2.amazonaws.com/wp-content/uploads"
if ($specCount -eq 0) {
    Write-Host ""
    Write-Host "Specification link not found on the page. Trying the known address."
    Save-File -Url "$s3/2024/05/03165424/ESAT_Content_Specification.pdf" -Subfolder $FolderSpec
}
if ($guideCount -eq 0) {
    Write-Host ""
    Write-Host "Guide links not found on the page. Trying the known Physics guide address."
    Save-File -Url "$s3/2026/06/30103558/ESAT_Guide_Physics.pdf" -Subfolder $FolderSpec
}
if ($courseCount -eq 0) {
    Write-Host ""
    Write-Host "Course list link not found on the page. Trying the known address."
    Save-File -Url "$s3/2026/04/01172717/Course_List_2027_Entry_Final.pdf" -Subfolder $FolderCourse
}
if ($reportCount -eq 0) {
    Write-Host ""
    Write-Host "Report links not found on the page. Trying the known technical report address."
    Save-File -Url "$s3/2026/08/07161800/UAT-UK-ESAT-Technical-Report-2025-26.pdf" -Subfolder $FolderScores
}

# --- 7. Write the log and a summary ----------------------------------------
$logPath = Join-Path $Root "download-log.csv"
$Log | Select-Object Folder, File, Status, Source | Export-Csv -LiteralPath $logPath -NoTypeInformation -Encoding UTF8

$downloaded = @($Log | Where-Object { $_.Status -eq "downloaded" }).Count
$present    = @($Log | Where-Object { $_.Status -eq "already present" }).Count
$failed     = @($Log | Where-Object { $_.Status -like "FAILED*" }).Count

Write-Host ""
Write-Host "Downloaded:      $downloaded"
Write-Host "Already present: $present"
Write-Host "Failed:          $failed"
Write-Host "ENGAA files: $engaaCount   NSAA files: $nsaaCount   PAT files: $patCount   Explanation of results: $explainCount"
Write-Host "Log written to:  $logPath"
Write-Host ""

# Keep the window open when the script was started by double-click or right-click.
if ($Host.Name -eq "ConsoleHost") {
    [void](Read-Host "Press Enter to close")
}

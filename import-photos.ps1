<#
Simple helper: copy up to 8 images from a source folder into the gallery's images/ folder,
rename them to photo1..photoN (preserving extension), and update index.html to point
at the new filenames.

Usage: Open PowerShell and run this script. Example:
PS> cd "c:\Users\ranja\OneDrive\Documents\Image gallery\images"
PS> .\import-photos.ps1
#>

# Ask for source folder
$source = Read-Host "C:\Users\ranja\OneDrive\Documents\Image gallery\images\photo4.jpg.jpg"

    Write-Host "Path not found: $source" -ForegroundColor Red
    exit 1
}

# Destination folder (project images folder)
$destFolder = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Resolve-Path "$destFolder\.." | Select-Object -ExpandProperty Path
$imagesDest = Join-Path $projectRoot 'images'
if (-not (Test-Path $imagesDest)) { New-Item -ItemType Directory -Path $imagesDest | Out-Null }

# Gather image files (common extensions)
$files = Get-ChildItem -Path $source -File -Include *.jpg,*.jpeg,*.png,*.webp -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending
if (-not $files -or $files.Count -eq 0) {
    Write-Host "No image files found in $source" -ForegroundColor Yellow
    exit 1
}

# Limit number of files to import
$max = 8
$toCopy = $files | Select-Object -First $max

Write-Host "Found $($toCopy.Count) files; copying to $imagesDest and renaming to photo1..photo$($toCopy.Count)"

$index = 1
$mapped = @()
foreach ($f in $toCopy) {
    $ext = $f.Extension.ToLower()
    # Ensure extension includes the dot
    if ($ext -notmatch '^\.') { $ext = '.' + $ext }
    $targetName = "photo$index$ext"
    $targetPath = Join-Path $imagesDest $targetName
    Copy-Item -Path $f.FullName -Destination $targetPath -Force
    $mapped += @{ placeholder = "images/photo$index.jpg"; actual = "images/$targetName" }
    Write-Host "Copied: $($f.Name) -> $targetName"
    $index++
}

# Update index.html to point to the new filenames
$indexHtmlPath = Join-Path $projectRoot 'index.html'
if (-not (Test-Path $indexHtmlPath)) {
    Write-Host "index.html not found at $indexHtmlPath" -ForegroundColor Red
    exit 1
}

$content = Get-Content -Path $indexHtmlPath -Raw
foreach ($map in $mapped) {
    $pattern = [regex]::Escape($map.placeholder)
    # Replace only the first occurrence to keep mapping one-to-one
    if ($content -match $pattern) {
        $content = [regex]::Replace($content, $pattern, [regex]::Escape($map.actual), 1)
    } else {
        # If the .jpg placeholder isn't present (maybe index.html uses other names), try replacing next photo placeholder
        # This keeps the script resilient.
        $altPattern = [regex]::Escape("images/photo$($mapped.IndexOf($map) + 1).jpg")
        $content = [regex]::Replace($content, $altPattern, [regex]::Escape($map.actual), 1)
    }
}

# Save updated index.html
Set-Content -Path $indexHtmlPath -Value $content -Encoding UTF8
Write-Host "Updated index.html with imported filenames. Open index.html in your browser to verify."

Write-Host "Done." -ForegroundColor Green

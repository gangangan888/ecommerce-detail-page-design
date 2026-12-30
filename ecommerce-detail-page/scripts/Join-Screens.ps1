#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string[]]$Screens,
    [Parameter(Mandatory)][ValidateRange(1, 65535)][int]$Width,
    [Parameter(Mandatory)][string]$Output,
    [ValidateRange(1,65535)][int]$ReviewScreen
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
if ([IO.Path]::GetExtension($destination) -ne '.png' -or [IO.File]::Exists($destination)) {
    throw 'Choose a new .png output path.'
}

$seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$images = [Collections.Generic.List[Drawing.Image]]::new()
$height = 0L
$canvas = $null
$graphics = $null
$temp = "$destination.$([guid]::NewGuid()).tmp"
try {
    foreach ($file in $Screens) {
        $path = (Resolve-Path -LiteralPath $file).ProviderPath
        if (-not $seen.Add($path)) { throw "Duplicate input: $file" }
        $image = [Drawing.Image]::FromFile($path)
        $images.Add($image)
        if ($image.Width -ne $Width) { throw "Expected width $Width, got $($image.Width): $file" }
        if (274 -in $image.PropertyIdList -and $image.GetPropertyItem(274).Value[0] -ne 1) {
            throw "Normalize EXIF orientation first: $file"
        }
        $height += $image.Height
    }

    $seams = @()
    if ($PSBoundParameters.ContainsKey('ReviewScreen')) {
        if ($ReviewScreen -gt $images.Count) { throw 'ReviewScreen exceeds screen count.' }
        $offset = 0
        for ($j = 1; $j -lt $images.Count; $j++) {
            $offset += $images[$j-1].Height
            if ($j -ne $ReviewScreen -and ($j+1) -ne $ReviewScreen) { continue }
            $above = [int][Math]::Ceiling($images[$j-1].Height / 4.0)
            $below = [int][Math]::Ceiling($images[$j].Height / 4.0)
            $file = [IO.Path]::ChangeExtension($destination, "seam-$j-$($j+1).png")
            if ([IO.File]::Exists($file)) { throw "Seam file exists: $file" }
            $seams += [pscustomobject]@{ File=$file; Top=($offset-$above); Height=($above+$below) }
        }
    }

    $canvas = [Drawing.Bitmap]::new($Width, [int]$height, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [Drawing.Graphics]::FromImage($canvas)
    $graphics.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
    $top = 0
    foreach ($image in $images) {
        # Pixel rectangles keep the joins exact even when source DPI metadata differs.
        $target = [Drawing.Rectangle]::new(0, $top, $image.Width, $image.Height)
        $graphics.DrawImage($image, $target, 0, 0, $image.Width, $image.Height, [Drawing.GraphicsUnit]::Pixel)
        $top += $image.Height
    }
    $graphics.Dispose()
    $graphics = $null
    $canvas.Save($temp, [Drawing.Imaging.ImageFormat]::Png)
    $check = [Drawing.Image]::FromFile($temp)
    try {
        if ($check.Width -ne $Width -or $check.Height -ne $height) { throw 'Output dimensions differ.' }
    } finally {
        $check.Dispose()
    }
    foreach ($seam in $seams) {
        $rect = [Drawing.Rectangle]::new(0, $seam.Top, $Width, $seam.Height)
        $crop = $canvas.Clone($rect, $canvas.PixelFormat)
        try {
            $stream = [IO.File]::Open($seam.File, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
            try { $crop.Save($stream, [Drawing.Imaging.ImageFormat]::Png) }
            finally { $stream.Dispose() }
        } finally { $crop.Dispose() }
    }
    [IO.File]::Move($temp, $destination)
    [pscustomobject]@{ File=$destination; Screens=$images.Count; Width=$Width; Height=$height; Seams=@($seams | ForEach-Object { $_.File }) }
} finally {
    if ($graphics) { $graphics.Dispose() }
    if ($canvas) { $canvas.Dispose() }
    foreach ($image in $images) { $image.Dispose() }
    if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
}

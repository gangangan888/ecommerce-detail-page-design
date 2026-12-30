#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$Screens,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [int[]]$Numbers,
    [ValidateRange(240,320)][int]$Width=280
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (!$Screens.Count) { throw 'Supply confirmed images.' }
if (!$PSBoundParameters.ContainsKey('Numbers')) { $Numbers = 1..$Screens.Count }
if ($Screens.Count -ne $Numbers.Count) { throw 'One screen number per file required.' }
$seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$items = for ($i=0; $i -lt $Screens.Count; $i++) {
    $n = $Numbers[$i]
    if ($n -lt 1 -or ($i -gt 0 -and $n -le $Numbers[$i-1])) { throw 'Screen numbers must be positive and increasing.' }
    $path = (Resolve-Path -LiteralPath $Screens[$i]).ProviderPath
    if (!$seen.Add($path)) { throw "Repeated input: $path" }
    $img = [Drawing.Image]::FromFile($path)
    try {
        if (274 -in $img.PropertyIdList -and $img.GetPropertyItem(274).Value[0] -ne 1) { throw "Normalize orientation: $path" }
        $w = [Math]::Min($Width,$img.Width)
        $h = [Math]::Max(1,[int][Math]::Round($w * [double]$img.Height / $img.Width))
        [pscustomobject]@{Number=$n;Path=$path;W=$w;H=$h}
    } finally { $img.Dispose() }
}
$dir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
if (Test-Path -LiteralPath $dir) { throw 'Choose a new output directory for this version.' }
[void][IO.Directory]::CreateDirectory($dir)
$font = [Drawing.Font]::new('Arial',14,[Drawing.FontStyle]::Bold)
try {
    for ($start=0; $start -lt $Screens.Count; $start+=9) {
        $last = [Math]::Min($start+8,$Screens.Count-1)
        $page = @($items)[$start..$last]
        $cols = [Math]::Min(3,$page.Count)
        $cell = $Width + 12
        $row = [int]($page | Measure-Object H -Maximum).Maximum + 40
        $canvas = [Drawing.Bitmap]::new(($cell*$cols),[int]($row*[math]::Ceiling($page.Count/$cols)))
        $g = $null
        try {
            $g = [Drawing.Graphics]::FromImage($canvas)
            $g.Clear([Drawing.Color]::White)
            $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            for ($i=0; $i -lt $page.Count; $i++) {
                $it = $page[$i]
                $x = [int](($i%$cols)*$cell+6)
                $y = [int]([math]::Floor($i/$cols)*$row)
                $g.DrawString(('#{0:D2}' -f $it.Number),$font,[Drawing.Brushes]::Black,$x,($y+4))
                $img = [Drawing.Image]::FromFile($it.Path)
                try { $g.DrawImage($img,$x,($y+32),$it.W,$it.H) } finally { $img.Dispose() }
            }
            $out = Join-Path $dir ('sheet-{0:D2}-{1:D2}.png' -f $page[0].Number,$page[-1].Number)
            $canvas.Save($out,[Drawing.Imaging.ImageFormat]::Png)
            $out
        } finally { if ($g) { $g.Dispose() }; $canvas.Dispose() }
    }
    $items | Export-Csv -LiteralPath (Join-Path $dir 'index.csv') -Encoding utf8BOM
} finally { $font.Dispose() }

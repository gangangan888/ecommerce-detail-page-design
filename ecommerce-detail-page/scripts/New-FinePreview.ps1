#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory,ParameterSetName='Wire')][ValidateRange(1,65535)][int]$Width,
    [Parameter(Mandatory,ParameterSetName='Wire')][ValidateRange(1,65535)][int]$Height,
    [Parameter(Mandatory,ParameterSetName='Wire')][ValidateNotNullOrEmpty()][hashtable[]]$Blocks,
    [Parameter(Mandatory,ParameterSetName='Phone')][string]$Source,
    [Parameter(Mandatory)][string]$Output
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$outPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
if ([IO.Path]::GetExtension($outPath) -ne '.png' -or (Test-Path -LiteralPath $outPath)) { throw 'Choose a new PNG path.' }
$img=$canvas=$g=$font=$null
$tmp=$outPath+'.'+[guid]::NewGuid()+'.tmp'
try {
    if ($PSCmdlet.ParameterSetName -eq 'Phone') {
        $img=[Drawing.Image]::FromFile((Resolve-Path -LiteralPath $Source).ProviderPath)
        if (274 -in $img.PropertyIdList -and $img.GetPropertyItem(274).Value[0] -ne 1) { throw 'Normalize orientation first.' }
        $Width=390
        $Height=[math]::Max(1,[int][math]::Round(390.0*$img.Height/$img.Width))
    }
    $canvas=[Drawing.Bitmap]::new($Width,$Height)
    $g=[Drawing.Graphics]::FromImage($canvas)
    if ($img) {
        $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($img,0,0,$Width,$Height)
    } else {
        $g.Clear([Drawing.Color]::White)
        $g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        foreach ($b in $Blocks) {
            foreach ($key in 'X','Y','W','H','Label') {
                if (!$b.ContainsKey($key)) { throw "Missing $key" }
            }
            $rect=[Drawing.Rectangle]::new($b.X,$b.Y,$b.W,$b.H)
            if ($rect.X -lt 0 -or $rect.Y -lt 0 -or $rect.Width -lt 1 -or $rect.Height -lt 1 -or $rect.Right -gt $Width -or $rect.Bottom -gt $Height) { throw 'Block outside canvas.' }
            $g.FillRectangle([Drawing.Brushes]::AliceBlue,$rect)
            $g.DrawRectangle([Drawing.Pens]::SteelBlue,$rect.X,$rect.Y,($rect.Width-1),($rect.Height-1))
            $size=[single][Math]::Min(26.0,$Width/28.0)
            do {
                if ($font) { $font.Dispose() }
                $font=[Drawing.Font]::new('Microsoft YaHei',$size,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
                $bounds=$g.MeasureString([string]$b.Label,$font)
                $size--
            } while (($bounds.Width -gt $rect.Width -or $bounds.Height -gt $rect.Height) -and $size -ge 8)
            if ($bounds.Width -gt $rect.Width -or $bounds.Height -gt $rect.Height) { throw 'Shorten label or enlarge block.' }
            $g.DrawString([string]$b.Label,$font,[Drawing.Brushes]::MidnightBlue,[single]($rect.X+($rect.Width-$bounds.Width)/2),[single]($rect.Y+($rect.Height-$bounds.Height)/2))
        }
    }
    $canvas.Save($tmp,[Drawing.Imaging.ImageFormat]::Png)
    [IO.File]::Move($tmp,$outPath)
    [pscustomobject]@{Path=$outPath; Width=$Width; Height=$Height}
} finally {
    foreach ($obj in $font,$g,$canvas,$img) { if ($obj) { $obj.Dispose() } }
    if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
}

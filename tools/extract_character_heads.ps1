param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

Add-Type -AssemblyName System.Drawing

$sourceRoot = Join-Path $ProjectRoot "assets\images\characters\poses\full_set\sprites"
$outputRoot = Join-Path $ProjectRoot "assets\images\characters\heads"
New-Item -ItemType Directory -Force -Path $outputRoot | Out-Null

$characters = @(
    @{ id = "adele_moreau"; source = "adele_moreau\adele_moreau_seat_4.png"; output = "head_adele_moreau.png"; crop = 0.34; xpad = 0.20 },
    @{ id = "emile_renard"; source = "emile_renard\emile_renard_seat_4.png"; output = "head_emile_renard.png"; crop = 0.35; xpad = 0.20 },
    @{ id = "bastien_corbeau"; source = "bastien_corbeau\bastien_corbeau_seat_4.png"; output = "head_bastien_corbeau.png"; crop = 0.35; xpad = 0.18 },
    @{ id = "victor_knox"; source = "victor_knox\victor_knox_seat_4.png"; output = "head_victor_knox.png"; crop = 0.36; xpad = 0.18 },
    @{ id = "noe_bellamy"; source = "noe_bellamy\noe_bellamy_seat_4.png"; output = "head_noe_bellamy.png"; crop = 0.40; xpad = 0.26 },
    @{ id = "malo_vance"; source = "malo_vance\malo_vance_seat_1.png"; output = "head_malo_vance.png"; crop = 0.38; xpad = 0.18 },
    @{ id = "iris_valois"; source = "iris_valois\iris_valois_seat_4.png"; output = "head_iris_valois.png"; crop = 0.36; xpad = 0.22 },
    @{ id = "thomas_hale"; source = "thomas_hale\thomas_hale_seat_4.png"; output = "head_thomas_hale.png"; crop = 0.36; xpad = 0.18 },
    @{ id = "livia_hart"; source = "livia_hart\livia_hart_seat_4.png"; output = "head_livia_hart.png"; crop = 0.36; xpad = 0.22 },
    @{ id = "samuel_flint"; source = "samuel_flint\samuel_flint_seat_4.png"; output = "head_samuel_flint.png"; crop = 0.39; xpad = 0.22 }
)

function Get-AlphaBounds([System.Drawing.Bitmap]$bitmap) {
    return Get-AlphaBoundsInRect $bitmap ([System.Drawing.Rectangle]::new(0, 0, $bitmap.Width, $bitmap.Height))
}

function Get-AlphaBoundsInRect([System.Drawing.Bitmap]$bitmap, [System.Drawing.Rectangle]$region) {
    $minX = $bitmap.Width
    $minY = $bitmap.Height
    $maxX = -1
    $maxY = -1

    for ($y = $region.Top; $y -lt $region.Bottom; $y++) {
        for ($x = $region.Left; $x -lt $region.Right; $x++) {
            if ($bitmap.GetPixel($x, $y).A -gt 8) {
                $minX = [Math]::Min($minX, $x)
                $minY = [Math]::Min($minY, $y)
                $maxX = [Math]::Max($maxX, $x)
                $maxY = [Math]::Max($maxY, $y)
            }
        }
    }

    if ($maxX -lt 0) {
        return $region
    }

    return [System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1)
}

function Export-HeadPortrait([hashtable]$character) {
    $sourcePath = Join-Path $sourceRoot $character.source
    $outputPath = Join-Path $outputRoot $character.output
    $source = [System.Drawing.Bitmap]::FromFile($sourcePath)

    try {
        $bounds = Get-AlphaBounds $source
        $topHeight = [int][Math]::Round($bounds.Height * [double]$character.crop)
        $topRegion = [System.Drawing.Rectangle]::new($bounds.X, $bounds.Y, $bounds.Width, $topHeight)
        $topBounds = Get-AlphaBoundsInRect $source $topRegion
        $xPadding = [int][Math]::Round($topBounds.Width * [double]$character.xpad)
        $yPadding = [int][Math]::Round($bounds.Height * 0.035)
        $cropHeight = [int][Math]::Round($topBounds.Height + $yPadding)
        $cropX = [Math]::Max(0, $topBounds.X - $xPadding)
        $cropY = [Math]::Max(0, $bounds.Y - $yPadding)
        $cropRight = [Math]::Min($source.Width, $topBounds.Right + $xPadding)
        $cropBottom = [Math]::Min($source.Height, $cropY + $cropHeight)
        $cropRect = [System.Drawing.Rectangle]::new($cropX, $cropY, $cropRight - $cropX, $cropBottom - $cropY)

        $canvas = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $graphics = [System.Drawing.Graphics]::FromImage($canvas)
        $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
        $graphics.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
        $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

        $scale = [Math]::Min(456.0 / $cropRect.Width, 456.0 / $cropRect.Height)
        $drawWidth = [int][Math]::Round($cropRect.Width * $scale)
        $drawHeight = [int][Math]::Round($cropRect.Height * $scale)
        $destX = [int][Math]::Round((512 - $drawWidth) / 2)
        $destY = [int][Math]::Round((512 - $drawHeight) / 2)
        $destRect = [System.Drawing.Rectangle]::new($destX, $destY, $drawWidth, $drawHeight)

        $graphics.DrawImage($source, $destRect, $cropRect, [System.Drawing.GraphicsUnit]::Pixel)
        $graphics.Dispose()
        $canvas.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $canvas.Dispose()
        Write-Host "Exported $($character.output)"
    }
    finally {
        $source.Dispose()
    }
}

foreach ($character in $characters) {
    Export-HeadPortrait $character
}

$previewColumns = 5
$cell = 220
$previewWidth = $previewColumns * $cell
$previewHeight = 2 * ($cell + 38) + 44
$preview = [System.Drawing.Bitmap]::new($previewWidth, $previewHeight, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$previewGraphics = [System.Drawing.Graphics]::FromImage($preview)
$previewGraphics.Clear([System.Drawing.Color]::FromArgb(255, 28, 17, 12))
$previewGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$labelFont = [System.Drawing.Font]::new("Georgia", 13, [System.Drawing.FontStyle]::Bold)
$labelBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 255, 236, 188))

for ($i = 0; $i -lt $characters.Count; $i++) {
    $path = Join-Path $outputRoot $characters[$i].output
    $head = [System.Drawing.Bitmap]::FromFile($path)
    try {
        $col = $i % $previewColumns
        $row = [Math]::Floor($i / $previewColumns)
        $x = $col * $cell
        $y = 32 + $row * ($cell + 38)
        $previewGraphics.DrawImage($head, [System.Drawing.Rectangle]::new($x + 20, $y, 180, 180))
        $previewGraphics.DrawString($characters[$i].id, $labelFont, $labelBrush, $x + 18, $y + 186)
    }
    finally {
        $head.Dispose()
    }
}

$previewGraphics.Dispose()
$preview.Save((Join-Path $outputRoot "heads_preview.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$preview.Dispose()

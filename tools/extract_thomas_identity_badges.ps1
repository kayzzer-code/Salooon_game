param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
    [string]$SourcePath = ""
)

Add-Type -AssemblyName System.Drawing

if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    $SourcePath = Join-Path $ProjectRoot "assets\images\ui\identities\identity_thomas_hale_source_sheet.png"
}

$outputRoot = Join-Path $ProjectRoot "assets\images\ui\identities"
New-Item -ItemType Directory -Force -Path $outputRoot | Out-Null

$badges = @(
    @{ name = "identity_thomas_hale_sheriff.png"; rect = [System.Drawing.Rectangle]::new(50, 120, 660, 520) },
    @{ name = "identity_thomas_hale_outlaw.png"; rect = [System.Drawing.Rectangle]::new(720, 120, 660, 520) },
    @{ name = "identity_thomas_hale_citizen.png"; rect = [System.Drawing.Rectangle]::new(1400, 120, 640, 520) }
)

function Remove-GreenScreen([System.Drawing.Bitmap]$bitmap) {
    for ($y = 0; $y -lt $bitmap.Height; $y++) {
        for ($x = 0; $x -lt $bitmap.Width; $x++) {
            $pixel = $bitmap.GetPixel($x, $y)
            $isKey = $pixel.G -gt 150 -and $pixel.G -gt ($pixel.R + 45) -and $pixel.G -gt ($pixel.B + 45)
            $isSoftKey = $pixel.G -gt 110 -and $pixel.G -gt ($pixel.R + 25) -and $pixel.G -gt ($pixel.B + 25)

            if ($isKey) {
                $bitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
            }
            elseif ($isSoftKey) {
                $alpha = [Math]::Max(0, [Math]::Min(255, 255 - (($pixel.G - [Math]::Max($pixel.R, $pixel.B)) * 4)))
                $red = [Math]::Min(255, [int]($pixel.R * 1.08))
                $green = [Math]::Min($pixel.G, [Math]::Max($pixel.R, $pixel.B))
                $blue = [Math]::Min(255, [int]($pixel.B * 1.08))
                $bitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($alpha, $red, $green, $blue))
            }
        }
    }
}

function Get-AlphaBounds([System.Drawing.Bitmap]$bitmap) {
    $minX = $bitmap.Width
    $minY = $bitmap.Height
    $maxX = -1
    $maxY = -1

    for ($y = 0; $y -lt $bitmap.Height; $y++) {
        for ($x = 0; $x -lt $bitmap.Width; $x++) {
            if ($bitmap.GetPixel($x, $y).A -gt 8) {
                $minX = [Math]::Min($minX, $x)
                $minY = [Math]::Min($minY, $y)
                $maxX = [Math]::Max($maxX, $x)
                $maxY = [Math]::Max($maxY, $y)
            }
        }
    }

    if ($maxX -lt 0) {
        return [System.Drawing.Rectangle]::new(0, 0, $bitmap.Width, $bitmap.Height)
    }

    $padding = 8
    $minX = [Math]::Max(0, $minX - $padding)
    $minY = [Math]::Max(0, $minY - $padding)
    $maxX = [Math]::Min($bitmap.Width - 1, $maxX + $padding)
    $maxY = [Math]::Min($bitmap.Height - 1, $maxY + $padding)
    return [System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1)
}

function Export-Badge([System.Drawing.Bitmap]$source, [hashtable]$badge) {
    $crop = [System.Drawing.Bitmap]::new($badge.rect.Width, $badge.rect.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($crop)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.DrawImage(
        $source,
        [System.Drawing.Rectangle]::new(0, 0, $badge.rect.Width, $badge.rect.Height),
        $badge.rect,
        [System.Drawing.GraphicsUnit]::Pixel
    )
    $graphics.Dispose()

    Remove-GreenScreen $crop
    $bounds = Get-AlphaBounds $crop

    $canvas = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $canvasGraphics = [System.Drawing.Graphics]::FromImage($canvas)
    $canvasGraphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $canvasGraphics.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    $canvasGraphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $canvasGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $canvasGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $canvasGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    $scale = [Math]::Min(480.0 / $bounds.Width, 420.0 / $bounds.Height)
    $drawWidth = [int][Math]::Round($bounds.Width * $scale)
    $drawHeight = [int][Math]::Round($bounds.Height * $scale)
    $destRect = [System.Drawing.Rectangle]::new(
        [int][Math]::Round((512 - $drawWidth) / 2),
        [int][Math]::Round((512 - $drawHeight) / 2),
        $drawWidth,
        $drawHeight
    )

    $canvasGraphics.DrawImage($crop, $destRect, $bounds, [System.Drawing.GraphicsUnit]::Pixel)
    $canvasGraphics.Dispose()

    $outputPath = Join-Path $outputRoot $badge.name
    $canvas.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.Dispose()
    $crop.Dispose()
    Write-Host "Exported $($badge.name)"
}

$source = [System.Drawing.Bitmap]::FromFile($SourcePath)
try {
    foreach ($badge in $badges) {
        Export-Badge $source $badge
    }
}
finally {
    $source.Dispose()
}

$preview = [System.Drawing.Bitmap]::new(1200, 430, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$previewGraphics = [System.Drawing.Graphics]::FromImage($preview)
$previewGraphics.Clear([System.Drawing.Color]::FromArgb(255, 27, 15, 10))
$previewGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic

for ($i = 0; $i -lt $badges.Count; $i++) {
    $path = Join-Path $outputRoot $badges[$i].name
    $image = [System.Drawing.Bitmap]::FromFile($path)
    try {
        $previewGraphics.DrawImage($image, [System.Drawing.Rectangle]::new(40 + $i * 390, 20, 340, 340))
    }
    finally {
        $image.Dispose()
    }
}

$previewGraphics.Dispose()
$preview.Save((Join-Path $outputRoot "identity_thomas_hale_preview.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$preview.Dispose()

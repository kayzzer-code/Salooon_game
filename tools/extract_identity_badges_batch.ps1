param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

Add-Type -AssemblyName System.Drawing

$outputRoot = Join-Path $ProjectRoot "assets\images\ui\identities"
$sourceRoot = Join-Path $outputRoot "source_sheets"
New-Item -ItemType Directory -Force -Path $outputRoot | Out-Null

$charactersToExtract = @(
    "adele_moreau",
    "emile_renard",
    "bastien_corbeau",
    "victor_knox",
    "noe_bellamy",
    "malo_vance",
    "iris_valois",
    "livia_hart",
    "samuel_flint"
)

$previewCharacters = @(
    @{ slug = "adele_moreau"; label = "Adele Moreau" },
    @{ slug = "emile_renard"; label = "Emile Renard" },
    @{ slug = "bastien_corbeau"; label = "Bastien Corbeau" },
    @{ slug = "victor_knox"; label = "Victor Knox" },
    @{ slug = "noe_bellamy"; label = "Noe Bellamy" },
    @{ slug = "malo_vance"; label = "Malo Vance" },
    @{ slug = "iris_valois"; label = "Iris Valois" },
    @{ slug = "thomas_hale"; label = "Thomas Hale" },
    @{ slug = "livia_hart"; label = "Livia Hart" },
    @{ slug = "samuel_flint"; label = "Samuel Flint" }
)

$roles = @("sheriff", "outlaw", "citizen")
$roleLabels = @{
    sheriff = "Sherif"
    outlaw = "Hors-la-loi"
    citizen = "Citoyen"
}

function Remove-GreenScreen([System.Drawing.Bitmap]$bitmap) {
    for ($y = 0; $y -lt $bitmap.Height; $y++) {
        for ($x = 0; $x -lt $bitmap.Width; $x++) {
            $pixel = $bitmap.GetPixel($x, $y)
            $greenDominance = $pixel.G - [Math]::Max($pixel.R, $pixel.B)
            $isKey = $pixel.G -gt 145 -and $greenDominance -gt 42
            $isSoftKey = $pixel.G -gt 105 -and $greenDominance -gt 22

            if ($isKey) {
                $bitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
            }
            elseif ($isSoftKey) {
                $alpha = [Math]::Max(0, [Math]::Min(255, 255 - ($greenDominance * 5)))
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

    $padding = 10
    $minX = [Math]::Max(0, $minX - $padding)
    $minY = [Math]::Max(0, $minY - $padding)
    $maxX = [Math]::Min($bitmap.Width - 1, $maxX + $padding)
    $maxY = [Math]::Min($bitmap.Height - 1, $maxY + $padding)
    return [System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1)
}

function Keep-LargestAlphaComponent([System.Drawing.Bitmap]$bitmap) {
    $width = $bitmap.Width
    $height = $bitmap.Height
    $visited = New-Object 'bool[]' ($width * $height)
    $components = [System.Collections.Generic.List[object]]::new()

    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            $index = ($y * $width) + $x
            if ($visited[$index]) {
                continue
            }

            $visited[$index] = $true
            if ($bitmap.GetPixel($x, $y).A -le 8) {
                continue
            }

            $queue = [System.Collections.Generic.Queue[int]]::new()
            $pixels = [System.Collections.Generic.List[int]]::new()
            $queue.Enqueue($index)

            while ($queue.Count -gt 0) {
                $current = $queue.Dequeue()
                $pixels.Add($current)
                $cx = $current % $width
                $cy = [int][Math]::Floor($current / $width)

                $neighbors = @(
                    @{ x = $cx - 1; y = $cy },
                    @{ x = $cx + 1; y = $cy },
                    @{ x = $cx; y = $cy - 1 },
                    @{ x = $cx; y = $cy + 1 }
                )

                foreach ($neighbor in $neighbors) {
                    if ($neighbor.x -lt 0 -or $neighbor.x -ge $width -or $neighbor.y -lt 0 -or $neighbor.y -ge $height) {
                        continue
                    }

                    $neighborIndex = ($neighbor.y * $width) + $neighbor.x
                    if ($visited[$neighborIndex]) {
                        continue
                    }

                    $visited[$neighborIndex] = $true
                    if ($bitmap.GetPixel($neighbor.x, $neighbor.y).A -gt 8) {
                        $queue.Enqueue($neighborIndex)
                    }
                }
            }

            $components.Add($pixels)
        }
    }

    if ($components.Count -le 1) {
        return
    }

    $largest = $components[0]
    foreach ($component in $components) {
        if ($component.Count -gt $largest.Count) {
            $largest = $component
        }
    }

    foreach ($component in $components) {
        if ([object]::ReferenceEquals($component, $largest)) {
            continue
        }

        foreach ($pixelIndex in $component) {
            $px = $pixelIndex % $width
            $py = [int][Math]::Floor($pixelIndex / $width)
            $bitmap.SetPixel($px, $py, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
        }
    }
}

function Export-IdentityBadge([System.Drawing.Bitmap]$source, [string]$slug, [string]$role, [int]$index) {
    $thirdWidth = $source.Width / 3.0
    $overlap = [int][Math]::Round($source.Width * 0.085)
    $sourceX = [int][Math]::Max(0, [Math]::Round(($index * $thirdWidth) - $overlap))
    $sourceEnd = if ($index -eq 2) {
        $source.Width
    }
    else {
        [int][Math]::Min($source.Width, [Math]::Round((($index + 1) * $thirdWidth) + $overlap))
    }
    $cropWidth = $sourceEnd - $sourceX
    $cropRect = [System.Drawing.Rectangle]::new($sourceX, 0, $cropWidth, $source.Height)

    $crop = [System.Drawing.Bitmap]::new($cropRect.Width, $cropRect.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($crop)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.DrawImage(
        $source,
        [System.Drawing.Rectangle]::new(0, 0, $cropRect.Width, $cropRect.Height),
        $cropRect,
        [System.Drawing.GraphicsUnit]::Pixel
    )
    $graphics.Dispose()

    Remove-GreenScreen $crop
    Keep-LargestAlphaComponent $crop
    $bounds = Get-AlphaBounds $crop

    $canvas = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $canvasGraphics = [System.Drawing.Graphics]::FromImage($canvas)
    $canvasGraphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $canvasGraphics.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    $canvasGraphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $canvasGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $canvasGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $canvasGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    $scale = [Math]::Min(484.0 / $bounds.Width, 430.0 / $bounds.Height)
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

    $outputPath = Join-Path $outputRoot ("identity_{0}_{1}.png" -f $slug, $role)
    $canvas.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.Dispose()
    $crop.Dispose()
    Write-Host "Exported $(Split-Path $outputPath -Leaf)"
}

foreach ($slug in $charactersToExtract) {
    $sourcePath = Join-Path $sourceRoot ("identity_{0}_source_sheet.png" -f $slug)
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        Write-Warning "Missing source sheet: $sourcePath"
        continue
    }

    $source = [System.Drawing.Bitmap]::FromFile($sourcePath)
    try {
        for ($i = 0; $i -lt $roles.Count; $i++) {
            Export-IdentityBadge $source $slug $roles[$i] $i
        }
    }
    finally {
        $source.Dispose()
    }
}

$cellWidth = 310
$cellHeight = 215
$labelHeight = 28
$cols = 3
$rows = $previewCharacters.Count
$previewWidth = ($cellWidth * $cols) + 80
$previewHeight = ($cellHeight * $rows) + 90
$preview = [System.Drawing.Bitmap]::new($previewWidth, $previewHeight, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$previewGraphics = [System.Drawing.Graphics]::FromImage($preview)
$previewGraphics.Clear([System.Drawing.Color]::FromArgb(255, 29, 18, 13))
$previewGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$previewGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

$titleFont = [System.Drawing.Font]::new("Georgia", 18, [System.Drawing.FontStyle]::Bold)
$labelFont = [System.Drawing.Font]::new("Georgia", 12, [System.Drawing.FontStyle]::Regular)
$brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 246, 218, 151))
$mutedBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(210, 224, 189, 127))

$previewGraphics.DrawString("Saloon Shadows - Identity Badges", $titleFont, $brush, 30, 20)

for ($row = 0; $row -lt $previewCharacters.Count; $row++) {
    $character = $previewCharacters[$row]
    for ($col = 0; $col -lt $roles.Count; $col++) {
        $role = $roles[$col]
        $x = 35 + ($col * $cellWidth)
        $y = 65 + ($row * $cellHeight)
        $path = Join-Path $outputRoot ("identity_{0}_{1}.png" -f $character.slug, $role)

        if (Test-Path -LiteralPath $path) {
            $image = [System.Drawing.Bitmap]::FromFile($path)
            try {
                $previewGraphics.DrawImage($image, [System.Drawing.Rectangle]::new($x + 28, $y, 240, 170))
            }
            finally {
                $image.Dispose()
            }
        }

        $caption = "{0} - {1}" -f $character.label, $roleLabels[$role]
        $previewGraphics.DrawString($caption, $labelFont, $mutedBrush, $x + 18, $y + 174)
    }
}

$titleFont.Dispose()
$labelFont.Dispose()
$brush.Dispose()
$mutedBrush.Dispose()
$previewGraphics.Dispose()
$preview.Save((Join-Path $outputRoot "identity_all_preview.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$preview.Dispose()

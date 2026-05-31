param(
    [string]$SourcePath = "",
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

Add-Type -AssemblyName System.Drawing

if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    $SourcePath = Join-Path $ProjectRoot "assets\images\ui\role_action_assets_source_v2.png"
}

$rolesDir = Join-Path $ProjectRoot "assets\images\ui\roles"
$actionsDir = Join-Path $ProjectRoot "assets\images\ui\actions"
New-Item -ItemType Directory -Force -Path $rolesDir, $actionsDir | Out-Null

function Get-Luma([System.Drawing.Color]$color) {
    return 0.2126 * $color.R + 0.7152 * $color.G + 0.0722 * $color.B
}

function Test-BackgroundCandidate([System.Drawing.Color]$color, [int]$maxLuma) {
    if ($color.A -eq 0) {
        return $true
    }

    $luma = Get-Luma $color
    if ($luma -gt $maxLuma) {
        return $false
    }

    $maxChannel = [Math]::Max($color.R, [Math]::Max($color.G, $color.B))
    $minChannel = [Math]::Min($color.R, [Math]::Min($color.G, $color.B))
    return (($maxChannel - $minChannel) -lt 46 -or $luma -lt 40)
}

function Clear-ConnectedBackground([System.Drawing.Bitmap]$bitmap, [int]$maxLuma) {
    $width = $bitmap.Width
    $height = $bitmap.Height
    $visited = New-Object "bool[]" ($width * $height)
    $queue = [System.Collections.Generic.Queue[int]]::new()

    function Add-Seed([int]$x, [int]$y) {
        if ($x -lt 0 -or $x -ge $width -or $y -lt 0 -or $y -ge $height) {
            return
        }

        $index = $y * $width + $x
        if ($visited[$index]) {
            return
        }

        if (Test-BackgroundCandidate $bitmap.GetPixel($x, $y) $maxLuma) {
            $visited[$index] = $true
            $queue.Enqueue($index)
        }
    }

    for ($x = 0; $x -lt $width; $x++) {
        Add-Seed $x 0
        Add-Seed $x ($height - 1)
    }

    for ($y = 0; $y -lt $height; $y++) {
        Add-Seed 0 $y
        Add-Seed ($width - 1) $y
    }

    while ($queue.Count -gt 0) {
        $index = $queue.Dequeue()
        $x = $index % $width
        $y = [Math]::Floor($index / $width)
        Add-Seed ($x + 1) $y
        Add-Seed ($x - 1) $y
        Add-Seed $x ($y + 1)
        Add-Seed $x ($y - 1)
    }

    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            if ($visited[$y * $width + $x]) {
                $bitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
            }
        }
    }
}

function Trim-TransparentPixels([System.Drawing.Bitmap]$bitmap, [int]$padding) {
    $width = $bitmap.Width
    $height = $bitmap.Height
    $minX = $width
    $minY = $height
    $maxX = -1
    $maxY = -1

    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            if ($bitmap.GetPixel($x, $y).A -gt 8) {
                $minX = [Math]::Min($minX, $x)
                $minY = [Math]::Min($minY, $y)
                $maxX = [Math]::Max($maxX, $x)
                $maxY = [Math]::Max($maxY, $y)
            }
        }
    }

    if ($maxX -lt 0) {
        return $bitmap
    }

    $minX = [Math]::Max(0, $minX - $padding)
    $minY = [Math]::Max(0, $minY - $padding)
    $maxX = [Math]::Min($width - 1, $maxX + $padding)
    $maxY = [Math]::Min($height - 1, $maxY + $padding)

    $rect = [System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1)
    $trimmed = [System.Drawing.Bitmap]::new($rect.Width, $rect.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($trimmed)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.DrawImage(
        $bitmap,
        [System.Drawing.Rectangle]::new(0, 0, $rect.Width, $rect.Height),
        $rect,
        [System.Drawing.GraphicsUnit]::Pixel
    )
    $graphics.Dispose()
    $bitmap.Dispose()
    return $trimmed
}

function Export-Cutout(
    [System.Drawing.Bitmap]$source,
    [string]$name,
    [System.Drawing.Rectangle]$rect,
    [string]$outputPath,
    [int]$backgroundLuma,
    [int]$padding
) {
    $bitmap = [System.Drawing.Bitmap]::new($rect.Width, $rect.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.DrawImage(
        $source,
        [System.Drawing.Rectangle]::new(0, 0, $rect.Width, $rect.Height),
        $rect,
        [System.Drawing.GraphicsUnit]::Pixel
    )
    $graphics.Dispose()

    Clear-ConnectedBackground $bitmap $backgroundLuma
    $bitmap = Trim-TransparentPixels $bitmap $padding
    $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    Write-Host "Exported $name -> $outputPath"
}

$source = [System.Drawing.Bitmap]::FromFile($SourcePath)
try {
    Export-Cutout $source "role_sheriff_badge_v2" ([System.Drawing.Rectangle]::new(34, 96, 302, 132)) (Join-Path $rolesDir "role_sheriff_badge_v2.png") 72 8
    Export-Cutout $source "role_outlaw_badge_v2" ([System.Drawing.Rectangle]::new(464, 94, 370, 138)) (Join-Path $rolesDir "role_outlaw_badge_v2.png") 72 8
    Export-Cutout $source "role_citizen_badge_v2" ([System.Drawing.Rectangle]::new(892, 100, 350, 132)) (Join-Path $rolesDir "role_citizen_badge_v2.png") 72 8
    Export-Cutout $source "role_dead_badge_v2" ([System.Drawing.Rectangle]::new(1220, 95, 450, 140)) (Join-Path $rolesDir "role_dead_badge_v2.png") 80 8

    Export-Cutout $source "action_shoot_v2" ([System.Drawing.Rectangle]::new(20, 682, 174, 158)) (Join-Path $actionsDir "action_shoot_v2.png") 70 5
    Export-Cutout $source "action_ask_role_v2" ([System.Drawing.Rectangle]::new(585, 682, 174, 158)) (Join-Path $actionsDir "action_ask_role_v2.png") 70 5
    Export-Cutout $source "action_spare_v2" ([System.Drawing.Rectangle]::new(1130, 682, 174, 158)) (Join-Path $actionsDir "action_spare_v2.png") 70 5
}
finally {
    $source.Dispose()
}

# Menggambar logo crew (assets/crew/logos.png): satu gambar berisi 4 x 3 logo putih 256 piksel, diwarnai di game.
# Cara menjalankan: powershell -File tools/make_crew_logos.ps1. Urutannya sama dengan Config/Crew (Logos); tambah logo baru di
# akhir, unggah gambarnya, lalu ganti id di sana. Bentuk ditulis di kotak 100 x 100; F0 = bentuk di dalam bentuk menjadi lubang.
Add-Type -AssemblyName PresentationCore, WindowsBase

$star = 'F1 M' + ((0..9 | ForEach-Object {
	$radius = if ($_ % 2) { 20 } else { 48 }
	$angle = [math]::PI * ($_ / 5 - 0.5)
	('{0:0.0},{1:0.0}' -f (50 + $radius * [math]::Cos($angle)), (54 + $radius * [math]::Sin($angle)))
}) -join ' L') + ' Z'
$sword = 'F1 M50,-14 L58,2 L58,72 L42,72 L42,2 Z M31,72 H69 V81 H31 Z M45,81 H55 V98 H45 Z M42,102 A8,8 0 1 1 58,102 A8,8 0 1 1 42,102 Z'

$logos = @(
	, @('F1 M8,74 L8,26 L30,48 L50,12 L70,48 L92,26 L92,74 Z M8,80 H92 V90 H8 Z') # mahkota
	, @('F0 M50,6 C23,6 8,25 8,48 C8,62 15,71 25,76 V92 H75 V76 C85,71 92,62 92,48 C92,25 77,6 50,6 Z M23,49 A11,12 0 1 0 45,49 A11,12 0 1 0 23,49 Z M55,49 A11,12 0 1 0 77,49 A11,12 0 1 0 55,49 Z M50,60 L57,72 H43 Z M36,80 H40 V92 H36 Z M48,80 H52 V92 H48 Z M60,80 H64 V92 H60 Z') # tengkorak
	, @('F1 M60,2 L16,56 L45,56 L36,98 L84,40 L55,40 Z') # petir
	, @($star)
	, @('F0 M54,2 C58,22 86,38 86,64 C86,85 70,98 50,98 C30,98 14,85 14,64 C14,49 22,41 29,30 C31,41 35,46 42,47 C37,30 42,13 54,2 Z M50,90 C39,90 33,83 33,74 C33,63 44,60 51,46 C56,60 67,63 67,74 C67,83 61,90 50,90 Z') # api
	, @("R45 $sword", "R-45 $sword") # pedang bersilang
	, @('F0 M10,50 A40,40 0 1 0 90,50 A40,40 0 1 0 10,50 Z M20,50 A30,30 0 1 0 80,50 A30,30 0 1 0 20,50 Z', 'F1 M46,0 H54 V32 H46 Z M46,68 H54 V100 H46 Z M0,46 H32 V54 H0 Z M68,46 H100 V54 H68 Z M44,50 A6,6 0 1 0 56,50 A6,6 0 1 0 44,50 Z') # bidikan
	, @('F1 M26,12 H44 L31,36 H5 Z M50,14 L64,36 H36 Z M56,12 H74 L95,36 H69 Z M6,42 H30 L45,86 Z M36,42 H64 L50,94 Z M70,42 H94 L55,86 Z') # permata
	, @('F1 M50,4 C58,22 92,40 92,62 C92,76 82,83 71,83 C63,83 57,79 54,74 C55,83 59,91 67,96 H33 C41,91 45,83 46,74 C43,79 37,83 29,83 C18,83 8,76 8,62 C8,40 42,22 50,4 Z') # sekop
	, @('F0 M50,4 C26,4 14,22 14,46 V96 L26,86 L38,96 L50,86 L62,96 L74,86 L86,96 V46 C86,22 74,4 50,4 Z M28,42 A8,11 0 1 0 44,42 A8,11 0 1 0 28,42 Z M56,42 A8,11 0 1 0 72,42 A8,11 0 1 0 56,42 Z') # hantu
	, @('F0 M2,50 C18,22 35,14 50,14 C65,14 82,22 98,50 C82,78 65,86 50,86 C35,86 18,78 2,50 Z M25,50 A25,25 0 1 0 75,50 A25,25 0 1 0 25,50 Z M37,50 A13,13 0 1 0 63,50 A13,13 0 1 0 37,50 Z') # mata
	, @('F1 M50,46 C66,46 86,68 82,82 C79,95 64,90 50,90 C36,90 21,95 18,82 C14,68 34,46 50,46 Z M27,24 A10,15 0 1 0 47,24 A10,15 0 1 0 27,24 Z M53,24 A10,15 0 1 0 73,24 A10,15 0 1 0 53,24 Z M4,47 A9,13 0 1 0 22,47 A9,13 0 1 0 4,47 Z M78,47 A9,13 0 1 0 96,47 A9,13 0 1 0 78,47 Z') # cakar
)

$cell, $margin = 256, 24
$visual = New-Object System.Windows.Media.DrawingVisual
$context = $visual.RenderOpen()
for ($index = 0; $index -lt $logos.Count; $index++) {
	foreach ($path in $logos[$index]) {
		$group = New-Object System.Windows.Media.TransformGroup
		if ($path -match '^R(-?\d+) (.*)$') {
			$path = $Matches[2]
			$group.Children.Add((New-Object System.Windows.Media.ScaleTransform(0.98, 0.98, 50, 50)))
			$group.Children.Add((New-Object System.Windows.Media.RotateTransform([double]$Matches[1], 50, 50)))
		}
		$scale = ($cell - 2 * $margin) / 100
		$group.Children.Add((New-Object System.Windows.Media.ScaleTransform($scale, $scale)))
		$group.Children.Add((New-Object System.Windows.Media.TranslateTransform((($index % 4) * $cell + $margin), ([math]::Floor($index / 4) * $cell + $margin))))
		$geometry = [System.Windows.Media.Geometry]::Parse($path).Clone()
		$geometry.Transform = $group
		$context.DrawGeometry([System.Windows.Media.Brushes]::White, $null, $geometry)
	}
}
$context.Close()
$bitmap = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(1024, 768, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
$bitmap.Render($visual)
$encoder = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
$encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
$file = [System.IO.File]::Create((Join-Path $PSScriptRoot '..\assets\crew\logos.png'))
$encoder.Save($file)
$file.Close()

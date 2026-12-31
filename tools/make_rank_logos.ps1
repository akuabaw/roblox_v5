# Menggambar logo rank dari rank_logos.html lewat Chrome ke assets/ranks. PNG 512 per rank (Gold.png tanpa angka, Gold1.png sampai Gold3.png per
# divisi) dan lembar 4 x 2 berkotak 256 piksel (logos.png tanpa angka, logos1.png sampai logos3.png per divisi; Overlord ada di semuanya).
# effects.png = siluet dan bahan efek putih yang digerakkan dan diwarnai ReplicatedStorage/RankLogo.
# Cara menjalankan: powershell -File tools/make_rank_logos.ps1
Add-Type -AssemblyName System.Drawing
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$out = (Resolve-Path (Join-Path $PSScriptRoot '..\assets\ranks')).Path
$page = ([uri](Join-Path $PSScriptRoot 'rank_logos.html')).AbsoluteUri
$chromeProfile = Join-Path $env:TEMP 'rank_logos_chrome'

function Export-Logo($mode, $size, $file) {
	if (Test-Path $file) { Remove-Item $file }
	Start-Process $chrome -Wait -ArgumentList '--headless', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', '--default-background-color=00000000', "--user-data-dir=`"$chromeProfile`"", "--window-size=$size", "`"--screenshot=$file`"", "`"$page#$mode`""
	if (-not (Test-Path $file)) { throw "Gagal membuat $file" }
}

Export-Logo 'preview' '1280,860' (Join-Path $out 'preview.png')
Export-Logo 'divisions' '1920,960' (Join-Path $out 'preview_divisions.png')
Export-Logo 'sheet' '1024,512' (Join-Path $out 'logos.png')
1..3 | ForEach-Object { Export-Logo "sheet-$_" '1024,512' (Join-Path $out "logos$_.png") }
Export-Logo 'effects' '1024,1024' (Join-Path $out 'effects.png')

# Semua logo 512 digambar sekali lalu dipotong
$all = Join-Path $env:TEMP 'rank_logos_all.png'
Export-Logo 'all' '4096,2048' $all
$sheet = New-Object System.Drawing.Bitmap $all
$ranks = 'Iron', 'Bronze', 'Silver', 'Gold', 'Platinum', 'Diamond', 'Phantom', 'Overlord'
for ($index = 0; $index -lt $ranks.Count; $index++) {
	foreach ($division in 0..3) {
		if ($division -gt 0 -and $ranks[$index] -eq 'Overlord') { continue }
		$suffix = if ($division) { $division } else { '' }
		$cell = New-Object System.Drawing.Rectangle ($index * 512), ($division * 512), 512, 512
		$logo = $sheet.Clone($cell, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
		$logo.Save((Join-Path $out "$($ranks[$index])$suffix.png"), [System.Drawing.Imaging.ImageFormat]::Png)
		$logo.Dispose()
	}
}
$sheet.Dispose()
Remove-Item $all

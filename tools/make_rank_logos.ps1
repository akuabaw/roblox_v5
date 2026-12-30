# Menggambar logo rank dari rank_logos.html lewat Chrome: assets/ranks/logos.png (lembar 4 x 2, kotak 256 piksel) dan satu PNG 512 per rank.
# Cara menjalankan: powershell -File tools/make_rank_logos.ps1
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$out = (Resolve-Path (Join-Path $PSScriptRoot '..\assets\ranks')).Path
$page = ([uri](Join-Path $PSScriptRoot 'rank_logos.html')).AbsoluteUri
$chromeProfile = Join-Path $env:TEMP 'rank_logos_chrome'

function Export-Logo($mode, $size, $name) {
	$file = Join-Path $out $name
	if (Test-Path $file) { Remove-Item $file }
	Start-Process $chrome -Wait -ArgumentList '--headless', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', '--default-background-color=00000000', "--user-data-dir=`"$chromeProfile`"", "--window-size=$size", "`"--screenshot=$file`"", "`"$page#$mode`""
	if (-not (Test-Path $file)) { throw "Gagal membuat $name" }
}

Export-Logo 'sheet' '1024,512' 'logos.png'
Export-Logo 'preview' '1280,860' 'preview.png'
$index = 0
foreach ($rank in 'Iron', 'Bronze', 'Silver', 'Gold', 'Platinum', 'Diamond', 'Phantom', 'Overlord') {
	Export-Logo $index '512,512' "$rank.png"
	$index++
}

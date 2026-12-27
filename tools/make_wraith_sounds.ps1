# Membuat WraithShot.wav dan WraithEcho.wav dari rekaman assets/sounds/wraith.mp3 (file asli tidak diubah).
# Jalankan: powershell -ExecutionPolicy Bypass -File tools\make_wraith_sounds.ps1 -Ffmpeg <path ffmpeg.exe>
param([Parameter(Mandatory)][string]$Ffmpeg)
$ErrorActionPreference = 'Stop'
$dir = Join-Path (Split-Path $PSScriptRoot) 'assets\sounds'
$source = "$dir\wraith.mp3"

# Letusan: buang jeda 84 ms di awal supaya tepat saat menembak, lalu samakan kerasnya dengan senjata lain
& $Ffmpeg -v error -y -i $source -af 'pan=mono|c0=0.5*c0+0.5*c1,atrim=start=0.084:end=0.75,asetpts=PTS-STARTPTS,volume=9dB,alimiter=limit=0.95:attack=1:release=40:level=0:latency=1,afade=t=out:st=0.5:d=0.16' -ar 44100 -c:a pcm_s16le "$dir\WraithShot.wav"
if ($LASTEXITCODE) { throw 'WraithShot gagal' }

# Echo: letusan yang sama dipantulkan ke ruang terbuka buatan (derau yang meluruh), jadi satu ekor halus tanpa ketukan
$room = "aevalsrc='(random(0)*2-1)*min(1,t/0.004)*(exp(-t/0.12)+0.35*exp(-t/0.4))':s=44100:d=2"
& $Ffmpeg -v error -y -i $source -f lavfi -i $room -filter_complex '[0:a]pan=mono|c0=0.5*c0+0.5*c1,atrim=start=0.084:end=0.75,asetpts=PTS-STARTPTS,aresample=44100,apad=pad_dur=1.6[dry];[dry][1:a]afir=gtype=gn,highpass=f=60,lowpass=f=1600,loudnorm=I=-17:TP=-1:LRA=20,aresample=44100,atrim=end=2.2,afade=t=out:st=1.7:d=0.5' -ar 44100 -c:a pcm_s16le "$dir\WraithEcho.wav"
if ($LASTEXITCODE) { throw 'WraithEcho gagal' }

# Membuat semua suara game dari nol (sintesis, tanpa rekaman) ke assets/sounds.
# Jalankan: powershell -ExecutionPolicy Bypass -File tools\make_sounds.ps1
$ErrorActionPreference = 'Stop'
$out = Join-Path (Split-Path $PSScriptRoot) 'assets\sounds'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public class Synth {
	const int Rate = 44100;
	readonly Random random;
	double[] mix;

	public Synth(double seconds, int seed) {
		mix = new double[(int)(seconds * Rate)];
		random = new Random(seed); // seed tetap: hasil selalu sama
	}

	static double Envelope(double t, double attack, double decay) {
		return (t < attack ? t / attack : 1) * Math.Exp(-Math.Max(0, t - attack) / decay);
	}

	// Derau tersaring; cutoff meluncur dari lowFrom ke lowTo seperti ledakan yang mereda
	public Synth Noise(double at, double amp, double attack, double decay, double high, double lowFrom, double lowTo) {
		double l1 = 0, l2 = 0, h1 = 0, h2 = 0;
		for (int i = (int)(at * Rate); i < mix.Length; i++) {
			double t = i / (double)Rate - at;
			double e = Envelope(t, attack, decay);
			if (t > attack && e < 1e-5) break;
			double low = lowTo + (lowFrom - lowTo) * Math.Exp(-t / decay);
			double a = 1 - Math.Exp(-2 * Math.PI * low / Rate), b = 1 - Math.Exp(-2 * Math.PI * high / Rate);
			double x = random.NextDouble() * 2 - 1;
			l1 += a * (x - l1); l2 += a * (l1 - l2);
			h1 += b * (l2 - h1); h2 += b * (l2 - h1 - h2);
			// Derau yang disaring sempit jadi pelan, kembalikan levelnya
			mix[i] += (l2 - h1 - h2) * e * amp * Math.Sqrt(Rate / 2.0 / low);
		}
		return this;
	}

	// Nada yang meluncur turun: hentakan tekanan, tumit, pukulan tumpul
	public Synth Thump(double at, double amp, double from, double to, double glide, double decay) {
		double phase = 0;
		for (int i = (int)(at * Rate); i < mix.Length; i++) {
			double t = i / (double)Rate - at;
			phase += 2 * Math.PI * (to + (from - to) * Math.Exp(-t / glide)) / Rate;
			mix[i] += Math.Sin(phase) * Envelope(t, 0.001, decay) * amp;
		}
		return this;
	}

	// Dentang logam/plastik: beberapa nada tak harmonis; nada tinggi mati lebih dulu
	public Synth Clack(double at, double amp, double pitch, double decay) {
		double[] ratios = { 1, 1.58, 2.24, 2.92, 4.17 };
		foreach (double ratio in ratios) {
			double f = pitch * ratio * (0.98 + random.NextDouble() * 0.04), phase = random.NextDouble() * 6.28;
			for (int i = (int)(at * Rate); i < mix.Length; i++) {
				double t = i / (double)Rate - at;
				mix[i] += Math.Sin(phase + 2 * Math.PI * f * t) * Envelope(t, 0.0004, decay / ratio) * amp / ratio * 0.6;
			}
		}
		return Noise(at, amp * 0.7, 0.0003, 0.004, 1200, 9000, 5000);
	}

	// Benturan logam kering: banyak getaran acak yang cepat mati, jadi tidak terdengar bernada seperti Clack
	public Synth Click(double at, double amp, double low, double high, double decay) {
		const int count = 160;
		for (int n = 0; n < count; n++) {
			double f = low * Math.Pow(high / low, random.NextDouble()), phase = random.NextDouble() * 6.28;
			double gain = amp * (0.3 + random.NextDouble()) * 2 / Math.Sqrt(count);
			double d = decay * Math.Sqrt(low / f) * (0.5 + random.NextDouble());
			for (int i = (int)((at + random.NextDouble() * 0.0015) * Rate), end = Math.Min(mix.Length, i + (int)(d * 9 * Rate)), start = i; i < end; i++) {
				double t = (i - start) / (double)Rate;
				mix[i] += Math.Sin(phase + 2 * Math.PI * f * t) * Envelope(t, 0.0002, d) * gain;
			}
		}
		return Noise(at, amp * 0.8, 0.0002, 0.0015, 2000, 14000, 9000);
	}

	public void Save(string path, double drive, double peak) {
		double max = 0;
		foreach (double v in mix) max = Math.Max(max, Math.Abs(v));
		double top = Math.Tanh(drive);
		int fade = (int)(0.03 * Rate);
		using (BinaryWriter w = new BinaryWriter(File.Create(path))) {
			w.Write("RIFF".ToCharArray()); w.Write(36 + mix.Length * 2); w.Write("WAVEfmt ".ToCharArray());
			w.Write(16); w.Write((short)1); w.Write((short)1); w.Write(Rate); w.Write(Rate * 2); w.Write((short)2); w.Write((short)16);
			w.Write("data".ToCharArray()); w.Write(mix.Length * 2);
			for (int i = 0; i < mix.Length; i++) {
				double v = Math.Tanh(mix[i] / max * drive) / top * peak * Math.Min(1, (mix.Length - 1 - i) / (double)fade);
				w.Write((short)(v * 32767));
			}
		}
	}
}
'@

# Tembakan: ledakan saja, tanpa pantulan, nada rendah, atau bunyi mekanik yang terasa bergetar
[Synth]::new(0.7, 11).
	Noise(0, 1.2, 0.0002, 0.006, 1500, 14000, 7000).
	Noise(0, 1.3, 0.0008, 0.07, 70, 5500, 500).
	Noise(0.005, 0.25, 0.01, 0.13, 100, 1800, 400).
	Save("$out\RifleShot.wav", 2.6, 0.95)

[Synth]::new(0.5, 23).
	Noise(0, 1.2, 0.0002, 0.005, 1800, 13000, 7000).
	Noise(0, 1.1, 0.0006, 0.04, 150, 5000, 800).
	Noise(0.005, 0.2, 0.008, 0.08, 200, 2000, 600).
	Save("$out\PistolShot.wav", 2.2, 0.95)

# Ledakan dari jauh: satu ekor halus yang mereda, awalnya lembut supaya menyatu di belakang letusan
[Synth]::new(2.2, 37).
	Noise(0, 1, 0.012, 0.12, 60, 1600, 350).
	Noise(0.02, 0.4, 0.06, 0.38, 60, 900, 250).
	Save("$out\ShotEcho.wav", 1.6, 0.9)

# Reload: magazin masuk (dua klik dan gesekan), lalu kait mengunci (klik kecil naik ke hentakan akhir)
[Synth]::new(0.48, 53).
	Click(0, 1, 700, 13000, 0.013).
	Noise(0, 0.5, 0.0004, 0.012, 600, 9000, 4000).
	Click(0.032, 0.85, 700, 8500, 0.012).
	Noise(0.07, 0.6, 0.035, 0.012, 600, 6000, 3500).
	Click(0.105, 0.45, 800, 9000, 0.009).
	Click(0.215, 0.3, 1200, 14000, 0.007).
	Click(0.25, 0.6, 700, 11000, 0.011).
	Click(0.3, 0.6, 900, 14000, 0.011).
	Click(0.345, 1.1, 500, 13000, 0.017).
	Noise(0.345, 0.6, 0.0004, 0.018, 350, 14000, 6000).
	Save("$out\Reload.wav", 1.6, 0.9)

# Peluru kena badan: pukulan tumpul dan kain/rompi, tanpa nada logam
[Synth]::new(0.3, 61).
	Noise(0, 0.8, 0.0005, 0.012, 500, 3800, 1200).
	Noise(0.004, 0.7, 0.003, 0.04, 120, 1100, 350).
	Thump(0, 1, 190, 65, 0.02, 0.05).
	Save("$out\BodyHit.wav", 2, 0.9)

# Konfirmasi untuk penembak: pendek dan tinggi supaya menembus suara tembakan sendiri
[Synth]::new(0.14, 71).
	Clack(0, 1, 2600, 0.022).
	Thump(0, 0.5, 700, 420, 0.01, 0.018).
	Save("$out\HitConfirm.wav", 1.3, 0.8)

# Langkah: tumit, gesekan sol, lalu ujung kaki
[Synth]::new(0.26, 83).
	Thump(0, 0.9, 150, 70, 0.012, 0.028).
	Noise(0, 0.55, 0.0008, 0.012, 250, 3000, 1000).
	Noise(0.02, 0.1, 0.02, 0.035, 900, 4500, 2500).
	Noise(0.075, 0.3, 0.002, 0.016, 300, 2600, 1100).
	Thump(0.075, 0.3, 130, 80, 0.01, 0.02).
	Save("$out\Footstep.wav", 1.4, 0.85)

# Cek: tidak pecah, tidak senyap di awal, ekor habis
foreach ($file in Get-ChildItem $out -Filter *.wav) {
	$bytes = [IO.File]::ReadAllBytes($file.FullName)
	$samples = New-Object 'int16[]' (($bytes.Length - 44) / 2)
	[Buffer]::BlockCopy($bytes, 44, $samples, 0, $bytes.Length - 44)
	$peak = 0; $clipped = 0; $onset = -1; $sum = 0.0; $crossings = 0
	for ($i = 0; $i -lt $samples.Length; $i++) {
		$v = [Math]::Abs([int]$samples[$i]); $sum += $v * $v
		if ($v -gt $peak) { $peak = $v }
		if ($v -ge 32767) { $clipped++ }
		if ($onset -lt 0 -and $v -gt 1600) { $onset = $i }
		if ($i -and ($samples[$i] -ge 0) -ne ($samples[$i - 1] -ge 0)) { $crossings++ }
	}
	$tail = ($samples[-441..-1] | ForEach-Object { [Math]::Abs([int]$_) } | Measure-Object -Maximum).Maximum
	$slices = for ($s = 0; $s -lt 12; $s++) {
		$n = [int]($samples.Length / 12); $m = 0
		for ($i = $s * $n; $i -lt ($s + 1) * $n; $i += 3) { $v = [Math]::Abs([int]$samples[$i]); if ($v -gt $m) { $m = $v } }
		[int](100 * $m / 32767)
	}
	'{0,-16} {1,5:0} ms  puncak {2:0.00}  awal {3:0.0} ms  rms {4:0.0} dB  ~{5:0} Hz  [{6}]' -f $file.Name, ($samples.Length / 44.1), ($peak / 32767), ($onset / 44.1), (20 * [Math]::Log10([Math]::Sqrt($sum / $samples.Length) / 32767)), ($crossings * 22050 / $samples.Length), ($slices -join ' ')
	if ($clipped -or $onset / 44.1 -gt 15 -or $tail -gt 600) { throw "$($file.Name): pecah, awal senyap, atau ekor terpotong" }
}

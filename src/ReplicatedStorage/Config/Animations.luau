--!strict
-- ID klip animasi (milik grup). Sumber yang bisa diedit ada di ServerStorage/Animations.

return {
	PrimaryReady = "rbxassetid://85875637967966",
	PrimaryAim = "rbxassetid://116311066529100",
	SecondaryReady = "rbxassetid://135824704308985",
	SecondaryAim = "rbxassetid://102182223726973",
	-- Hentakan: pose aim dengan bahu terdorong, dicampur sebentar tiap peluru
	PrimaryKick = "rbxassetid://129760308171928",
	SecondaryKick = "rbxassetid://95821056213415",
	-- Pose yang sama dalam kuda-kuda (diam atau berjalan, bukan lari cepat): pinggul ikut menyamping, kaki kiri di depan
	PrimaryReadyStand = "rbxassetid://105383864912438",
	PrimaryAimStand = "rbxassetid://120669876775767",
	PrimaryKickStand = "rbxassetid://83100738418684",
	SecondaryReadyStand = "rbxassetid://116977926472788",
	SecondaryAimStand = "rbxassetid://87832591907942",
	SecondaryKickStand = "rbxassetid://103784547106951",
	-- Langkah dengan badan menyamping, hanya pinggul dan kaki; sama panjang dengan Walk
	StepForward = "rbxassetid://121248233642519",
	StepBack = "rbxassetid://132780450775428",
	StepLeft = "rbxassetid://125839397968641",
	StepRight = "rbxassetid://105396007380437",
	-- Mengerem sampai diam: badan tertarik ke belakang, kaki belakang merapat. Left/Right = kaki yang di depan, tangan kosong;
	-- Gun = hanya pinggul dan kaki, berakhir di kuda-kuda
	StopLeft = "rbxassetid://93192694913186",
	StopRight = "rbxassetid://116075411971933",
	StopGun = "rbxassetid://127918212859272",
	-- Jongkok: hanya pinggul dan kaki, untuk HipHeight yang turun (CROUCH_DROP di Combat); sama panjang dengan Step
	CrouchIdle = "rbxassetid://73795045568271",
	CrouchForward = "rbxassetid://121533424692859",
	CrouchBack = "rbxassetid://86896110589325",
	CrouchLeft = "rbxassetid://92103913296088",
	CrouchRight = "rbxassetid://76273567761388",
	-- Satu siklus langkah. Isi Run sama dengan Walk, tetapi ID-nya harus berbeda: script Animate mencampur keduanya
	-- pada kecepatan jalan kita, dan dengan satu ID ayunannya hanya tampil sekitar 60%
	Walk = "rbxassetid://76014163937838",
	Run = "rbxassetid://75635544137143",
	Sprint = "rbxassetid://119608633122080",
	Jump = "rbxassetid://109915341321698",
	Fall = "rbxassetid://92072739625101",
	Land = "rbxassetid://134930993993642",
	-- Lari dua tangan: senjata melintang di depan dada dan terayun kiri-kanan; hanya badan atas, sama panjang dengan Sprint
	PrimaryCarry = "rbxassetid://113197586433032",
	SecondaryCarry = "rbxassetid://136093371004791",
	-- Lari satu tangan, saat energi habis
	SprintHold = "rbxassetid://85339727414855",
	SprintHoldLong = "rbxassetid://97083510979292", -- senjata panjang: laras condong ke depan supaya tidak menembus lantai
	MeleeReady = "rbxassetid://76828445338818",
	MeleeSlash = "rbxassetid://76044289715863",
	MeleeStab = "rbxassetid://120723558321756",
	RollForward = "rbxassetid://113838195741300",
	RollBack = "rbxassetid://71250742561956",
	RollLeft = "rbxassetid://74487560689229",
	RollRight = "rbxassetid://92119897112570",
}

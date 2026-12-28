--!strict
-- ID klip animasi (milik grup). Sumber yang bisa diedit ada di ServerStorage/Animations.

return {
	PrimaryReady = "rbxassetid://109866496780576",
	PrimaryAim = "rbxassetid://104668584598107",
	SecondaryReady = "rbxassetid://119972689279476",
	SecondaryAim = "rbxassetid://81969711655417",
	-- Hentakan: pose aim dengan bahu terdorong, dicampur sebentar tiap peluru
	PrimaryKick = "rbxassetid://101609299959283",
	SecondaryKick = "rbxassetid://70907620600092",
	-- Pose yang sama dalam kuda-kuda (diam atau berjalan, bukan lari cepat): pinggul ikut menyamping, kaki kiri di depan
	PrimaryReadyStand = "rbxassetid://86331927294068",
	PrimaryAimStand = "rbxassetid://105060146585054",
	PrimaryKickStand = "rbxassetid://117906501158184",
	SecondaryReadyStand = "rbxassetid://86641639591173",
	SecondaryAimStand = "rbxassetid://78050237109501",
	SecondaryKickStand = "rbxassetid://103117723952851",
	-- Langkah dengan badan menyamping, hanya pinggul dan kaki; sama panjang dengan Walk
	StepForward = "rbxassetid://110881621408867",
	StepBack = "rbxassetid://73040273713675",
	StepLeft = "rbxassetid://137441890621184",
	StepRight = "rbxassetid://81734384311394",
	-- Mengerem sampai diam: badan tertarik ke belakang, kaki belakang merapat. Left/Right = kaki yang di depan, tangan kosong;
	-- Gun = hanya pinggul dan kaki, berakhir di kuda-kuda
	StopLeft = "rbxassetid://106975998186679",
	StopRight = "rbxassetid://82356362229688",
	StopGun = "rbxassetid://104970934378231",
	-- Jongkok: hanya pinggul dan kaki, untuk HipHeight yang turun (CROUCH_DROP di Combat); sama panjang dengan Step
	CrouchIdle = "rbxassetid://126674904165769",
	CrouchForward = "rbxassetid://74714404195097",
	CrouchBack = "rbxassetid://89035435804591",
	CrouchLeft = "rbxassetid://115425318532834",
	CrouchRight = "rbxassetid://118877834267190",
	-- Satu siklus langkah. Isi Run sama dengan Walk, tetapi ID-nya harus berbeda: script Animate mencampur keduanya
	-- pada kecepatan jalan kita, dan dengan satu ID ayunannya hanya tampil sekitar 60%
	Walk = "rbxassetid://90216928358128",
	Run = "rbxassetid://99001272571020",
	Sprint = "rbxassetid://139087557988874",
	Jump = "rbxassetid://135554981981061",
	Fall = "rbxassetid://126843987689374",
	Land = "rbxassetid://117826169236728",
	-- Lari dua tangan: senjata melintang di depan dada dan terayun kiri-kanan; hanya badan atas, sama panjang dengan Sprint
	PrimaryCarry = "rbxassetid://84868275362694",
	SecondaryCarry = "rbxassetid://113247984885474",
	-- Lari satu tangan, saat energi habis
	SprintHold = "rbxassetid://110096916800681",
	SprintHoldLong = "rbxassetid://85560117745833", -- senjata panjang: laras condong ke depan supaya tidak menembus lantai
	MeleeReady = "rbxassetid://78747988122849",
	MeleeSlash = "rbxassetid://124124188078970",
	MeleeStab = "rbxassetid://88495298354958",
	RollForward = "rbxassetid://76277920217526",
	RollBack = "rbxassetid://107537064370824",
	RollLeft = "rbxassetid://75194197496597",
	RollRight = "rbxassetid://113644485917861",
	-- Diam tanpa senjata: napas dan berat badan berpindah; menggantikan idle bawaan Roblox
	Idle = "rbxassetid://119805561331271",
	-- Langkah pertama dari diam. Gun = hanya pinggul dan kaki
	Start = "rbxassetid://139111052207476",
	StartGun = "rbxassetid://121862138057262",
	-- Maju sambil membidik: langkah lebih pendek dari StepForward
	StepAim = "rbxassetid://84046573453449",
	-- Badan atas saat berjalan membawa senjata; sefase dengan kaki
	PrimaryWalk = "rbxassetid://121691484254740",
	SecondaryWalk = "rbxassetid://133987334602327",
	MeleeWalk = "rbxassetid://89929033398938",
	-- Langkah kecil saat berputar di tempat sambil membidik
	StepTurn = "rbxassetid://85077964933229",
	-- Lompat dan mendarat sambil bergerak; nama = kaki yang di depan
	JumpLeft = "rbxassetid://108048090415172",
	JumpRight = "rbxassetid://79960284125992",
	LandLeft = "rbxassetid://110987792693061",
	LandRight = "rbxassetid://109918943802474",
	-- Roll serong
	RollForwardLeft = "rbxassetid://133483888267712",
	RollForwardRight = "rbxassetid://95406361583291",
	RollBackLeft = "rbxassetid://108288079122703",
	RollBackRight = "rbxassetid://86930761578556",
	-- Pisau saat berdiri: seluruh badan, termasuk kaki dan pinggul
	MeleeReadyStand = "rbxassetid://107636681562670",
	MeleeSlashStand = "rbxassetid://87518148941129",
	MeleeStabStand = "rbxassetid://139643138749138",
}

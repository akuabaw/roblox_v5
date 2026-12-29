--!strict
-- Mode permainan di menu Play (GDD: Mode permainan). Hanya ada di Lobby.

export type Mode = {
	Id: string,
	DisplayName: string,
	Description: string,
	Arena: boolean?, -- dimainkan di arena Lobby, tanpa pindah place
	Queued: boolean?, -- lewat antrean antar server (ServerScriptService/Queue)
	Locked: boolean, -- diperiksa server, bukan hanya tampilan
}

local List: { Mode } = {
	{ Id = "FFA", DisplayName = "FFA", Description = "Everyone for themselves", Arena = true, Locked = false },
	{ Id = "Casual", DisplayName = "CASUAL", Description = "5v5, no rating", Queued = true, Locked = false },
	{ Id = "Ranked", DisplayName = "RANKED", Description = "5v5, rating on the line", Queued = true, Locked = true },
}

return {
	MatchPlaceId = 91688330902870, -- Test Ingame
	List = List,
	Queue = {
		FillAfter = 120, -- detik antre sebelum match dimulai dengan pemain yang ada; sisanya diisi bot
		FoundTime = 3, -- detik tulisan MATCH FOUND tampil sebelum pindah
	},
}

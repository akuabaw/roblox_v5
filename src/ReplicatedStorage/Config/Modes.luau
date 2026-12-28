--!strict
-- Mode permainan di menu Play (GDD: Mode permainan). Hanya ada di Lobby.

export type Mode = {
	Id: string,
	DisplayName: string,
	Description: string,
	Arena: boolean?, -- dimainkan di arena Lobby, tanpa pindah place
	Private: boolean, -- true = server privat, false = server publik
	Locked: boolean, -- diperiksa server, bukan hanya tampilan
}

local List: { Mode } = {
	{ Id = "FFA", DisplayName = "FFA", Description = "Everyone for themselves", Arena = true, Private = false, Locked = false },
	{ Id = "Casual", DisplayName = "CASUAL", Description = "5v5, no rating", Private = true, Locked = false },
	{ Id = "Ranked", DisplayName = "RANKED", Description = "5v5, rating on the line", Private = true, Locked = true },
}

return {
	MatchPlaceId = 91688330902870, -- Test Ingame
	List = List,
}

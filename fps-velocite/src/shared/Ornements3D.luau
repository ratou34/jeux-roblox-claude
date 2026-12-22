--!strict
export type Morceau = { taille: Vector3, centre: Vector3 }
local ornements: { [string]: { [string]: { [string]: Morceau } } } = {}

return ornements

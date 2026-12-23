--[[
	Zombie
	======
	A hostile zombie NPC stored in ReplicatedStorage as a template.
	Clone it into Workspace to spawn a zombie during gameplay.

	Structure
	---------
	- Head, Torso, Arms, Legs : the zombie's body parts (PrimaryPart = Head)
	- Zombie (Humanoid)       : drives movement and health
	- Mode (IntValue)         : reserved for configuration/game modes
	- Robot (Script)          : AI — finds the nearest player within 100 studs
	                          and follows them; stands still when no one is near
	- Script (Script)         : Combat — deals 10 damage to any player that
	                          touches the zombie (1 second cooldown per player)

	Usage
	-----
	local zombie = game.ReplicatedStorage.Zombie:Clone()
	zombie.Parent = workspace

	Notes
	-----
	- The zombie's parts must remain unanchored so the Humanoid can move it.
	- Damage is applied on the server, so it is authoritative and secure.
--]]

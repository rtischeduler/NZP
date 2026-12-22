--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
-- RULES START
local Rules = {
	START_POINTS = 500,
	POINTS_HIT = 10, POINTS_KILL_TORSO = 60,
	MAX_ALIVE = 24,
	ROUND_DELAY = 10,
	SWIPE_DAMAGE = 50,
	COLT = { damage = 20, mag = 8, reserve = 80, fireDelay = 0.1, reload = 1.9 },
}

function Rules.zombieHealth(round)
	if round <= 10 then return 50 + round * 100 end
	return 1040 * 1.1 ^ (round - 10)
end

function Rules.zombieTotal(round, players)
	local mult = math.max(round / 5, 1)
	if round >= 10 then mult *= round * 0.15 end
	local factor = players == 1 and 3 or (players - 1) * 6
	local count = 24 + math.floor(factor * mult + 0.5)
	local early = { 0.25, 0.30, 0.50, 0.70, 0.90 }
	if early[round] then count = math.floor(count * early[round]) end
	return count
end

function Rules.spawnDelay(round)
	return math.max(2 * 0.95 ^ (round - 1), 0.08)
end

function Rules.barricadeCap(round)
	return math.min(50 * round, 500)
end
-- RULES END
return Rules

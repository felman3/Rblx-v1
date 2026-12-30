--!strict
--[[
	Token bucket. Each key (usually a UserId) may burst up to `capacity`, then is
	held to `refillPerSecond`. The caller passes the time, so tests can control it.
]]

export type Limit = { capacity: number, refillPerSecond: number }

type Bucket = { tokens: number, updatedAt: number }

export type RateLimiter = {
	take: (self: RateLimiter, key: number, now: number) -> boolean,
	forget: (self: RateLimiter, key: number) -> (),
	size: (self: RateLimiter) -> number,
}

local RateLimiter = {}

function RateLimiter.new(limit: Limit): RateLimiter
	assert(limit.capacity >= 1, "capacity must allow at least one call")
	assert(limit.refillPerSecond > 0, "refillPerSecond must be positive")

	local buckets: { [number]: Bucket } = {}
	local self = {}

	function self:take(key: number, now: number): boolean
		local bucket = buckets[key]
		if bucket == nil then
			bucket = { tokens = limit.capacity, updatedAt = now }
			buckets[key] = bucket
		end

		local elapsed = math.max(0, now - bucket.updatedAt)
		bucket.tokens = math.min(limit.capacity, bucket.tokens + elapsed * limit.refillPerSecond)
		bucket.updatedAt = now

		if bucket.tokens < 1 then
			return false
		end
		bucket.tokens -= 1
		return true
	end

	--- Call when a player leaves, or the table grows for the server's lifetime.
	function self:forget(key: number)
		buckets[key] = nil
	end

	function self:size(): number
		local count = 0
		for _ in buckets do
			count += 1
		end
		return count
	end

	return self :: any
end

return table.freeze(RateLimiter)

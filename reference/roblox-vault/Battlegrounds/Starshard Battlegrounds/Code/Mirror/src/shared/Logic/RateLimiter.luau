--!strict
-- Token bucket. `take` refills by elapsed time, then spends one token if available.

export type Bucket = {
	tokens: number,
	updatedAt: number,
	capacity: number,
	refillPerSecond: number,
}

local RateLimiter = {}

function RateLimiter.new(capacity: number, refillPerSecond: number, now: number): Bucket
	return { tokens = capacity, updatedAt = now, capacity = capacity, refillPerSecond = refillPerSecond }
end

function RateLimiter.take(bucket: Bucket, now: number): boolean
	local elapsed = math.max(0, now - bucket.updatedAt)
	bucket.tokens = math.min(bucket.capacity, bucket.tokens + elapsed * bucket.refillPerSecond)
	bucket.updatedAt = now
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

return table.freeze(RateLimiter)

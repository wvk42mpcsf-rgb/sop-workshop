--!strict
-- Stormanvil behavior: leap upward; landing damage remains data-driven in an integration hook.
local Api=require(script.Parent.Api)
local behavior: Api.Behavior={moves={
 ["Storm.ThunderHop"]={onStart=function(ctx,fighter) ctx.lunge(fighter,Vector3.new(0,34,0),0.3) end},
}}
return behavior

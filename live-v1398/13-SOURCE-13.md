# v1398 source pack 13

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0177-part-2

Path: `ServerScriptService/ItemHandler.server.lua`

Class: Script. Source line 3461; part 2 of 5. Full script SHA-256: `0b3a9fbb01fca1e8adf8f6ccece66c40edca3ccb1d0e8a16026695be3bf86fe6`.

````lua
							e.fired = true
							ItemHandler.catapultFling(e, t)
							break
						end
					end
				end
			end
		elseif e.kind == "octopus" then -- v159 Octopus: grab, reel in, hurl toward the edge
			if not e.announced then e.announced = true fxEvent:FireAllClients("octoOn", e.model, p.life or 12) end
			if now - e.t0 > (p.life or 12) or (e.thrown or 0) >= (p.throws or 3) and not e.busy then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif not e.busy and now - e.t0 >= (p.armTime or 0.5) and now - (e.lastGrab or 0) >= (p.every or 1.6) and ItemHandler.octoGrab then
				ItemHandler.octoGrab(e, now)
			end
		elseif e.kind == "train" then -- v160 Toy Train: chugs on, hitching carriages; derails at the end of the line
			if not e.announced then e.announced = true fxEvent:FireAllClients("trainOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 2.0) then
				if ItemHandler.trainDerail then ItemHandler.trainDerail(e) end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.trainStep then
				ItemHandler.trainStep(e, now)
			end
		elseif e.kind == "dartboard" then -- v160 Dartboard: the owner's hits fly at it
			if not e.announced then
				e.announced = true
				e.endT = e.t0 + (p.life or 12)
				if e.owner then
					local old = ItemHandler.dartOf[e.owner]
					if old and old ~= e then old.dead = true end
					ItemHandler.dartOf[e.owner] = e
					e.owner:SetAttribute("SOPDartUntil", e.endT)
				end
				fxEvent:FireAllClients("dartOn", e.model, e.owner, p.life or 12)
			end
			if e.dead or now - e.t0 > (p.life or 12) then
				if e.owner and ItemHandler.dartOf[e.owner] == e then
					ItemHandler.dartOf[e.owner] = nil
					if e.owner.Parent then e.owner:SetAttribute("SOPDartUntil", nil) end
				end
				e.dead = true
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.dartStep then
				ItemHandler.dartStep(e, now)
			end
		elseif e.kind == "lighthouse" then -- v160 Lighthouse: a sweeping searchlight that dazzles
			if not e.announced and now - e.t0 >= (p.armTime or 0.6) then e.announced = true e.beamT0 = now fxEvent:FireAllClients("lighthouseOn", e.model, p.life or 12, p.rev or 3.2, p.beam or 34) end
			if now - e.t0 > (p.life or 12) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.lighthouseStep then
				ItemHandler.lighthouseStep(e, now)
			end
		elseif e.kind == "hedgehog" then -- v161 Hedgehog: spiky ball, kickable by its owner
			if not e.announced then e.announced = true fxEvent:FireAllClients("hogOn", e.model, p.life or 15) end
			if now - e.t0 > (p.life or 15) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.hogStep then
				ItemHandler.hogStep(e, now)
			end
		elseif e.kind == "mower" then -- v161 Lawnmower: mows an outward spiral
			if not e.announced then e.announced = true fxEvent:FireAllClients("mowerOn", e.model, p.life or 10) end
			if now - e.t0 > (p.life or 10) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.mowerStep then
				ItemHandler.mowerStep(e, now)
			end
		elseif e.kind == "volcano" then -- v161 Volcano: rumble, erupt, lava pool
			if not e.announced then e.announced = true fxEvent:FireAllClients("volcanoOn", e.model, p.rumble or 1.5) end
			if now - e.t0 > (p.life or 8.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.volcanoStep then
				ItemHandler.volcanoStep(e, now)
			end
		elseif e.kind == "scarecrow" then -- v163 Scarecrow: don't turn your back on it
			if not e.announced then e.announced = true fxEvent:FireAllClients("scarecrowOn", e.model, p.life or 14) end
			if now - e.t0 > (p.life or 14) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.scarecrowStep then
				ItemHandler.scarecrowStep(e, now)
			end
		elseif e.kind == "hydrant" then -- v163 Fire Hydrant: three water jets
			if not e.announced and now - e.t0 >= (p.armTime or 0.6) then
				e.announced = true
				local f = e.dir
				local right = Vector3.new(-f.Z, 0, f.X)
				fxEvent:FireAllClients("hydrantOn", e.model, e.pos, { right, -right, f }, (p.life or 7) - (p.armTime or 0.6), p.length or 16)
			end
			if now - e.t0 > (p.life or 7) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.hydrantStep then
				ItemHandler.hydrantStep(e, now)
			end
		elseif e.kind == "cauldron" then -- v164 Cauldron: brew, then RIBBIT
			if not e.announced then e.announced = true fxEvent:FireAllClients("cauldronOn", e.model, p.brew or 2) end
			if not e.cursed and now - e.t0 >= (p.brew or 2) then
				e.cursed = true
				if ItemHandler.frogCurse then ItemHandler.frogCurse(e) end
			end
			if now - e.t0 > (p.life or 3) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			end
		elseif e.kind == "mouse" then -- v165 Wind-up Mouse: zips enemy to enemy
			if not e.announced then e.announced = true fxEvent:FireAllClients("mouseOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.flips or 0) >= (p.hits or 5) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.mouseStep then
				ItemHandler.mouseStep(e, now)
			end
		elseif e.kind == "tiki" then -- v165 Tiki Torch: ring of fire
			if now - e.t0 > (p.life or 5) or e.noTarget then
				removePlaced(e, e.noTarget and 1.5 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.tikiStep then
				ItemHandler.tikiStep(e, now)
			end
		elseif e.kind == "totem" then -- v165 Totem Pole: three spirits
			if not e.announced then e.announced = true fxEvent:FireAllClients("totemOn", e.model, p.life or 7) end
			if now - e.t0 > (p.life or 7) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.totemStep then
				ItemHandler.totemStep(e, now)
			end
		elseif e.kind == "telescope" then -- v172 Telescope: long shot
			if now - e.t0 > (p.life or 10) or not e.owner.Parent then
				e.owner:SetAttribute("SOPLongShotUntil", nil)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			else
				if not e.announced then
					e.announced = true
					e.owner:SetAttribute("SOPLongShotPer", p.per or 40)
					fxEvent:FireAllClients("longShotOn", e.model, e.owner, p.life or 10)
				end
				e.owner:SetAttribute("SOPLongShotUntil", now + 0.4)
			end
		elseif e.kind == "dreamcatcher" then -- v176 Dreamcatcher: catches enemy shots, fires them back
			if now - e.t0 > (p.life or 12) or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.dreamStep then
				ItemHandler.dreamStep(e, now)
			end
		elseif e.kind == "easel" then -- v176 Easel: paint by numbers
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				if ItemHandler.numbersOf[e.owner] then ItemHandler.numbersOf[e.owner] = nil e.owner:SetAttribute("SOPNumbersUntil", nil) fxEvent:FireAllClients("numbersOff", e.owner) end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.easelStep then
				ItemHandler.easelStep(e, now)
			end
		elseif e.kind == "sprinkler" or e.kind == "tent" or e.kind == "radio" then -- v197 Sprinkler / Tent / Radio
			if now - e.t0 > (p.life or 9) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			else
				local fn = ({ sprinkler = ItemHandler.sprinklerStep, tent = ItemHandler.tentStep, radio = ItemHandler.radioStep })[e.kind]
				if fn then fn(e, now) end
			end
		elseif e.kind == "llama" then -- v190 Llama: spit + buck kick
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.llamaStep then
				ItemHandler.llamaStep(e, now)
			end
		elseif e.kind == "robotArm" then -- v188 Robot Arm: claw machine
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				if ItemHandler.clawRelease then ItemHandler.clawRelease(e, "end") end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.clawStep then
				ItemHandler.clawStep(e, now)
			end
		elseif e.kind == "mushroomLamp" then -- v188 Mushroom Lamp: topsy-turvy
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.topsyStep then
				ItemHandler.topsyStep(e, now)
			end
		elseif e.kind == "toilet" then -- v187 Toilet: gotta go
			if now - e.t0 > (p.life or 12) or e.done or not e.owner.Parent then
				if e.cur and e.cur.t.root.Parent then for _, n in ipairs({ "SOPGottaGo", "SOPPinned" }) do local o = e.cur.t.root:FindFirstChild(n) if o then o:Destroy() end end end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.toiletStep then
				ItemHandler.toiletStep(e, now)
			end
		elseif e.kind == "bathtub" then -- v187 Bathtub: slosh
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.bathStep then
				ItemHandler.bathStep(e, now)
			end
		elseif e.kind == "harp" then -- v184 Harp: strings
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.harpStep then
				ItemHandler.harpStep(e, now)
			end
		elseif e.kind == "microscope" then -- v182 Microscope: outbreak
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.microscopeStep then
				ItemHandler.microscopeStep(e, now)
			end
		elseif e.kind == "tetherball" then -- v182 Tetherball: wind up
			if now - e.t0 > (p.life or 8) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.tetherStep then
				ItemHandler.tetherStep(e, now)
			end
		elseif e.kind == "piano" then -- v181 Piano: glissando
			if now - e.t0 > (p.life or 9) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.pianoStep then
				ItemHandler.pianoStep(e, now)
			end
		elseif e.kind == "hammock" then -- v179 Hammock: lullaby, then FLIP
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				for _, s in ipairs(e.sleepers or {}) do local o = s.t.root.Parent and s.t.root:FindFirstChild("SOPHammock") if o then o:Destroy() end end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.hammockStep then
				ItemHandler.hammockStep(e, now)
			end
		elseif e.kind == "typewriter" then -- v175 Typewriter: clackety-clack, then DING
			if now - e.t0 > (p.life or 7.5) or e.done or not e.owner.Parent then
				removePlaced(e, 0.6)
				table.remove(placed, i)
			elseif ItemHandler.typewriterStep then
				ItemHandler.typewriterStep(e, now)
			end
		elseif e.kind == "sled" then -- v172 Sled: passenger
			if now - e.t0 > (p.life or 14) or e.done then
				if e.rider and e.rider.root.Parent then local o = e.rider.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end end
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.sledStep then
				ItemHandler.sledStep(e, now)
			end
		elseif e.kind == "traffic" then -- v170 Traffic Light
			if now - e.t0 > (p.life or 9) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.trafficStep then
				ItemHandler.trafficStep(e, now)
			end
		elseif e.kind == "metronome" then -- v170 Metronome: pendulum
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.metronomeStep then
				ItemHandler.metronomeStep(e, now)
			end
		elseif e.kind == "jukebox" then -- v169 Jukebox: mosh pit
			if not e.announced then e.announced = true fxEvent:FireAllClients("moshOn", e.model, e.pos, p.radius or 14, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.moshStep then
				ItemHandler.moshStep(e, now)
			end
		elseif e.kind == "well" then -- v169 Wishing Well: bottomless
			if now - e.t0 > (p.life or 12) or ((e.eaten or 0) >= (p.max or 3) and not e.busy) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.wellStep then
				ItemHandler.wellStep(e, now)
			end
		elseif e.kind == "gramophone" then -- v168 Gramophone: echo
			if now - e.t0 > (p.life or 10) or not e.owner.Parent then
				e.owner:SetAttribute("SOPEchoUntil", nil)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			else
				if not e.announced then
					e.announced = true
					e.owner:SetAttribute("SOPEchoMult", p.mult or 0.7)
					e.owner:SetAttribute("SOPEchoDelay", p.delay or 1.2)
					fxEvent:FireAllClients("echoOn", e.model, e.owner, p.life or 10)
				end
				e.owner:SetAttribute("SOPEchoUntil", now + 0.4)
			end
		elseif e.kind == "phone" then -- v168 Rotary Phone: call forwarding
			if not e.announced then
				e.announced = true
				e.owner:SetAttribute("SOPForwardUntil", now + (p.life or 8))
				e.owner:SetAttribute("SOPForwardLeft", p.forwards or 2)
				ItemHandler.phoneOf = ItemHandler.phoneOf or setmetatable({}, { __mode = "k" })
				ItemHandler.phoneOf[e.owner] = e
				fxEvent:FireAllClients("phoneOn", e.model, e.owner, p.life or 8)
			end
			if now - e.t0 > (p.life or 8) or (e.owner:GetAttribute("SOPForwardLeft") or 0) <= 0 or not e.owner.Parent then
				e.owner:SetAttribute("SOPForwardUntil", nil) e.owner:SetAttribute("SOPForwardLeft", nil)
				if ItemHandler.phoneOf and ItemHandler.phoneOf[e.owner] == e then ItemHandler.phoneOf[e.owner] = nil end
				removePlaced(e, 0.3)
				table.remove(placed, i)
			end
		elseif e.kind == "seesaw" then -- v168 Seesaw: what goes down...
			if now - e.t0 > (p.life or 8) or e.noTarget then
				removePlaced(e, e.noTarget and 1 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.seesawStep then
				ItemHandler.seesawStep(e, now)
			end
		elseif e.kind == "igloo" then -- v167 Igloo: snowed in
			if now - e.t0 > (e.def.place.life or 6) or e.done then
				if ItemHandler.iglooFree then ItemHandler.iglooFree(e) end
				removePlaced(e, e.noTarget and 1 or 0.2)
				table.remove(placed, i)
			elseif ItemHandler.iglooStep then
				ItemHandler.iglooStep(e, now)
			end
		elseif e.kind == "ship" then -- v167 Toy Ship: broadside
			if not e.announced then e.announced = true fxEvent:FireAllClients("shipOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 1.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.shipStep then
				ItemHandler.shipStep(e, now)
			end
		elseif e.kind == "windsock" then -- v167 Windsock: changing winds
			if now - e.t0 > (p.life or 10) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.windsockStep then
				ItemHandler.windsockStep(e, now)
			end
		elseif e.kind == "bonsai" then -- v167 Bonsai: whiplash branch
			if now - e.t0 > (p.life or 14) or e.snapped then
				removePlaced(e, e.snapped and 0.6 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.bonsaiStep then
				ItemHandler.bonsaiStep(e, now)
			end
		elseif e.kind == "duck" then -- v132 Rubber Duck: SQUEAK x3, every squeak lures everyone near it to waddle over
			e.squeaks = e.squeaks or 0
			local due = (p.first or 0.6) + e.squeaks * (p.every or 1.3)
			if e.squeaks >= (p.squeaks or 3) then
				if now - e.t0 >= due - (p.every or 1.3) + 0.8 then removePlaced(e) table.remove(placed, i) end
			elseif now - e.t0 >= due then
				e.squeaks += 1
				if ItemHandler.duckSqueak then ItemHandler.duckSqueak(e) end
			end
		elseif e.kind == "gong" then -- v131 Gong: BONG x3, each one silences everyone near it
			e.bongs = e.bongs or 0
			local due = (p.first or 0.5) + e.bongs * (p.every or 1.3)
			if e.bongs >= (p.bongs or 3) then
				if now - e.t0 >= due - (p.every or 1.3) + 0.6 then removePlaced(e) table.remove(placed, i) end
			elseif now - e.t0 >= due then
				e.bongs += 1
				if ItemHandler.gongBong then ItemHandler.gongBong(e) end
			end
		elseif e.kind == "paint" then -- v129 Paint Bucket: owner zooms on it, everyone else is bogged down
			if now - e.t0 >= (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.paintStep then
				ItemHandler.paintStep(e)
			end
		elseif e.kind == "clock" then -- v128 Clock Bomb: when the fuse runs out, time stops around it
			if now - e.t0 >= (p.fuse or 3) then
				removePlaced(e)
				table.remove(placed, i)
				if ItemHandler.timeStop then ItemHandler.timeStop(e) end
			end
		elseif e.kind == "banana" then
			-- v103 Banana Peel: the first enemy to step on it slips and slides on in the direction they were going
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				local exclude = CombatUtil.selfEx(e)
				if opt123On() then exclude = nil end -- arm time lets the placer step away, then ANYONE can slip
				for _, t in ipairs(CombatUtil.getTargets(exclude)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						if not opt123On() and CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", e.pos, t.model)
						else
							local v = t.root.AssemblyLinearVelocity
							local dir = Vector3.new(v.X, 0, v.Z)
							if dir.Magnitude < 2 then dir = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z) end
							if dir.Magnitude < 0.1 then dir = Vector3.new(d.X, 0, d.Z) end
							if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
							if opt123On() then
								local ok = ItemHandler.pushOpt123(t.root, dir.Unit, p.slip or 38, p.lift or 0.15,
									e.knocker, "BananaPeel", e.pos, e.ownerId, "SLIP!", true)
								if ok then CombatUtil.setMod(t.hum, "item_banana", { noJump = true }, p.stun or 0.9) end
							else
								push(t.root, dir, p.slip or 38, p.lift or 0.15, e.knocker)
								CombatUtil.setMod(t.hum, "item_banana", { noJump = true }, p.stun or 0.9)
								fxEvent:FireAllClients("trap", e.def.id, e.pos, t.model, e.ownerId, p.stun or 0.9)
							end
						end
						removePlaced(e, 0.1)
						table.remove(placed, i)
						break
					end
				end
			end
		elseif e.kind == "pad" then
			-- v107 Jump Pad: ANYONE who steps on it (the owner too) is launched the way it faces: a short strong lift
			-- plus a forward carry that lasts most of the flight, so the distance (~50 studs) doesn't depend on air control
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 1.7) + 3)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.7) and d.Y > -0.5 and d.Y < 4.5
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1
						if t.model ~= e.owner and CombatUtil.isProtected(t.model) then -- v108: a raised Shield isn't launched by an enemy pad
							fxEvent:FireAllClients("block", e.pos, t.model)
							continue
						end
						for _, n in ipairs({ "SOPPadUp", "SOPPadFwd", "SOPItemKnock" }) do
							local old = t.root:FindFirstChild(n)
							if old then old:Destroy() end
						end
						local up = Instance.new("BodyVelocity")
						up.Name = "SOPPadUp"
						up.MaxForce = Vector3.new(0, 1e5, 0)
						up.Velocity = Vector3.new(0, p.up or 66, 0)
						up.P = 3000
						up.Parent = t.root
						Debris:AddItem(up, p.upTime or 0.18)
						local fw = Instance.new("BodyVelocity")
						fw.Name = "SOPPadFwd"
						fw.MaxForce = Vector3.new(1e5, 0, 1e5)
						fw.Velocity = e.dir * (p.fwd or 54)
						fw.P = 3000
						fw.Parent = t.root
						Debris:AddItem(fw, p.fwdTime or 0.95)
						if t.model ~= e.owner then KnockTag:tag(t.model, e.knocker) end -- launched off by your pad = your knock
						t.model:SetAttribute("LastPadLaunch", os.clock())
						fxEvent:FireAllClients("pad", e.def.id, e.pos, t.model, e.model)
					end
				end
			end
		elseif e.kind == "portal" then
			-- v112 Portal Pads: step in one, come out of the other (anyone); a short per-person cooldown at both ends
			local pp = e.def.proj
			if now - e.t0 > (pp.portalLife or 25) then
				removePlaced(e)
				table.remove(placed, i)
				fxEvent:FireAllClients("portalClose", e.pos)
			elseif e.link and not e.link.dead and now - e.t0 >= 0.3 then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, 4.5)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (pp.portalRadius or 1.6) and d.Y > -0.5 and d.Y < 4.5
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1.5
						e.link.cool[t.model] = now + 1.5
						local from = t.root.Position
						local dest = e.link.pos + Vector3.new(0, 3, 0)
						local look = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z)
						if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
						t.root.CFrame = CFrame.lookAt(dest, dest + look.Unit)
						t.model:SetAttribute("LastTeleport", os.clock())
						fxEvent:FireAllClients("warp", from, dest, t.model)
					end
				end
			end
		elseif e.kind == "trap" then
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", e.pos, t.model)
						else
							CombatUtil.setMod(t.hum, "item_trap", { freeze = true, noJump = true, noExtend = true }, p.root or 1.6)
							pcall(function() t.root.AssemblyLinearVelocity = Vector3.new(0, math.min(t.root.AssemblyLinearVelocity.Y, 0), 0) end)
							KnockTag:tag(t.model, e.knocker) -- stuck in your trap and pushed off = your knock until someone else hits them
							fxEvent:FireAllClients("trap", e.def.id, e.pos, t.model, e.ownerId, p.root or 1.6)
						end
						removePlaced(e, 0.9)
						table.remove(placed, i)
						break
					end
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(stepPlaced, dt)
	if not ok then warn("[ItemHandler] placed step: " .. tostring(err)) end
end)

-- ===== v114 Balloons: 3 balloons carry you up; every hit you take pops one =====
local freezeOn, rewindTo, pogoOn, rocketOn, beesOut, anvilDrop, groundUnderAny, fearOn, carpetOn, kiteOn, ghostOn, ghostOff, bowl -- v115-v120 (defined below)
local balloons = {} -- [char] = { root, model, n, untilT, startY, def }
ItemHandler.balloons = balloons
local BALLOON_ORDER = { "BalloonBunch_Blue", "BalloonBunch_Yellow", "BalloonBunch_Red" }
local function balloonEnd(char, popped)
	local b = balloons[char]
	if not b then return end
	balloons[char] = nil
	pcall(function() char:SetAttribute("SOPBalloons", nil) end)
	local bv = b.root and b.root:FindFirstChild("SOPBalloon")
	if bv then bv:Destroy() end
	if b.model and b.model.Parent then b.model:Destroy() end
	if not popped and b.root and b.root.Parent then
		-- the time ran out: let them down gently for a beat instead of dropping them
		local f = Instance.new("BodyVelocity")
		f.Name = "SOPBalloonFall"
		f.MaxForce = Vector3.new(0, 6e4, 0)
		f.Velocity = Vector3.new(0, b.def.endFall or -9, 0)
		f.P = 2000
		f.Parent = b.root
		Debris:AddItem(f, 1.6)
	end
	fxEvent:FireAllClients("balloonEnd", char, popped == true)
end
ItemHandler.balloonEnd = balloonEnd
local function balloonPop(model)
	local b = balloons[model]
	if not b then return end
	b.n -= 1
	local name = BALLOON_ORDER[3 - b.n] -- blue, then yellow, then red
	local part = b.model and b.model:FindFirstChild(name)
	local at = part and part.Position or (b.root.Position + Vector3.new(0, 5, 0))
	if part then part:Destroy() end
	if b.n == 2 and b.model then local sh = b.model:FindFirstChild("BalloonBunch_Shine") if sh then sh:Destroy() end end
	model:SetAttribute("SOPBalloons", math.max(0, b.n))
	fxEvent:FireAllClients("balloonPop", model, at, b.n)
	if b.n <= 0 then balloonEnd(model, true) end
end
ItemHandler.balloonPop = balloonPop
local function balloonUp(char, root, def, tool)
	balloonEnd(char, true)
	local m = Instance.new("Model")
	m.Name = "SOPBalloons"
	local h = tool and tool:FindFirstChild("Handle")
	-- the bunch is held up from the right shoulder: strings from the hand, balloons over the head
	local base = root.CFrame * CFrame.new(1.1, 0.4, 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h and p.Name ~= "BalloonBunch_Ribbon" then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	balloons[char] = { root = root, model = m, n = 3, untilT = os.clock() + (def.duration or 7), startY = root.Position.Y, def = def }
	char:SetAttribute("SOPBalloons", 3)
	fxEvent:FireAllClients("balloons", char, def.duration or 7)
end
ItemHandler.balloonUp = balloonUp
local balloonAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(balloons) == nil then return end
	balloonAcc += dt
	if balloonAcc < 0.05 then return end
	balloonAcc = 0
	local now = os.clock()
	for char, b in pairs(balloons) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not b.root.Parent or not hum or hum.Health <= 0 or now > b.untilT then
			balloonEnd(char, not (char.Parent and hum and hum.Health > 0))
		elseif not b.root:FindFirstChild("SOPItemKnock") then -- a knock in progress owns the flight
			local bv = b.root:FindFirstChild("SOPBalloon")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPBalloon"
				bv.MaxForce = Vector3.new(0, 4e4, 0) -- vertical only: walking still steers you through the air
				bv.P = 2500
				bv.Parent = b.root
			end
			local vy = (b.def.rise or { 9, 3, -4 })[4 - math.clamp(b.n, 1, 3)]
			if b.root.Position.Y > b.startY + (b.def.maxRise or 16) then vy = math.min(vy, 0) end
			bv.Velocity = Vector3.new(0, vy, 0)
		end
	end
end)

-- ===== v114 Decoy / Cannon / Trampoline step (placed kinds, run beside stepPlaced) =====
local function decoyPop(e)
	removePlaced(e, 0)
	blast(e.def.id, e.def.place, e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
	fxEvent:FireAllClients("decoyPop", e.pos + Vector3.new(0, 2.5, 0))
end
local function moveModel(m, cf0, cf1)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CFrame = cf1 * cf0:ToObjectSpace(p.CFrame) end
	end
end
local extraAcc = 0
local function stepExtra(dt)
	extraAcc += dt
	if extraAcc < 0.05 then return end
	extraAcc = 0
	local now = os.clock()
	for i = #placed, 1, -1 do
		local e = placed[i]
		local p = e.def.place
		if e.dead or not e.model.Parent then
			-- stepPlaced tidies the list
		elseif e.kind == "decoy" then
			if now - e.t0 >= (p.life or 8) then
				decoyPop(e)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), e.owner, p.trigger or 5)) do
					decoyPop(e)
					break
				end
			end
		elseif e.kind == "cannon" then
			e.shots = e.shots or 0
			e.nextShot = e.nextShot or (e.t0 + (p.armTime or 0.9))
			local ownerGone = not (e.owner and e.owner.Parent) or not (e.owner:FindFirstChildOfClass("Humanoid") and e.owner:FindFirstChildOfClass("Humanoid").Health > 0)
			if ownerGone or e.shots >= (p.shots or 3) or now - e.t0 > (p.life or 7.5) then -- v116: a dead owner's cannon stops (it'd aim at their respawn)
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("cannonDone", e.model)
			elseif now >= e.nextShot then
				local muzzleLocal = CFrame.new(0, 1.18, -1.35)
				local best, bd = nil, p.range or 110
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local dd = (t.root.Position - e.pos).Magnitude
					if dd < bd and dd > 4 and not (t.player and e.ownerId ~= 0 and t.player.UserId == e.ownerId) then best, bd = t, dd end
				end
				if best then
					e.nextShot = now + (p.interval or 1.8)
					local proj = e.def.proj
					local speed = proj.speedMax or 92
					local aim = best.root.Position
					local v = best.root.AssemblyLinearVelocity
					aim += Vector3.new(v.X, 0, v.Z) * math.clamp(bd / speed, 0, 1.2) * 0.6 -- leads a little
					local flat = Vector3.new(aim.X - e.pos.X, 0, aim.Z - e.pos.Z)
					if flat.Magnitude > 0.5 then
						local cf1 = CFrame.lookAt(e.pos, e.pos + flat.Unit)
						e.cf = e.cf or CFrame.lookAt(e.pos, e.pos + e.dir)
						moveModel(e.model, e.cf, cf1)
						e.cf = cf1
					end
					local muzzle = (e.cf or CFrame.new(e.pos)) * muzzleLocal
					local dir = Ballistics.solve(muzzle.Position, aim, speed, proj.gravity, false)
					if dir then
						dir = Ballistics.jitter(dir, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2)
						local launched = launch(e.def, e.owner, e.knocker, e.ownerId, muzzle.Position, dir, 1, 0)
						if launched then
							e.shots += 1
							fxEvent:FireAllClients("cannon", e.model, muzzle.Position, dir)
						end
					end
				else
					e.nextShot = now + 0.3
				end
			end
		elseif e.kind == "jack" then -- v117 Jack-in-the-Box: punches whoever walks in front of it
			e.punches = e.punches or 0
			if now - e.t0 > (p.life or 20) or e.punches >= (p.punches or 3) then
				removePlaced(e, 0.5)
			elseif now - e.t0 >= (p.armTime or 0.6) and now >= (e.rearmAt or 0) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), (p.reach or 7) + 3)) do
					local d = t.root.Position - e.pos
					local fwd = d:Dot(e.dir)
					local side = (Vector3.new(d.X, 0, d.Z) - e.dir * fwd).Magnitude
					if fwd > 0.5 and fwd <= (p.reach or 7) and side <= (p.width or 3.5) and d.Y > -1 and d.Y < 6 then
						e.punches += 1
						e.rearmAt = now + (p.rearm or 1.2)
						fxEvent:FireAllClients("jack", e.model, e.dir, t.model)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, e.dir, p.knock or 48, p.lift or 0.4, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 48)
						end
						break
					end
				end
			end
		elseif e.kind == "icefloor" then -- v117 Slippery Potion patch: keep sliding the way you were going
			local pp = e.def.proj
			if now - e.t0 > (pp.iceTime or 8) then
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("iceGone", e.model)
			else
				e.slide = e.slide or {}
				local R = pp.iceRadius or 3.2
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, R + 4)) do
					local d = t.root.Position - e.pos
					local on = Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -0.5 and d.Y < 4.5
					local bv = t.root:FindFirstChild("SOPIceSlide")
					if on and not t.root:FindFirstChild("SOPItemKnock") then
						local v = t.root.AssemblyLinearVelocity
						local hv = Vector3.new(v.X, 0, v.Z)
						local s = e.slide[t.model]
						if not s then
							-- first touch: whatever way you were moving (or facing), you're going that way now
							local dir = hv.Magnitude > 2 and hv.Unit or Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z).Unit
							s = { v = dir * math.max(hv.Magnitude, 18) }
							e.slide[t.model] = s
							fxEvent:FireAllClients("slip", t.model)
						end
						-- barely steer: 10% of your own movement blends in each tick
						if hv.Magnitude > 1 then s.v = s.v:Lerp(hv.Unit * s.v.Magnitude, 0.1) end
						if not bv then
							bv = Instance.new("BodyVelocity")
							bv.Name = "SOPIceSlide"
							bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
							bv.P = 2000
							bv.Parent = t.root
							Debris:AddItem(bv, 0.3) -- short-lived and re-made while you're on the ice: nothing lingers if the patch goes
						end
						bv.Velocity = s.v
					else
						if bv then bv:Destroy() end
						if not on then e.slide[t.model] = nil end
					end
				end
			end
		elseif e.kind == "tornado" then -- v118 Tornado: wanders forward, flings anyone it touches
			if now - e.t0 > (p.life or 6) then
				removePlaced(e, 0.4)
				fxEvent:FireAllClients("tornadoGone", e.model)
			else
				e.cf = e.cf or CFrame.new(e.pos)
				local wob = math.sin((now - e.t0) * 1.7) * 0.6
				local dir = (e.dir + Vector3.new(e.dir.Z, 0, -e.dir.X) * wob).Unit
				local np = e.pos + dir * (p.speed or 7) * 0.05
				local cf1 = CFrame.new(np) * CFrame.Angles(0, (now - e.t0) * 9, 0)
				moveModel(e.model, e.cf, cf1)
				e.cf = cf1
				e.pos = np
				for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), nil, (p.radius or 4.5) + 2)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 4.5) and d.Y > -2 and d.Y < 8 and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1.2
						if CombatUtil.isProtected(t.model) then -- v200: the owner's own Shield blocks their Tornado too
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = dir end
							local side = Vector3.new(-fl.Z, 0, fl.X) -- spun out sideways as well as away
							if push(t.root, fl.Unit + side.Unit * 0.6, p.knock or 44, p.lift or 1.1, t.model ~= e.owner and e.knocker or nil) then
								fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 44)
							end
						end
					end
				end
			end
		elseif e.kind == "pinata" then -- v116 Pinata
			if now - e.t0 >= (p.fuse or 1.6) then ItemHandler.pinataBurst(e) end
		elseif e.kind == "cloud" then -- v115 Cloud Jar
			if now - e.t0 > (p.life or 7) then
				local f = e.model:FindFirstChild("CloudFloor")
				if f then f:Destroy() end
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("cloudGone", e.model)
			end
		elseif e.kind == "boombox" then -- v122 Boombox: every beat makes everyone near it (not the owner) HOP and stumble out
			e.beats = e.beats or 0
			if e.beats >= (p.beats or 4) then
				fxEvent:FireAllClients("boomboxGone", e.pos, e.model)
				removePlaced(e, 0.4)
			elseif now - e.t0 >= (p.first or 0.8) + e.beats * (p.every or 1.5) then
				e.beats += 1
				for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), (p.radius or 13) + 3)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 13) and math.abs(d.Y) < 8 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, d, p.knock or 14, p.lift or 2.4, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 14)
						end
					end
				end
				fxEvent:FireAllClients("beat", e.pos, e.model, e.beats, p.radius or 13)
			end
		elseif e.kind == "tramp" then
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				e.combo = e.combo or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 2) + 5)) do
					local d = t.root.Position - e.pos
					local vy = t.root.AssemblyLinearVelocity.Y
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -0.5 and d.Y < 4.6 and vy < 4
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 0.45
						local c = e.combo[t.model]
						local n = (c and now - c.t < (p.combo or 1.6)) and math.min(c.n + 1, #(p.bounce or { 70 })) or 1
						e.combo[t.model] = { n = n, t = now }
						for _, nm in ipairs({ "SOPTrampUp", "SOPBalloonFall" }) do local o = t.root:FindFirstChild(nm) if o then o:Destroy() end end
						local up = Instance.new("BodyVelocity")
						up.Name = "SOPTrampUp"
						up.MaxForce = Vector3.new(0, 1e5, 0) -- straight up: your sideways speed carries on
						up.Velocity = Vector3.new(0, (p.bounce or { 70 })[n], 0)
						up.P = 3000
						up.Parent = t.root
						Debris:AddItem(up, 0.14)
						if t.model ~= e.owner and e.knocker then KnockTag:tag(t.model, e.knocker) end -- v229: bounced by an enemy's trampoline = their hit (attribution only, like the Jump Pad)
						t.model:SetAttribute("LastPadLaunch", os.clock())
						fxEvent:FireAllClients("tramp", e.def.id, e.pos, t.model, e.model, n)
					end
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(stepExtra, dt)
	if not ok then warn("[ItemHandler] placed v114 step: " .. tostring(err)) end
end)

-- ===== v115 batch G1 helpers =====
-- Freeze Ray: frozen solid (no moving, jumping or items); the next hit shatters the ice for extra knockback (push())
local freezeTok = setmetatable({}, { __mode = "k" })
function freezeOn(model, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local r = model:FindFirstChild("HumanoidRootPart")
	if not hum or not r then return end
	if (model:GetAttribute("SOPFreezeGraceUntil") or 0) > os.clock() then return "grace" end -- v732: just-shattered fighters get a short grace; the shooter keeps the charge
	local dur = def.duration or 1.5
	if (model:GetAttribute("SOPWetUntil") or 0) > os.clock() then dur *= 2 end -- v128: soaked people freeze solid for twice as long
	local tok = {}
	freezeTok[model] = tok
	CombatUtil.setMod(hum, "item_freeze", { freeze = true, noJump = true, noExtend = true }, dur)
	model:SetAttribute("SOPFrozenUntil", os.clock() + dur)
	model:SetAttribute("SOPShatter", def.shatter or 1.4)
	pcall(function() local v = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0) end)
	fxEvent:FireAllClients("freeze", model, dur)
	task.delay(dur, function()
		if freezeTok[model] ~= tok then return end
		freezeTok[model] = nil
		if model.Parent and (model:GetAttribute("SOPFrozenUntil") or 0) > 0 then
			model:SetAttribute("SOPFrozenUntil", nil)
			fxEvent:FireAllClients("thaw", model)
		end
	end)
end
ItemHandler.freezeOn = freezeOn
-- Honey Pot: sticky hands, no items for a few seconds (perform() refuses)
function ItemHandler.honeyOn(model, dur)
	model:SetAttribute("SOPHoneyUntil", os.clock() + dur)
	fxEvent:FireAllClients("honey", model, dur)
end
-- Hourglass: where everyone was over the last few seconds (5 Hz), to rewind to
local trail = setmetatable({}, { __mode = "k" }) -- [model] = { {t, cf}, ... } oldest first
ItemHandler.trail = trail
local trailAcc = 0
RunService.Heartbeat:Connect(function(dt)
	trailAcc += dt
	if trailAcc < 0.2 then return end
	trailAcc = 0
	local now = os.clock()
	local ok = pcall(function()
		for _, e in ipairs(CombatUtil.getTargets(nil)) do
			local list = trail[e.model]
			if not list then list = {} trail[e.model] = list end
			table.insert(list, { t = now, cf = e.root.CFrame })
			while #list > 0 and now - list[1].t > 5 do table.remove(list, 1) end
		end
	end)
	if not ok then table.clear(trail) end
end)
function rewindTo(char, root, def)
	local list = trail[char]
	if not list or #list == 0 then return false end
	local want = os.clock() - (def.rewind or 3)
	local pick = list[1]
	for _, s in ipairs(list) do if s.t <= want then pick = s else break end end
	local from = root.Position
	for _, n in ipairs({ "SOPItemKnock", "SOPPadUp", "SOPPadFwd", "SOPGrapple", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPTrampUp", "SOPBalloonFall" }) do
		local o = root:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local p = pick.cf.Position + Vector3.new(0, 0.3, 0)
	local look = Vector3.new(pick.cf.LookVector.X, 0, pick.cf.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	root.CFrame = CFrame.lookAt(p, p + look.Unit)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	char:SetAttribute("LastTeleport", os.clock())
	table.clear(list) -- no double rewinds into the same past
	fxEvent:FireAllClients("rewind", char, from, p)
	return true
end
ItemHandler.rewindTo = rewindTo
-- Cloud Jar: a solid cloud at your feet in front of you, even over the void; falling = right under you
function ItemHandler.placeCloud(char, root, knocker, ownerId, def, look)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local feet = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local vy = root.AssemblyLinearVelocity.Y
	local spot
	if vy < -12 then
		spot = root.Position - Vector3.new(0, feet + 1.6, 0) -- you'll land on it in a moment
	else
		spot = root.Position + look * (def.place.ahead or 5) - Vector3.new(0, feet + 1.0, 0) -- top level with your feet
	end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CloudPlatform")
	local cf = CFrame.lookAt(spot, spot + look)
	local m = Instance.new("Model")
	m.Name = "SOPCloud"
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.CFrame = cf * tpl:GetPivot():ToObjectSpace(p.CFrame)
				c.Parent = m
			end
		end
	end
	local col = Instance.new("Part")
	col.Name = "CloudFloor"
	col.Size = Vector3.new(4.8, 1, 2.6)
	col.Transparency = 1
	col.Anchored = true col.CanCollide = true col.CanQuery = false col.CanTouch = false col.CastShadow = false
	col.CFrame = cf * CFrame.new(0, 0.6, 0)
	col.Parent = m
	m.Parent = placedFolder
	m:SetAttribute("Owner", ownerId)
	local mine = {}
	for _, e in ipairs(placed) do if not e.dead and e.kind == "cloud" and e.owner == char then table.insert(mine, e) end end
	while #mine >= (def.place.maxPerOwner or 2) do removePlaced(table.remove(mine, 1)) end
	table.insert(placed, { kind = "cloud", model = m, owner = char, knocker = knocker, ownerId = ownerId, pos = spot, t0 = os.clock(), def = def,
		dir = look, cool = {} })
	fxEvent:FireAllClients("placed", def.id, spot + Vector3.new(0, 0.8, 0), m, 0)
	fxEvent:FireAllClients("cloud", spot, m, def.place.life or 7)
	return true
end

-- ===== v116 batch G2 helpers =====
local function feetOf(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	return (hum and hum.HipHeight or 2) + root.Size.Y / 2
end
local function groundUnder(char, pos, depth)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, projFolder }
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- Pogo Stick: bounce non-stop for a few seconds; land on someone to stomp them
local pogos = {}
ItemHandler.pogos = pogos
function pogoOn(char, root, def, knocker, tool)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	pogos[char] = { root = root, hum = hum, def = def, knocker = knocker, untilT = os.clock() + (def.duration or 6), nextBounce = 0 }
	CombatUtil.setMod(hum, "item_pogo", { mult = def.speedMult or 1.25 }, def.duration or 6)
	fxEvent:FireAllClients("pogo", char, def.duration or 6)
end
local function pogoBounce(p, vy)
	local o = p.root:FindFirstChild("SOPPogoUp")
	if o then o:Destroy() end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPPogoUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, vy, 0)
	up.P = 3000
	up.Parent = p.root
	Debris:AddItem(up, 0.12)
end
local pogoAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(pogos) == nil then return end
	pogoAcc += dt
	if pogoAcc < 0.05 then return end
	pogoAcc = 0
	local now = os.clock()
	for char, p in pairs(pogos) do
		local ok, err = pcall(function()
			if not char.Parent or not p.root.Parent or p.hum.Health <= 0 or now > p.untilT then
				pogos[char] = nil
				fxEvent:FireAllClients("pogoEnd", char)
				return
			end
			if p.root:FindFirstChild("SOPItemKnock") then return end -- knocked: no bouncing out of it
			local v = p.root.AssemblyLinearVelocity
			if v.Y < -8 then -- coming down: anyone right under us gets stomped
				for _, t in ipairs(CombatUtil.inRadius(p.root.Position - Vector3.new(0, 4, 0), char, 4.5)) do
					local d = t.root.Position - p.root.Position
					p.stomped = p.stomped or {}
					if d.Y < -2 and d.Y > -7.5 and Vector3.new(d.X, 0, d.Z).Magnitude < 3.4 and (p.stomped[t.model] or 0) < now then
						p.stomped[t.model] = now + 0.6
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = Vector3.new(p.root.CFrame.LookVector.X, 0, p.root.CFrame.LookVector.Z) end
							if push(t.root, fl, p.def.stomp or 42, p.def.stompLift or 0.6, p.knocker) then
								fxEvent:FireAllClients("hit", p.def.id, t.root.Position + Vector3.new(0, 2, 0), t.model, 0, p.def.stomp or 42)
								fxEvent:FireAllClients("stomp", char, t.model)
							end
						end
						pogoBounce(p, (p.def.bounce or 58) * 1.15)
						p.nextBounce = now + 0.35
						break
					end
				end
			end
			if now >= p.nextBounce and v.Y <= 2 and groundUnder(char, p.root.Position, feetOf(char, p.root) + 0.9) then
				pogoBounce(p, p.def.bounce or 58)
				p.nextBounce = now + 0.35
				fxEvent:FireAllClients("pogoBoing", char)
			end
		end)
		if not ok then pogos[char] = nil warn("[ItemHandler] pogo: " .. tostring(err)) end
	end
end)
-- Rocket Boots: up, then a dive-slam ahead with a shockwave where you land
local rockets = {}
ItemHandler.rockets = rockets
function rocketOn(char, root, def, knocker, ownerId, tool)
	local h = tool and tool:FindFirstChild("Handle")
	local m = Instance.new("Model")
	m.Name = "SOPRocketBoots"
	local base = root.CFrame * CFrame.new(0, -feetOf(char, root), 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	for _, n in ipairs({ "SOPItemKnock", "SOPRocketUp", "SOPRocketDive" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPRocketUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, def.upSpeed or 78, 0)
	up.P = 3000
	up.Parent = root
	Debris:AddItem(up, def.upTime or 0.45)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	rockets[char] = { root = root, def = def, knocker = knocker, ownerId = ownerId, model = m, t0 = os.clock(), phase = "up", look = look.Unit }
	fxEvent:FireAllClients("rocketUp", char)
end
local function rocketEnd(char, r)
	rockets[char] = nil
	local o = r.root and r.root:FindFirstChild("SOPRocketDive")
	if o then o:Destroy() end
	if r.model and r.model.Parent then Debris:AddItem(r.model, 0.4) end
end
local rocketAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(rockets) == nil then return end
	rocketAcc += dt
	if rocketAcc < 0.03 then return end
	rocketAcc = 0
	local now = os.clock()
	for char, r in pairs(rockets) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not r.root.Parent or not hum or hum.Health <= 0 or now - r.t0 > 3 then
				rocketEnd(char, r)
				return
			end
			if r.root:FindFirstChild("SOPItemKnock") then rocketEnd(char, r) return end -- shot out of the sky
			if r.phase == "up" and now - r.t0 >= (r.def.upTime or 0.45) + 0.15 then
				-- pick the landing spot: ground up to `reach` ahead (nearest first), else straight down
				local pos = r.root.Position
				local target
				for _, dist in ipairs({ r.def.reach or 18, 13, 8 }) do
					local g = groundUnder(char, pos + r.look * dist, 70)
					if g then target = g.Position break end
				end
				local g0 = target == nil and groundUnder(char, pos, 70)
				target = target or (g0 and g0.Position) or (pos + r.look * 6 - Vector3.new(0, 30, 0))
				r.target = target
				r.phase = "dive"
				r.tDive = now
				local o = r.root:FindFirstChild("SOPRocketUp") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPRocketDive"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = (target + Vector3.new(0, feetOf(char, r.root), 0) - pos).Unit * (r.def.diveSpeed or 120)
				bv.P = 4000
				bv.Parent = r.root
				fxEvent:FireAllClients("rocketDive", char, target)
			elseif r.phase == "dive" then
				local feet = feetOf(char, r.root)
				local landed = groundUnder(char, r.root.Position, feet + 1.6) ~= nil
				local close = (r.root.Position - (r.target + Vector3.new(0, feet, 0))).Magnitude < 2.5
				if landed or close or now - r.tDive > 1.1 then
					local at = r.root.Position - Vector3.new(0, feet - 0.5, 0)
					rocketEnd(char, r)
					pcall(function() local v = r.root.AssemblyLinearVelocity r.root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, math.max(v.Y, -20), v.Z * 0.2) end)
					if landed or close then
						blast(r.def.id, r.def, at, char, r.knocker, r.ownerId, r.look)
						fxEvent:FireAllClients("slam", r.def.id, at, r.def.blastRadius or 11, char)
					end
				end
			end
		end)
		if not ok then rocketEnd(char, r) warn("[ItemHandler] rocket: " .. tostring(err)) end
	end
end)
-- Pinata: shakes, then bursts into candy bombs all around it
local function pinataBurst(e)
	removePlaced(e, 0)
	local p = e.def.place
	local n = p.candies or 5
	local origin = e.pos + Vector3.new(0, 2, 0)
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i - 1) * (math.pi * 2 / n)
		local dir = Vector3.new(math.cos(a) * 0.57, 0.82, math.sin(a) * 0.57).Unit
		launch(e.def, e.owner, e.knocker, e.ownerId, origin, dir, 1, 0)
	end
	fxEvent:FireAllClients("pinataBurst", origin)
end
ItemHandler.pinataBurst = pinataBurst

-- ===== v117 batch H1 helpers =====
function groundUnderAny(exclude, pos, depth)
	-- (v138: also ItemHandler.groundUnderAny for code above the forward declaration)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { exclude, projFolder, placedFolder }
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- Anvil: drops on the marked spot; whoever is still standing there is stunned and knocked away
function anvilDrop(spot, def, owner, knocker, ownerId)
	local hits = 0
	for _, t in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 3, 0), owner, (def.radius or 4) + 1)) do
		local d = t.root.Position - spot
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.radius or 4) and d.Y > -2 and d.Y < 9 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude < 0.3 then fl = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
				if push(t.root, fl, def.knock or 40, def.lift or 0.25, knocker) then
					local hum = t.model:FindFirstChildOfClass("Humanoid")
					if hum then CombatUtil.setMod(hum, "item_anvil", { freeze = true, noJump = true }, def.stun or 1) end
					hits += 1
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
				end
			end
		end
	end
	fxEvent:FireAllClients("anvilDrop", spot, hits)
end
ItemHandler.anvilDrop = anvilDrop
-- Slippery Potion: an ice patch on the ground
function ItemHandler.icePatch(pr, spot)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("IceFloor")
	local m = Instance.new("Model")
	m.Name = "SOPIceFloor"
	local cf = CFrame.new(spot + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.CFrame = cf * tpl:GetPivot():ToObjectSpace(p.CFrame)
				c.Parent = m
			end
		end
		pcall(function() m:ScaleTo(((pr.def.proj.iceRadius or 3.2) * 2) / 6) end)
	end
	m.Parent = placedFolder
	table.insert(placed, { kind = "icefloor", model = m, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, pos = spot, t0 = os.clock(),
		def = pr.def, dir = Vector3.new(0, 0, -1), cool = {} })
	fxEvent:FireAllClients("ice", spot, pr.def.proj.iceRadius or 3.2)
end
-- Bee Hive: bees that hunt the nearest enemies (server-moved models everyone sees)
local bees = {}
ItemHandler.bees = bees
function beesOut(char, root, def, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bee")
	for i = 1, (def.bees or 3) do
		local a = (i / (def.bees or 3)) * math.pi * 2
		local p0 = root.Position + Vector3.new(math.cos(a) * 1.5, 2.5, math.sin(a) * 1.5)
		local m
		if tpl then
			m = tpl:Clone()
			for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			pcall(function() m:ScaleTo(1.6) end)
		else
			m = Instance.new("Model")
			local p = Instance.new("Part") p.Size = Vector3.new(0.5, 0.5, 0.8) p.Color = Color3.fromRGB(250, 200, 40) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
			m.PrimaryPart = p
		end
		m.Name = "SOPBee"
		m:PivotTo(CFrame.new(p0))
		m.Parent = placedFolder
		table.insert(bees, { model = m, pos = p0, vel = Vector3.new(math.cos(a), 1, math.sin(a)) * 12, owner = char, knocker = knocker, ownerId = ownerId,
			def = def, t0 = os.clock(), wob = math.random() * 6 })
	end
	fxEvent:FireAllClients("bees", char)
end
-- v131 Spiked Shell: one big spinning shell in the bee system, hunting the farthest enemy
function ItemHandler.shellOut(char, root, def, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("SpikedShell")
	local p0 = root.Position + root.CFrame.LookVector * 2 + Vector3.new(0, 0.5, 0)
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
		pcall(function() m:ScaleTo(2.2) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Size = Vector3.new(2, 1, 2) p.Color = Color3.fromRGB(60, 90, 200) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPShell"
	m:PivotTo(CFrame.new(p0))
	m.Parent = placedFolder
	local b = { model = m, pos = p0, vel = root.CFrame.LookVector * 20 + Vector3.new(0, 4, 0), owner = char, knocker = knocker, ownerId = ownerId,
		def = def, t0 = os.clock(), wob = 0 }
	table.insert(bees, b)
	fxEvent:FireAllClients("shell", char, m)
	return b
end
local beeAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #bees == 0 then return end
	beeAcc += dt
	if beeAcc < 1 / 30 then return end
	local step = beeAcc
	beeAcc = 0
	local now = os.clock()
	local ok, err = pcall(function()
		for i = #bees, 1, -1 do
			local b = bees[i]
			local def = b.def
			if not b.model.Parent or now - b.t0 > (def.beeLife or 4.5) then
				if b.model.Parent then fxEvent:FireAllClients("beeGone", b.pos) b.model:Destroy() end
				table.remove(bees, i)
				continue
			end
			-- the nearest enemy (not the owner); each bee keeps its own target once it has one
			if not (b.target and b.target.root.Parent and b.target.hum.Health > 0) then
				b.target = nil
				local bd = def.seek or 60
				local far = -1 -- v131 Spiked Shell: hunts the FARTHEST one (from where it was let go) instead
				for _, t in ipairs(CombatUtil.getTargets(b.owner)) do
					local dd = (t.root.Position - b.pos).Magnitude
					if not (t.player and b.ownerId ~= 0 and t.player.UserId == b.ownerId) then
						if def.seekFar then
							if dd < bd and dd > far then b.target, far = t, dd end
						elseif dd < bd then b.target, bd = t, dd end
					end
				end
			end
			local want
			if b.target then
				want = ((b.target.root.Position + Vector3.new(0, 1, 0)) - b.pos).Unit * (def.beeSpeed or 34)
			else
				want = Vector3.new(math.sin(now * 3 + b.wob), 0.2, math.cos(now * 3 + b.wob)) * 8
			end
			b.vel = b.vel:Lerp(want, math.clamp(step * 4, 0, 1))
			b.pos += b.vel * step + Vector3.new(0, math.sin(now * 12 + b.wob) * 0.05, 0)
			local look = b.vel.Magnitude > 0.5 and b.vel.Unit or Vector3.new(0, 0, -1)
			if def.seekFar then -- v131: the shell stays flat and spins
				b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, now * 14, 0))
			else
				b.model:PivotTo(CFrame.lookAt(b.pos, b.pos + look))
			end
			if b.target and (b.target.root.Position - b.pos).Magnitude < 2.6 then
				local t = b.target
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					local fl = Vector3.new(b.vel.X, 0, b.vel.Z)
					if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.sting or 18, def.stingLift or 0.3, b.knocker) then
						CombatUtil.setMod(t.hum, "item_bee", { mult = def.stingSlow or 0.7 }, def.slowTime or 1)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, b.ownerId, def.sting or 18)
						fxEvent:FireAllClients("sting", t.model)
					end
				end
				b.model:Destroy()
				table.remove(bees, i)
			end
		end
	end)
	if not ok then warn("[ItemHandler] bees: " .. tostring(err)) end
end)

-- ===== v118 batch H2 helpers =====
-- Megaphone: feared targets run away from you for a moment (no control)
function fearOn(t, away, def, knocker)
	local dur = def.fearTime or 1.4
	for _, n in ipairs({ "SOPFear" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFear"
	bv.MaxForce = Vector3.new(3e4, 0, 3e4)
	bv.Velocity = away * (def.fearSpeed or 20)
	bv.P = 2500
	bv.Parent = t.root
	Debris:AddItem(bv, dur)
	pcall(function() t.root.CFrame = CFrame.lookAt(t.root.Position, t.root.Position + away) end)
	CombatUtil.setMod(t.hum, "item_fear", { noJump = true }, dur)
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("fear", t.model, dur)
end
ItemHandler.fearOn = fearOn
ItemHandler.groundUnderAny = groundUnderAny -- v138
-- Magic Carpet: level flight forward wherever you face; a knock ends it
local carpets = {}
ItemHandler.carpets = carpets
local function carpetEnd(char, c)
	carpets[char] = nil
	local o = c.root and c.root:FindFirstChild("SOPCarpet")
	if o then o:Destroy() end
	if c.model and c.model.Parent then c.model:Destroy() end
	fxEvent:FireAllClients("carpetEnd", char)
end
function carpetOn(char, root, def, tool)
	local old = carpets[char]
	if old then carpetEnd(char, old) end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CarpetFlat")
	local m = Instance.new("Model")
	m.Name = "SOPCarpetRide"
	local feet = (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").HipHeight or 2) + root.Size.Y / 2
	local base = root.CFrame * CFrame.new(0, -feet - 0.05, 0)
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * tpl:GetPivot():ToObjectSpace(p.CFrame)
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	carpets[char] = { root = root, model = m, def = def, untilT = os.clock() + (def.duration or 6), y = root.Position.Y + 1.5 }
	fxEvent:FireAllClients("carpet", char, def.duration or 6)
end
local carpetAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(carpets) == nil then return end
	carpetAcc += dt
	if carpetAcc < 0.05 then return end
	carpetAcc = 0
	local now = os.clock()
	for char, c in pairs(carpets) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not c.root.Parent or not hum or hum.Health <= 0 or now > c.untilT or c.root:FindFirstChild("SOPItemKnock") then
			carpetEnd(char, c)
		else
			local bv = c.root:FindFirstChild("SOPCarpet")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPCarpet"
				bv.MaxForce = Vector3.new(3e4, 6e4, 3e4)
				bv.P = 2500
				bv.Parent = c.root
			end
			local look = Vector3.new(c.root.CFrame.LookVector.X, 0, c.root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local vy = math.clamp((c.y - c.root.Position.Y) * 3, -10, 10)
			bv.Velocity = look * (c.def.speed or 30) + Vector3.new(0, vy, 0)
		end
	end
end)
-- Kite: whenever you're in the air: slow sink + a forward sail
local kites = {}
ItemHandler.kites = kites
function kiteOn(char, root, def)
	kites[char] = { root = root, def = def, untilT = os.clock() + (def.duration or 8) }
	fxEvent:FireAllClients("kite", char, def.duration or 8)
end
local kiteAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(kites) == nil then return end
	kiteAcc += dt
	if kiteAcc < 0.05 then return end
	kiteAcc = 0
	local now = os.clock()
	for char, k in pairs(kites) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		local bv = k.root:FindFirstChild("SOPKite")
		if not char.Parent or not k.root.Parent or not hum or hum.Health <= 0 or now > k.untilT then
			kites[char] = nil
			if bv then bv:Destroy() end
			fxEvent:FireAllClients("kiteEnd", char)
		else
			local feet = (hum.HipHeight or 2) + k.root.Size.Y / 2
			local airborne = groundUnderAny(char, k.root.Position, feet + 1.2) == nil
			local v = k.root.AssemblyLinearVelocity
			if airborne and v.Y < 2 and not k.root:FindFirstChild("SOPItemKnock") then
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "SOPKite"
					bv.MaxForce = Vector3.new(1.5e4, 5e4, 1.5e4)
					bv.P = 2000
					bv.Parent = k.root
				end
				local look = Vector3.new(k.root.CFrame.LookVector.X, 0, k.root.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				bv.Velocity = look * (k.def.glideSpeed or 34) + Vector3.new(0, -(k.def.glideFall or 6), 0)
			elseif bv then
				bv:Destroy()
			end
		end
	end
end)

-- ===== v120 batch I1 helpers =====
-- Ghost Potion: nearly invisible; bots skip you (BotAI reads SOPGhostUntil); ends early on a hit or an item use
local ghosts = {}
ItemHandler.ghosts = ghosts
function ghostOff(char)
	local g = ghosts[char]
	ghosts[char] = nil
	pcall(function() char:SetAttribute("SOPGhostUntil", nil) end)
	if not g then return end
	for p, t in pairs(g.parts) do if p.Parent then p.Transparency = t end end
	if g.hum and g.hum.Parent then g.hum.DisplayDistanceType = g.ddt end
	fxEvent:FireAllClients("ghostOff", char)
end
ItemHandler.ghostOff = ghostOff
function ghostOn(char, def)
	if ghosts[char] then ghostOff(char) end
	local g = { parts = {}, hum = char:FindFirstChildOfClass("Humanoid") }
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		elseif p:IsA("Decal") and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		end
	end
	if g.hum then g.ddt = g.hum.DisplayDistanceType g.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local untilT = os.clock() + (def.duration or 5)
	g.untilT = untilT
	ghosts[char] = g
	char:SetAttribute("SOPGhostUntil", untilT)
	fxEvent:FireAllClients("ghost", char, def.duration or 5)
	task.delay(def.duration or 5, function() if ghosts[char] == g then ghostOff(char) end end)
end
-- Hot Potato: stuck to a holder; touch someone to pass it; boom when the fuse runs out
local potatoes = {}
ItemHandler.potatoes = potatoes
local function potatoModel(holder)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("HotPotato")
	local r = holder:FindFirstChild("HumanoidRootPart")
	if not r then return nil end
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.3) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Size = Vector3.new(1, 0.8, 0.8) p.Color = Color3.fromRGB(190, 130, 70) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPHotPotato"
	m:PivotTo(r.CFrame * CFrame.new(0, 2.95, 0) * CFrame.Angles(0, math.rad(30), 0)) -- polish: sits on the head (was floating above it)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = r w.Parent = p end
	end
	m.Parent = holder
	return m
end
local function potatoGive(pt, holder)
	if pt.model and pt.model.Parent then pt.model:Destroy() end
	pt.prev, pt.prevUntil = pt.holder, os.clock() + 1.5 -- no instant pass-back to whoever just gave it to you
	pt.holder = holder
	pt.model = potatoModel(holder)
	pt.passCool = os.clock() + 0.6
	fxEvent:FireAllClients("potato", holder, math.max(0, pt.boomAt - os.clock()))
end
function ItemHandler.potatoOn(pr, victim)
	for _, pt in ipairs(potatoes) do if pt.holder == victim then return end end -- one at a time
	local pt = { def = pr.def, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, boomAt = os.clock() + (pr.def.proj.fuse or 4) }
	table.insert(potatoes, pt)
	potatoGive(pt, victim)
end
local potAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #potatoes == 0 then return end
	potAcc += dt
	if potAcc < 0.05 then return end
	potAcc = 0
	local now = os.clock()
	for i = #potatoes, 1, -1 do
		local pt = potatoes[i]
		local ok, err = pcall(function()
			local h = pt.holder
			local r = h and h.Parent and h:FindFirstChild("HumanoidRootPart")
			local hum = h and h:FindFirstChildOfClass("Humanoid")
			if not r or not hum or hum.Health <= 0 then
				if pt.model and pt.model.Parent then pt.model:Destroy() end
				table.remove(potatoes, i)
				return
			end
			local p = pt.def.proj
			if now >= pt.boomAt then
				if pt.model and pt.model.Parent then pt.model:Destroy() end
				table.remove(potatoes, i)
				local fl = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				push(r, fl.Magnitude > 0.05 and fl or Vector3.new(1, 0, 0), p.holderKnock or 62, p.lift or 0.6, pt.knocker ~= h and pt.knocker or nil)
				blast(pt.def.id, p, r.Position, h, pt.knocker, pt.ownerId, nil)
				fxEvent:FireAllClients("potatoBoom", r.Position, h)
				return
			end
			if now >= pt.passCool then
				for _, t in ipairs(CombatUtil.inRadius(r.Position, h, p.passRange or 3.6)) do
					local busy = false
					for _, o in ipairs(potatoes) do if o.holder == t.model then busy = true end end
					if t.model == pt.prev and now < (pt.prevUntil or 0) then busy = true end
					if not busy then potatoGive(pt, t.model) break end
				end
			end
		end)
		if not ok then table.remove(potatoes, i) warn("[ItemHandler] potato: " .. tostring(err)) end
	end
end)
-- Bowling Ball: rolls along the ground (follows the floor, drops off edges), bowls over everyone in its lane once
local balls = {}
ItemHandler.balls = balls
function bowl(char, root, def, look, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BowlingBall")
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(1.4, 1.4, 1.4) p.Color = Color3.fromRGB(40, 70, 170) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPBowlingBall"
	local feet = (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").HipHeight or 2) + root.Size.Y / 2
	local pos = root.Position + look * 2.5 - Vector3.new(0, feet - 0.7, 0)
	m:PivotTo(CFrame.new(pos))
	m.Parent = placedFolder
	table.insert(balls, { model = m, pos = pos, dir = look, vy = 0, owner = char, knocker = knocker, ownerId = ownerId, def = def, t0 = os.clock(), hit = {}, spin = 0 })
end
local ballAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #balls == 0 then return end
	ballAcc += dt
	if ballAcc < 1 / 30 then return end
	local step = ballAcc
	ballAcc = 0
	local now = os.clock()
	for i = #balls, 1, -1 do
		local b = balls[i]
		local ok, err = pcall(function()
			if not b.model.Parent or now - b.t0 > (b.def.rollTime or 2.6) or b.pos.Y < -200 then
				if b.model.Parent then fxEvent:FireAllClients("ballGone", b.pos) b.model:Destroy() end
				table.remove(balls, i)
				return
			end
			local np = b.pos + b.dir * (b.def.rollSpeed or 46) * step
			local g = groundUnderAny(b.owner, np + Vector3.new(0, 1.5, 0), 3.2)
			if g and b.vy <= 0 then
				np = Vector3.new(np.X, g.Position.Y + 0.7, np.Z)
				b.vy = 0
			else
				b.vy -= 120 * step -- off the edge: it drops
				np += Vector3.new(0, b.vy * step, 0)
			end
			b.pos = np
			b.spin += (b.def.rollSpeed or 46) * step / 0.7
			local axis = Vector3.new(b.dir.Z, 0, -b.dir.X)
			b.model:PivotTo(CFrame.new(np) * CFrame.fromAxisAngle(axis, -b.spin))
			for _, t in ipairs(CombatUtil.inRadius(np, b.owner, (b.def.radius or 2.4) + 2.5)) do
				local d = t.root.Position - np
				if not b.hit[t.model] and Vector3.new(d.X, 0, d.Z).Magnitude <= (b.def.radius or 2.4) and d.Y > -1.5 and d.Y < 5 then
					b.hit[t.model] = true
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, b.dir, b.def.knock or 50, b.def.lift or 0.3, b.knocker) then
						fxEvent:FireAllClients("hit", b.def.id, t.root.Position, t.model, b.ownerId, b.def.knock or 50)
						fxEvent:FireAllClients("strike", t.model, np)
					end
				end
			end
		end)
		if not ok then pcall(function() b.model:Destroy() end) table.remove(balls, i) warn("[ItemHandler] bowl: " .. tostring(err)) end
	end
end)

-- ===== v121 batch I2 helpers =====
-- Jetpack: each blast throws you hard the way you LOOK (up included), even in mid-air; the pack shows on your back
ItemHandler.jets = {}
function jetDash(char, root, def, dir)
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1 and dir.X == dir.X) and dir.Unit or Vector3.new(0, 1, 0)
	if d.Y < 0.15 then d = (d + Vector3.new(0, 0.15 - d.Y, 0)).Unit end -- never straight down into the void
	for _, n in ipairs({ "SOPJet", "SOPItemKnock", "SOPKite", "SOPBalloon", "SOPBalloonFall" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPJet"
	bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
	bv.P = 4000
	bv.Velocity = d * (def.dashSpeed or 64)
	bv.Parent = root
	Debris:AddItem(bv, def.dashTime or 0.35)
	-- the pack on your back while it fires (the Jetpack asset: up +Y, sticks out +Z = behind you, origin = the strap plate)
	local old = char:FindFirstChild("SOPJetpack")
	if old then old:Destroy() end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Jetpack")
	if tpl and torso then
		local m = tpl:Clone()
		m.Name = "SOPJetpack"
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.25) end)
		m:PivotTo(torso.CFrame * CFrame.new(0, 0.15, torso.Size.Z / 2))
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = torso w.Parent = p end
		end
		m.Parent = char
		Debris:AddItem(m, 1.1)
	end
	ItemHandler.jets[char] = os.clock() + (def.dashTime or 0.35)
	fxEvent:FireAllClients("jet", char, d, def.dashTime or 0.35)
end

-- Umbrella: open for 4 s: you PLOW through people (anyone you walk into is shoved along ahead of you), shots from the
-- front bounce off the canopy (panBlocks reads SOPUmbrellaUntil), and in the air you drift down slowly
local umbrellas = {}
ItemHandler.umbrellas = umbrellas
function umbrellaEnd(char)
	local u = umbrellas[char]
	umbrellas[char] = nil
	pcall(function() char:SetAttribute("SOPUmbrellaUntil", nil) end)
	if u and u.root then local o = u.root:FindFirstChild("SOPUmbrella") if o then o:Destroy() end end
	if u and u.model and u.model.Parent then u.model:Destroy() end
	fxEvent:FireAllClients("umbrellaEnd", char)
end
ItemHandler.umbrellaEnd = umbrellaEnd
function umbrellaUp(char, root, def, knocker, ownerId)
	local untilT = os.clock() + (def.duration or 4)
	-- polish: the open umbrella is held up OVER you, big (the hand-held copy hides while it's open)
	local tool = heldTool(char, "Umbrella")
	local m
	if tool then
		local h = tool:FindFirstChild("Handle")
		m = Instance.new("Model")
		m.Name = "SOPUmbrellaOpen"
		local base = root.CFrame * CFrame.new(0.45, 0.6, -0.15) * CFrame.Angles(0, 0, math.rad(-5))
		local sc = def.openScale or 1.5
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.Size = c.Size * sc
				local rel = h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new()
				c.CFrame = base * CFrame.new(rel.Position * sc) * rel.Rotation
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
				p.Transparency = 1
			end
		end
		m.Parent = char
	end
	umbrellas[char] = { root = root, def = def, untilT = untilT, knocker = knocker, ownerId = ownerId, last = {}, model = m }
	char:SetAttribute("SOPUmbrellaUntil", untilT)
	fxEvent:FireAllClients("umbrella", char, def.duration or 4)
end
local umbAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(umbrellas) == nil then return end
	umbAcc += dt
	if umbAcc < 0.05 then return end
	umbAcc = 0
	local now = os.clock()
	for char, u in pairs(umbrellas) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not u.root.Parent or not hum or hum.Health <= 0 or now > u.untilT then umbrellaEnd(char) return end
			local look = Vector3.new(u.root.CFrame.LookVector.X, 0, u.root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			-- plow: whoever is right in front of the canopy gets shoved along
			for _, t in ipairs(CombatUtil.inRadius(u.root.Position, char, (u.def.plowRange or 4.6) + 1)) do
				local d = t.root.Position - u.root.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				if flat.Magnitude <= (u.def.plowRange or 4.6) and math.abs(d.Y) < 4 and flat.Magnitude > 0.1 and flat.Unit:Dot(look) > 0.35 then
					if not u.last[t.model] or now - u.last[t.model] > (u.def.plowEvery or 0.4) then
						u.last[t.model] = now
						if push(t.root, look + flat.Unit * 0.4, u.def.plowKnock or 30, u.def.plowLift or 0.15, u.knocker) then
							fxEvent:FireAllClients("hit", "Umbrella", t.root.Position, t.model, u.ownerId, u.def.plowKnock or 30)
						end
					end
				end
			end
			-- parachute: in the air, fall slowly (a knock in progress owns the flight)
			local feet = (hum.HipHeight or 2) + u.root.Size.Y / 2
			local airborne = groundUnderAny(char, u.root.Position, feet + 1.2) == nil
			local bv = u.root:FindFirstChild("SOPUmbrella")
			if airborne and u.root.AssemblyLinearVelocity.Y < -(u.def.fallSpeed or 7) and not u.root:FindFirstChild("SOPItemKnock") then
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "SOPUmbrella"
					bv.MaxForce = Vector3.new(0, 4e4, 0) -- vertical only: you still steer through the air
					bv.P = 2500
					bv.Parent = u.root
				end
				bv.Velocity = Vector3.new(0, -(u.def.fallSpeed or 7), 0)
			elseif bv and not airborne then
				bv:Destroy()
			end
		end)
		if not ok then umbrellas[char] = nil warn("[ItemHandler] umbrella: " .. tostring(err)) end
	end
end)

-- Bubblegum: blow a big gum bubble round yourself: anyone who touches it BOUNCES off hard, and hits on you are halved
-- (push reads SOPGumUntil). It pops after 2 hits or 5 s
local gums = {}
ItemHandler.gums = gums
function gumPop(char)
	local g = gums[char]
	gums[char] = nil
	pcall(function() char:SetAttribute("SOPGumUntil", nil) end)
	if g and g.model and g.model.Parent then g.model:Destroy() end
	local r = char:FindFirstChild("HumanoidRootPart")
	fxEvent:FireAllClients("gumPop", char, r and r.Position or nil)
end
ItemHandler.gumPop = gumPop
function gumUp(char, root, def, knocker, ownerId)
	if gums[char] then gumPop(char) end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("GumBubble")
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false end end
		for _, nm in ipairs({ "GumBubble_Nub", "GumBubble_Shine" }) do local q = m:FindFirstChild(nm, true) if q and q ~= m.PrimaryPart then q:Destroy() end end -- (a body bubble: no mouth nub)
		pcall(function() m:ScaleTo(3.9) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(7, 7, 7) p.Color = Color3.fromRGB(255, 128, 196)
		p.Transparency = 0.5 p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPGumBubble"
	m:PivotTo(root.CFrame * CFrame.new(0, 0.3, 0))
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = root w.Parent = p end
	end
	m.Parent = char
	local untilT = os.clock() + (def.duration or 5)
	gums[char] = { root = root, def = def, model = m, untilT = untilT, hits = def.gumHits or 2, knocker = knocker, ownerId = ownerId, last = {} }
	char:SetAttribute("SOPGumUntil", untilT)
	fxEvent:FireAllClients("gum", char, def.duration or 5)
end
function ItemHandler.gumHit(model) -- push() calls this when a gum-bubbled fighter is hit
	local g = gums[model]
	if not g then return end
	g.hits -= 1
	fxEvent:FireAllClients("gumBounce", model)
	if g.hits <= 0 then gumPop(model) end
end
local gumAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(gums) == nil then return end
	gumAcc += dt
	if gumAcc < 0.05 then return end
	gumAcc = 0
	local now = os.clock()
	for char, g in pairs(gums) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not g.root.Parent or not hum or hum.Health <= 0 or now > g.untilT then gumPop(char) return end
			for _, t in ipairs(CombatUtil.inRadius(g.root.Position, char, (g.def.bounceRange or 5) )) do
				if not g.last[t.model] or now - g.last[t.model] > 0.7 then
					g.last[t.model] = now
					local away = t.root.Position - g.root.Position
					if push(t.root, away, g.def.bounceKnock or 42, g.def.bounceLift or 0.45, g.knocker) then
						fxEvent:FireAllClients("gumBounce", char, t.model)
						fxEvent:FireAllClients("hit", "Bubblegum", t.root.Position, t.model, g.ownerId, g.def.bounceKnock or 42)
					end
				end
			end
		end)
		if not ok then gums[char] = nil warn("[ItemHandler] gum: " .. tostring(err)) end
	end
end)

-- Snow Globe: where it smashes, a glass dome wall rises (radius 9, too tall to jump) for 6 s: nobody gets in or out,
-- and shots bounce off it. A fortress or a cage.
local domes = {}
ItemHandler.domes = domes
local domeFolder = Workspace:FindFirstChild("SOPDomes")
if not domeFolder then domeFolder = Instance.new("Folder") domeFolder.Name = "SOPDomes" domeFolder.Parent = Workspace end
function domeAt(spot, def)
	local p = def.proj or def
	local R, H, N = p.domeRadius or 9, p.domeHeight or 13, 20
	for i = #domes, 1, -1 do -- one dome per spot: a second one replaces an overlapping one
		local o = domes[i]
		if (o.pos - spot).Magnitude < R * 1.5 then pcall(function() o.model:Destroy() end) table.remove(domes, i) end
	end
	local m = Instance.new("Model")
	m.Name = "SOPSnowDome"
	local seg = 2 * math.pi * R / N + 0.4
	for i = 1, N do
		local ang = (i / N) * math.pi * 2
		local w = Instance.new("Part")
		w.Name = "DomeWall"
		w.Size = Vector3.new(seg, H, 0.6)
		w.Anchored = true w.CanCollide = true w.CanQuery = true w.CanTouch = false w.CastShadow = false
		w.Material = Enum.Material.Glass
		w.Color = Color3.fromRGB(205, 235, 255)
		w.Transparency = 0.65 -- polish: see who is trapped inside
		local at = spot + Vector3.new(math.cos(ang) * R, H / 2 - 1.5, math.sin(ang) * R)
		w.CFrame = CFrame.lookAt(at, Vector3.new(spot.X, at.Y, spot.Z))
		w.Parent = m
	end
	local rim = Instance.new("Part") -- a gold base ring so it reads as a snow globe
	rim.Name = "DomeRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Size = Vector3.new(0.8, R * 2 + 1.6, R * 2 + 1.6)
	rim.CFrame = CFrame.new(spot + Vector3.new(0, -0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	rim.Anchored = true rim.CanCollide = false rim.CanQuery = false rim.CanTouch = false rim.CastShadow = false
	rim.Material = Enum.Material.Metal rim.Color = Color3.fromRGB(240, 182, 52) rim.Transparency = 0.2
	rim.Parent = m
	m.Parent = domeFolder
	local d = { model = m, pos = spot, untilT = os.clock() + (p.domeTime or 6) }
	table.insert(domes, d)
	fxEvent:FireAllClients("dome", spot, R, H, p.domeTime or 6, m)
	task.delay(p.domeTime or 6, function()
		for i, o in ipairs(domes) do if o == d then table.remove(domes, i) break end end
		if m.Parent then
			fxEvent:FireAllClients("domeGone", spot, m)
			task.delay(0.35, function() if m.Parent then m:Destroy() end end)
		end
	end)
	return m
end

-- ===== v122 batch I3 helpers =====
-- Yo-Yo: flick it out 15 studs the way you look: whoever it hits on the way OUT is knocked away; on the way BACK it
-- drags whoever is in its line toward you
function yoyoThrow(char, root, def, dir, knocker, ownerId)
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1 and dir.X == dir.X) and dir or root.CFrame.LookVector
	d = Vector3.new(d.X, math.clamp(d.Y, -0.35, 0.35), d.Z)
	d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, -1)
	local from = root.Position + Vector3.new(0, 0.6, 0)
	local reach = def.reach or 15
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char, projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, e.model) end
	rp.FilterDescendantsInstances = ex
	local wall = Workspace:Raycast(from, d * reach, rp)
	if wall then reach = math.max(2, (wall.Position - from).Magnitude - 0.5) end
	local outT, backT = def.outTime or 0.2, def.backTime or 0.25
	fxEvent:FireAllClients("yoyo", char, from, d, reach, outT, backT)
	local function inLine(t)
		local v = t.root.Position - from
		local along = v:Dot(d)
		if along < 0 or along > reach + 1 then return false end
		return (v - d * along).Magnitude <= (def.width or 2.6)
	end
	local hitOut = {}
	task.delay(outT * 0.7, function()
		if not char.Parent then return end
		for _, t in ipairs(CombatUtil.inRadius(from, char, reach + 3)) do
			if inLine(t) then
				hitOut[t.model] = true
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, d, def.knock or 34, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
				end
			end
		end
	end)
	task.delay(outT + backT * 0.5, function()
		if not char.Parent then return end
		for _, t in ipairs(CombatUtil.inRadius(from, char, reach + 3)) do
			if not hitOut[t.model] and inLine(t) and not CombatUtil.isProtected(t.model) then
				local back = from - t.root.Position
				local pull = math.min(def.pull or 28, math.max(10, Vector3.new(back.X, 0, back.Z).Magnitude * 1.2)) -- reel in, never fling past
				if push(t.root, back, pull, def.pullLift or 0.35, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pull)
					fxEvent:FireAllClients("yoyoPull", t.model)
				end
			end
		end
	end)
end

-- Gravity Remote: everyone within 25 (not you) goes FLOATY for 5 s: most of gravity switched off (jumps float, falls
-- drift) and every hit sends them 1.35x as far (push reads SOPFloatyUntil)
local floaties = {}
ItemHandler.floaties = floaties
function floatyOff(model)
	local f = floaties[model]
	floaties[model] = nil
	if f and f.vf then pcall(function() f.vf:Destroy() end) end
	if f and f.at then pcall(function() f.at:Destroy() end) end
	pcall(function() model:SetAttribute("SOPFloatyUntil", nil) end)
	fxEvent:FireAllClients("floatyOff", model)
end
ItemHandler.floatyOff = floatyOff
function floatyOn(model, def)
	local r = model:FindFirstChild("HumanoidRootPart")
	if not r then return end
	if floaties[model] then floatyOff(model) end
	local at = Instance.new("Attachment")
	at.Name = "SOPFloatyAt"
	at.Parent = r
	local vf = Instance.new("VectorForce")
	vf.Name = "SOPFloaty"
	vf.Attachment0 = at
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	local mass = 0
	pcall(function() mass = r.AssemblyMass end)
	if not mass or mass <= 0 then mass = 15 end
	vf.Force = Vector3.new(0, mass * Workspace.Gravity * (def.antiGrav or 0.7), 0)
	vf.Parent = r
	local untilT = os.clock() + (def.duration or 5)
	floaties[model] = { vf = vf, at = at, untilT = untilT }
	model:SetAttribute("SOPFloatyUntil", untilT)
	model:SetAttribute("SOPFloatyMult", def.knockMult or 1.35)
	fxEvent:FireAllClients("floaty", model, def.duration or 5)
	task.delay(def.duration or 5, function() local f = floaties[model] if f and f.untilT == untilT then floatyOff(model) end end)
end
function gravityRemote(char, root, def)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 25)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			floatyOn(t.model, def)
			n += 1
		end
	end
	fxEvent:FireAllClients("gravWave", char, root.Position, def.range or 25)
	return n
end

-- Mystery Box: open it and take your chances: one of 5 surprises, good or (rarely) silly
function mysteryOpen(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local roll = math.random(1, 100)
	local what
	if roll <= 22 then what = "boom" -- everyone near you blasted away
		blast(def.id, { blastRadius = 12, blastMax = 46, blastMin = 26, lift = 0.5 }, root.Position, char, knocker, ownerId, nil)
	elseif roll <= 42 then what = "ghost"
		ghostOn(char, { duration = 4 })
	elseif roll <= 62 then what = "bubble"
		gumUp(char, root, Defs.Items.Bubblegum or { duration = 5 }, knocker, ownerId)
	elseif roll <= 82 then what = "speed"
		if hum then CombatUtil.setMod(hum, "item_energy", { mult = 1.4, jumpMult = 1.5 }, 6) end
		energyFx(root, 6)
		fxEvent:FireAllClients("energy", char, 6)
	else what = "rocket" -- whoosh! straight up (a silly one, but it can save you too)
		jetDash(char, root, { dashSpeed = 72, dashTime = 0.45 }, Vector3.new(0, 1, 0))
	end
	char:SetAttribute("SOPLastMystery", what)
	fxEvent:FireAllClients("mystery", char, what, root.Position)
	return what
end

-- ===== v123 batch I4 helpers =====
-- Caltrops: a scatter of little spikes where the bag lands. Step on one and you TRIP: flung stumbling the way you were
-- going (careful near the edge) and slowed for a moment; that spike is used up. The thrower's own spikes don't trip them.
local caltrops = {}
ItemHandler.caltrops = caltrops
function caltropsAt(pr, spot)
	local p = pr.def.proj
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Caltrop")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(nil)) do table.insert(ex, e.model) end
	rp.FilterDescendantsInstances = ex
	local n = p.count or 7
	local group = { untilT = os.clock() + (p.spikeLife or 12), owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, def = pr.def, spikes = {},
		pos = spot, t0 = os.clock(), selfLeaveR = (p.spread or 6) + 1.5 } -- v200: pos/t0/selfLeaveR = the self-affect grace
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + math.random() * 0.6
		local rr = (i == 1) and 0 or (1.5 + math.random() * ((p.spread or 6) - 1.5))
		local at = spot + Vector3.new(math.cos(ang) * rr, 3, math.sin(ang) * rr)
		local res = Workspace:Raycast(at, Vector3.new(0, -8, 0), rp)
		if res and res.Position.Y > WATER_Y + 0.5 then
			local m
			if tpl then
				m = tpl:Clone()
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() m:ScaleTo(2) end)
			else
				m = Instance.new("Model")
				local q = Instance.new("Part") q.Size = Vector3.new(0.8, 0.6, 0.8) q.Color = Color3.fromRGB(156, 160, 170) q.Material = Enum.Material.Metal
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = m m.PrimaryPart = q
			end
			m.Name = "SOPCaltrop"
			m:PivotTo(CFrame.new(res.Position + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
			m.Parent = placedFolder
			table.insert(group.spikes, { model = m, pos = res.Position })
		end
	end
	if #group.spikes > 0 then table.insert(caltrops, group) end
	fxEvent:FireAllClients("caltrops", spot, #group.spikes)
	return #group.spikes
end
local calAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #caltrops == 0 then return end
	calAcc += dt
	if calAcc < 0.05 then return end
	calAcc = 0
	local now = os.clock()
	for gi = #caltrops, 1, -1 do
		local g = caltrops[gi]
		local ok, err = pcall(function()
			if now > g.untilT or #g.spikes == 0 then
				for _, s in ipairs(g.spikes) do if s.model.Parent then s.model:Destroy() end end
				table.remove(caltrops, gi)
				return
			end
			local p = g.def.proj
			for si = #g.spikes, 1, -1 do
				local s = g.spikes[si]
				for _, t in ipairs(CombatUtil.inRadius(s.pos, CombatUtil.selfEx(g), 4.5)) do
					local d = t.root.Position - s.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.stepRange or 1.5) and d.Y > -0.5 and d.Y < 4 then
						local v = t.root.AssemblyLinearVelocity
						local dir = Vector3.new(v.X, 0, v.Z)
						if dir.Magnitude < 2 then dir = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z) end
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, dir, p.tripKnock or 34, p.tripLift or 0.35, g.knocker) then
							local hum = t.model:FindFirstChildOfClass("Humanoid")
							if hum then CombatUtil.setMod(hum, "item_caltrop", { mult = p.slowMult or 0.55 }, p.slowTime or 1.2) end
							fxEvent:FireAllClients("hit", g.def.id, t.root.Position, t.model, g.ownerId, p.tripKnock or 34)
							fxEvent:FireAllClients("trip", t.model, s.pos)
						end
						if s.model.Parent then s.model:Destroy() end
						table.remove(g.spikes, si)
						break
					end
				end
			end
		end)
		if not ok then table.remove(caltrops, gi) warn("[ItemHandler] caltrops: " .. tostring(err)) end
	end
end)

-- Sticky Hand: SPLAT, it sticks to their face: dizzy for 3 s (their controls go backwards; a bot stumbles about),
-- plus a little tug toward you
function dizzyOn(model, dur)
	local untilT = os.clock() + (dur or 3)
	model:SetAttribute("SOPDizzyUntil", untilT)
	fxEvent:FireAllClients("dizzy", model, dur or 3)
	task.delay(dur or 3, function()
		if model.Parent and model:GetAttribute("SOPDizzyUntil") == untilT then model:SetAttribute("SOPDizzyUntil", nil) end
	end)
end
ItemHandler.dizzyOn = dizzyOn

-- Teleport Remote: click once to drop a beacon. Click again (within 25 s) to BEAM the nearest enemy (within 40 of you)
-- onto the beacon. Put it at your pillar's edge, or right next to your trap
local beacons = {}
ItemHandler.beacons = beacons
function beaconDrop(char, root, def, tool)
	local old = beacons[char]
	if old and old.model.Parent then old.model:Destroy() end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, projFolder, placedFolder }
	local res = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), rp)
	if not res or res.Position.Y < WATER_Y + 0.5 then return false end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BeaconPad")
	local m
	if tpl then
		m = tpl:Clone()
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
		pcall(function() m:ScaleTo(1.8) end)
	else
		m = Instance.new("Model")
		local q = Instance.new("Part") q.Size = Vector3.new(2, 0.3, 2) q.Color = Color3.fromRGB(70, 236, 255) q.Material = Enum.Material.Neon
		q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = m m.PrimaryPart = q
	end
	m.Name = "SOPBeacon"
	m:PivotTo(CFrame.new(res.Position))
	m:SetAttribute("Owner", Players:GetPlayerFromCharacter(char) and Players:GetPlayerFromCharacter(char).UserId or 0)
	m.Parent = placedFolder
	beacons[char] = { model = m, pos = res.Position, untilT = os.clock() + (def.beaconLife or 25) }
	if tool then tool:SetAttribute("SOPBeaconDown", true) end
	fxEvent:FireAllClients("beacon", char, res.Position, m)
	local b = beacons[char]
	task.delay(def.beaconLife or 25, function()
		if beacons[char] == b then
			beacons[char] = nil
			if b.model.Parent then fxEvent:FireAllClients("beaconGone", b.pos) b.model:Destroy() end
			if tool and tool.Parent then tool:SetAttribute("SOPBeaconDown", nil) end
		end
	end)
	return true
end
function beaconBeam(char, root, def, tool)
	local b = beacons[char]
	if not b or not b.model.Parent then return false, "No beacon" end
	local best, bestD = nil, def.range or 40
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bestD and not CombatUtil.isProtected(t.model) then best, bestD = t, dd end
	end
	if not best then return false, "No one in range" end
	local from = best.root.Position
	local dest = b.pos + Vector3.new(0, 3, 0)
	for _, n in ipairs({ "SOPItemKnock", "SOPGrapple", "SOPLasso", "SOPBubble", "SOPCarpet", "SOPKite", "SOPJet" }) do local o = best.root:FindFirstChild(n) if o then o:Destroy() end end
	local look = Vector3.new(best.root.CFrame.LookVector.X, 0, best.root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	best.root.CFrame = CFrame.lookAt(dest, dest + look)
	best.root.AssemblyLinearVelocity = Vector3.zero
	best.model:SetAttribute("LastTeleport", os.clock())
	KnockTag:tag(best.model, Players:GetPlayerFromCharacter(char) or char)
	beacons[char] = nil
	fxEvent:FireAllClients("warp", from, dest, best.model)
	fxEvent:FireAllClients("beamed", best.model, from, dest)
	task.delay(0.3, function() if b.model.Parent then b.model:Destroy() end end)
	return true
end

-- ===== v125 batch K1 helpers =====
-- Super Mushroom: eat it and GROW to 1.5x for 6 s: knocks on you are 0.6x, and everything you hit goes 1.3x as far.
-- Eating it while shrunk puts you back to normal first; a Shrink Ray can't shrink a giant (shrinkOn checks SOPGrowFrom)
local growTok = setmetatable({}, { __mode = "k" })
function growOn(model, def)
	local tok = {}
	local was = growTok[model]
	growTok[model] = tok
	local base = model:GetAttribute("SOPGrowFrom")
	if not base then
		base = model:GetAttribute("SOPShrinkFrom") -- shrunk: the mushroom cures it
		if base then
			shrinkTok[model] = nil
			model:SetAttribute("SOPShrinkFrom", nil) model:SetAttribute("SOPKnockVuln", nil) model:SetAttribute("SOPKnockVulnUntil", nil)
			fxEvent:FireAllClients("unshrink", model)
		else
			local okS, sc = pcall(function() return model:GetScale() end)
			base = okS and sc or 1
		end
		model:SetAttribute("SOPGrowFrom", base)
		ItemHandler.scaleChar(model, base * (def.scale or 1.5))
	end
	local untilT = os.clock() + (def.duration or 6)
	model:SetAttribute("SOPGrowUntil", untilT)
	fxEvent:FireAllClients("grow", model, def.duration or 6)
	task.delay(def.duration or 6, function()
		if growTok[model] ~= tok then return end
		growTok[model] = nil
		if not model.Parent then return end
		local from = model:GetAttribute("SOPGrowFrom") or 1
		model:SetAttribute("SOPGrowFrom", nil) model:SetAttribute("SOPGrowUntil", nil)
		ItemHandler.scaleChar(model, from)
		fxEvent:FireAllClients("ungrow", model)
	end)
end
ItemHandler.growOn = growOn

-- Whistle: TWEEEET! Red light: after a short warning, everyone within 30 (not you) must FREEZE for 1.8 s. Whoever
-- moves gets blown away. Bots stand still (BotAI reads SOPRedLightUntil), mostly
function whistleBlow(char, root, def, knocker, ownerId)
	local R = def.range or 30
	local warn_ = def.warn or 0.6
	local watch = def.watch or 1.8
	local marked = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		marked[t.model] = t
		t.model:SetAttribute("SOPRedLightUntil", os.clock() + warn_ + watch)
	end
	fxEvent:FireAllClients("whistle", char, root.Position, R, warn_, watch)
	task.delay(warn_, function()
		local start = {}
		for m, t in pairs(marked) do if t.root.Parent then start[m] = t.root.Position end end
		local t0 = os.clock()
		local caught = {}
		while os.clock() - t0 < watch do
			task.wait(0.05)
			for m, t in pairs(marked) do
				local p0 = start[m]
				if p0 and not caught[m] and t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local dv = t.root.Position - p0
					if Vector3.new(dv.X, 0, dv.Z).Magnitude > (def.moveLimit or 2.2) then
						caught[m] = true
						local away = t.root.Position - (root.Parent and root.Position or p0)
						if CombatUtil.isProtected(m) then
							fxEvent:FireAllClients("block", t.root.Position, m)
						elseif push(t.root, away, def.knock or 48, def.lift or 0.45, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, m, ownerId, def.knock or 48)
							fxEvent:FireAllClients("caught", m)
						end
					elseif t.root:FindFirstChild("SOPItemKnock") then
						start[m] = t.root.Position -- (a knock from someone else isn't "moving")
					end
				end
			end
		end
		for m in pairs(marked) do pcall(function() m:SetAttribute("SOPRedLightUntil", nil) end) end
		fxEvent:FireAllClients("greenLight", char)
	end)
end

-- Lantern: light it: every buff on enemies within 22 is snuffed out (Ghost, Shield, Mirror, Bubblegum, Umbrella,
-- Balloons, Golden Apple, speed), and every curse on YOU is cleared (ink, dizzy, honey, floaty, frozen, slowed)
function lanternFlash(char, root, def)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 22)) do
		local m = t.model
		local any = false
		if (m:GetAttribute("SOPGhostUntil") or 0) > 0 then ghostOff(m) any = true end
		if ItemHandler.gums[m] then gumPop(m) any = true end
		if ItemHandler.umbrellas[m] then umbrellaEnd(m) any = true end
		if m:GetAttribute("SOPBalloons") then pcall(balloonEnd, m, true) any = true end
		local ff = m:FindFirstChild(CombatUtil.SHIELD_NAME)
		local sb = m:FindFirstChild("SOPShieldBubble") -- v132 fix: look the bubble up first (destroying ff first could leave nothing to index)
		if ff and sb then ff:Destroy() if sb.Parent then sb:Destroy() end any = true end
		if m:GetAttribute("MirrorUntil") then m:SetAttribute("MirrorUntil", nil) any = true end
		if ItemHandler.spicy and ItemHandler.spicy[m] then ItemHandler.spicy[m].untilT = 0 any = true end -- v131: chili fire put out
		if ItemHandler.anchors and ItemHandler.anchors[m] then ItemHandler.anchors[m].untilT = 0 any = true end -- v132: anchor chain snapped
		if (m:GetAttribute("SOPNetUntil") or 0) > os.clock() then m:SetAttribute("SOPNetUntil", nil) any = true end -- v132: net down
		if ItemHandler.sponges and ItemHandler.sponges[m] then ItemHandler.sponges[m] = nil m:SetAttribute("SOPSpongeUntil", nil) m:SetAttribute("SOPSpongeN", nil) any = true end -- v135: sponge wrung out (no splash)
		if m:GetAttribute("SOPKnockResistUntil") then m:SetAttribute("SOPKnockResistUntil", nil) m:SetAttribute("SOPKnockResist", nil) any = true end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum and CombatUtil.hasMod and CombatUtil.hasMod(hum, "item_energy") then CombatUtil.clearMod(hum, "item_energy") any = true end
		if any then n += 1 fxEvent:FireAllClients("snuffed", m) end
	end
	-- and a clean slate for you
	char:SetAttribute("SOPInkUntil", nil) char:SetAttribute("SOPDizzyUntil", nil) char:SetAttribute("SOPHoneyUntil", nil)
	if char:GetAttribute("SOPSlimeUntil") then char:SetAttribute("SOPSlimeUntil", nil) fxEvent:FireAllClients("unslimed", char) end -- v144: the Lantern cures the Slime too
	for _, an in ipairs({ "SOPRattledUntil", "SOPHexUntil", "SOPAlarmUntil" }) do char:SetAttribute(an, nil) end -- v147: and rattles, hexes, alarm clocks
	char:SetAttribute("SOPWetUntil", nil) -- v128: dried off
	do -- v140: the rake's dizziness and the disco's dance end too
		local rr = char:FindFirstChild("HumanoidRootPart")
		for _, n in ipairs({ "SOPDizzy", "SOPDance" }) do local o = rr and rr:FindFirstChild(n) if o then o:Destroy() end end
	end
	if ItemHandler.floaties[char] then floatyOff(char) end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		for _, mod in ipairs({ "item_freeze", "item_caltrop", "item_glue", "item_ice", "item_anvil", "item_wet", "item_dice" }) do pcall(function() CombatUtil.clearMod(hum, mod) end) end
	end
	if (char:GetAttribute("SOPFrozenUntil") or 0) > 0 then char:SetAttribute("SOPFrozenUntil", nil) end
	fxEvent:FireAllClients("lantern", char, root.Position, def.range or 22)
	return n
end

-- Buzzsaw: the saw blade flies flat and fast and RICOCHETS off walls and floors (3 bounces); it hits each person once
function sawBounce(pr, pos, normal, hitModel)
	local b = (pr.bounces or 0)
	if b >= (pr.def.proj.bounces or 3) then return end
	local v = Ballistics.pathVel(pr.def.proj, pr.origin, pr.v0, pr.t)
	if not v or v.Magnitude < 1 then return end
	local dir
	local from
	if hitModel then
		dir = v.Unit
		from = pos + dir * 3.2
	else
		local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
		dir = (v - 2 * v:Dot(n) * n).Unit
		if n.Y > 0.6 then dir = Vector3.new(dir.X, math.clamp(dir.Y * 0.35, 0.04, 0.2), dir.Z).Unit end -- skims off the floor, staying low
		from = pos + n * 0.9
	end
	local np = ItemHandler._launch(pr.def, pr.shooter, pr.knocker, pr.ownerId, from, dir, pr.charge, 0)
	if np then
		np.bounces = b + 1
		np.sawHit = pr.sawHit or {}
		if hitModel then np.sawHit[hitModel] = true end
	end
	fxEvent:FireAllClients("sawBounce", pos)
end

-- ===== v126 batch K2 helpers =====
-- Spring Shoes: 10 s of spring shoes: 3 extra jumps IN THE AIR (double jump). A player's own client does the hops
-- (ItemClient reads SOPSpringJumps); a bot hops itself back toward where it last stood when it falls off
local springs = {}
ItemHandler.springs = springs
-- v127: worn shoes sit on the feet and the Humanoid stands on the springs (HipHeight + spring length);
-- ScaleTo on a character (mushroom / shrink ray) goes through scaleChar so that extra height scales with it
local function springHip(char, d)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and d and d ~= 0 and type(hum.HipHeight) == "number" then hum.HipHeight = math.max(0, hum.HipHeight + d) end
end
function ItemHandler.scaleChar(model, s)
	local sp = springs[model]
	local old = 1
	pcall(function() old = model:GetScale() end)
	if sp and sp.hip then springHip(model, -sp.hip) end
	pcall(function() model:ScaleTo(s) end)
	if sp and sp.hip then
		sp.hip = sp.hip * s / math.max(old, 0.05)
		springHip(model, sp.hip)
	end
end
function springEnd(char)
	local sp = springs[char]
	springs[char] = nil
	if sp and sp.hip and char.Parent then springHip(char, -sp.hip) end
	if sp and sp.model and sp.model.Parent then sp.model:Destroy() end
	pcall(function() char:SetAttribute("SOPSpringJumps", nil) end)
	fxEvent:FireAllClients("springEnd", char)
end
function springOn(char, root, def, tool)
	if springs[char] then springEnd(char) end
	local h = tool and tool:FindFirstChild("Handle")
	local m = Instance.new("Model")
	m.Name = "SOPSpringShoes"
	-- v127: each shoe goes ON its own foot (sole at the bottom of the foot), sized up to fit round a blocky foot;
	-- the Humanoid then stands taller by the spring length so the springs reach the floor
	local cs = 1
	pcall(function() cs = char:GetScale() end)
	local SX, SY, SZ = 1.5 * cs, 1.1 * cs, 1.0 * cs
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				local left = string.find(p.Name, "Left") ~= nil
				local foot = char:FindFirstChild(left and "LeftFoot" or "RightFoot") or char:FindFirstChild(left and "Left Leg" or "Right Leg") or root
				local rel = h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new()
				local cx = left and -0.5 or 0.5 -- each shoe's centre in the model
				local bottom = foot.CFrame * CFrame.new((left and -0.18 or 0.18) * cs, -foot.Size.Y / 2, 0) -- a little apart: two soles, not one slab
				if foot == root then bottom = root.CFrame * CFrame.new(left and -0.5 or 0.5, -feetOf(char, root), 0) end
				c.Size = p.Size * Vector3.new(SX, SY, SZ)
				c.CFrame = bottom * CFrame.new((rel.X - cx) * SX, rel.Y * SY, rel.Z * SZ) * rel.Rotation
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = foot w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	local jumps = def.airJumps or 3
	local hip = 0.74 * SY
	springHip(char, hip)
	springs[char] = { hip = hip, root = root, def = def, model = m, untilT = os.clock() + (def.duration or 10), jumps = jumps, lastGround = root.Position, nextHop = 0,
		bot = Players:GetPlayerFromCharacter(char) == nil }
	char:SetAttribute("SOPSpringJumps", jumps)
	fxEvent:FireAllClients("spring", char, def.duration or 10, jumps)
end
local sprAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(springs) == nil then return end
	sprAcc += dt
	if sprAcc < 0.05 then return end
	sprAcc = 0
	local now = os.clock()
	for char, sp in pairs(springs) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not sp.root.Parent or not hum or hum.Health <= 0 or now > sp.untilT then springEnd(char) return end
			if not sp.bot then return end
			local feet = feetOf(char, sp.root)
			if groundUnderAny(char, sp.root.Position, feet + 1.2) then sp.lastGround = sp.root.Position return end
			local v = sp.root.AssemblyLinearVelocity
			if sp.jumps > 0 and now >= sp.nextHop and v.Y < -6 and sp.root.Position.Y < sp.lastGround.Y - 1.5 and not sp.root:FindFirstChild("SOPItemKnock") then
				sp.jumps -= 1
				sp.nextHop = now + 0.45
				char:SetAttribute("SOPSpringJumps", sp.jumps)
				local to = sp.lastGround - sp.root.Position
				local flat = Vector3.new(to.X, 0, to.Z)
				local hv = flat.Magnitude > 0.5 and flat.Unit * math.min(24, flat.Magnitude * 2.2) or Vector3.zero
				sp.root.AssemblyLinearVelocity = hv + Vector3.new(0, sp.def.hopSpeed or 58, 0)
				fxEvent:FireAllClients("springHop", char)
			end
		end)
		if not ok then springs[char] = nil warn("[ItemHandler] spring: " .. tostring(err)) end
	end
end)

-- Bolas: wraps round their legs: they TOPPLE over (PlatformStand) for 1.4 s, then scramble up
local tangles = setmetatable({}, { __mode = "k" })
function bolasOn(model, root, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	tangles[model] = tok
	local dur = def.proj.tangleTime or 1.4
	model:SetAttribute("SOPTangledUntil", os.clock() + dur)
	local old = model:FindFirstChild("SOPBolasWrap")
	if old then old:Destroy() end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bolas")
	if tpl then
		local m = tpl:Clone()
		m.Name = "SOPBolasWrap"
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
		-- v127: big enough to show round both legs, plus two rope loops lashing the legs together
		local cs = 1
		pcall(function() cs = model:GetScale() end)
		local feet = feetOf(model, root)
		pcall(function() m:ScaleTo(2.1 * cs) end)
		m:PivotTo(root.CFrame * CFrame.new(0, -feet + 0.95 * cs, 0))
		local loopT = assets:FindFirstChild("LassoLoop")
		if loopT then
			for i, y in ipairs({ 0.55, 1.3 }) do
				local l = loopT:Clone()
				l.Name = "Loop" .. i
				for _, q in ipairs(l:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() l:ScaleTo(2.05 * cs) end)
				l:PivotTo(root.CFrame * CFrame.new(0, -feet + y * cs, 0) * CFrame.Angles(0, math.rad(i == 1 and 0 or 40), 0))
				l.Parent = m
			end
		end
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = root w.Parent = q end end
		m.Parent = model
		Debris:AddItem(m, dur + 0.2)
	end
	hum.PlatformStand = true
	fxEvent:FireAllClients("tangled", model, dur)
	task.delay(dur, function()
		if tangles[model] ~= tok then return end
		tangles[model] = nil
		if hum.Parent then
			hum.PlatformStand = false
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
		if model.Parent then model:SetAttribute("SOPTangledUntil", nil) end
	end)
end

-- Drill: 1.5 s of drilling: whoever is right in front of the bit is ground backward, a shove every 0.18 s
function drillOn(char, root, def, knocker, ownerId)
	local t0 = os.clock()
	fxEvent:FireAllClients("drill", char, def.duration or 1.5)
	task.spawn(function()
		local hits = 0
		while os.clock() - t0 < (def.duration or 1.5) do
			if not (char.Parent and root.Parent) then break end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then break end
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local best, bestD = nil, (def.range or 5.5)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 5.5) + 1)) do
				local dv = t.root.Position - root.Position
				local flat = Vector3.new(dv.X, 0, dv.Z)
				if flat.Magnitude < bestD and math.abs(dv.Y) < 4 and flat.Magnitude > 0.1 and flat.Unit:Dot(look) > 0.45 then best, bestD = t, flat.Magnitude end
			end
			if best then
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", best.root.Position, best.model)
				elseif push(best.root, look, def.knock or 13, def.lift or 0.04, knocker) then
					hits += 1
					fxEvent:FireAllClients("drillHit", best.model, best.root.Position)
					if hits == 1 then fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 13) end
				end
			end
			task.wait(def.every or 0.18)
		end
		fxEvent:FireAllClients("drillEnd", char)
	end)
end

-- Pie: SPLAT in the face: cream on their face for 3 s, and the item in their hand goes flying (it's gone)
function pieHit(model, root, def)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PieSplat")
	local head = model:FindFirstChild("Head")
	if tpl and head then
		local old = model:FindFirstChild("SOPPieSplat")
		if old then old:Destroy() end
		local m = tpl:Clone()
		m.Name = "SOPPieSplat"
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
		pcall(function() m:ScaleTo(1.5) end)
		m:PivotTo(head.CFrame * CFrame.new(0, 0, -head.Size.Z / 2 - 0.05))
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = head w.Parent = q end end
		m.Parent = model
		Debris:AddItem(m, def.proj.splatTime or 3)
	end
	local lost
	for _, t in ipairs(model:GetChildren()) do
		if t:IsA("Tool") and Defs.idForTool(t) and not t:GetAttribute("UsedUp") then lost = t break end
	end
	local lostName
	if lost then
		lostName = lost.Name
		local h = lost:FindFirstChild("Handle")
		local at = h and h.Position or root.Position
		lost:SetAttribute("UsedUp", true)
		fxEvent:FireAllClients("pieDisarm", model, lostName, at)
		task.defer(function() if lost.Parent then lost:Destroy() end end)
	end
	model:SetAttribute("SOPPiedUntil", os.clock() + (def.proj.splatTime or 3))
	fxEvent:FireAllClients("pied", model, def.proj.splatTime or 3, lostName)
	return lostName
end

-- Leaf Blower (vacuum mode first): 2 s of SUCK: everyone in front (24 studs, a wide cone) is pulled toward you,
-- then it flips to BLOW: one big blast that sends whoever is close in front flying
function vacuumOn(char, root, def, look, knocker, ownerId)
	local t0 = os.clock()
	local suckT = def.duration or 2
	fxEvent:FireAllClients("vacuum", char, suckT)
	task.spawn(function()
		while os.clock() - t0 < suckT do
			if not (char.Parent and root.Parent) then return end
			local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			lk = lk.Magnitude > 0.1 and lk.Unit or look
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 24)) do
				local dv = t.root.Position - root.Position
				local flat = Vector3.new(dv.X, 0, dv.Z)
				if flat.Magnitude > 3 and flat.Unit:Dot(lk) > math.cos(math.rad(def.coneDeg or 30)) and math.abs(dv.Y) < 10 and not CombatUtil.isProtected(t.model) then
					local bv = t.root:FindFirstChild("SOPVacuum")
					if not bv then
						bv = Instance.new("BodyVelocity")
						bv.Name = "SOPVacuum"
						bv.MaxForce = Vector3.new(2.2e4, 0, 2.2e4)
						bv.P = 2000
						bv.Parent = t.root
						Debris:AddItem(bv, 0.25)
						if knocker then KnockTag:tag(t.model, knocker) end
					end
					bv.Velocity = -flat.Unit * (def.pull or 15)
				end
			end
			task.wait(0.1)
		end
		if not (char.Parent and root.Parent) then return end
		local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		lk = lk.Magnitude > 0.1 and lk.Unit or look
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.blastRange or 9) + 1)) do
			local o = t.root:FindFirstChild("SOPVacuum") if o then o:Destroy() end
			local dv = t.root.Position - root.Position
			local flat = Vector3.new(dv.X, 0, dv.Z)
			if flat.Magnitude <= (def.blastRange or 9) and flat.Magnitude > 0.1 and flat.Unit:Dot(lk) > 0.3 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, lk, def.knock or 50, def.lift or 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 50)
				end
			end
		end
		fxEvent:FireAllClients("blowBlast", char, root.Position, lk)
	end)
end

-- ===== the one place items happen =====
-- key = player.UserId or the bot Model; player = Player or nil; char = the fighter's model; knocker = Player or bot Model.
-- a = action table: { phase = "start"|"fire"|"swing"|"use"|"cancel", origin, dir, charge, nonce }
-- v106: a thrown item (snowball, fireball, axe, pearl, smoke bomb) leaves the hand for EVERYONE, not only on the
-- thrower's own screen; a fresh one shows again a beat later if any are left. Each part's resting transparency is kept
-- in an attribute so overlapping throws can never leave the item invisible.

-- ===== v128 batch L1 helpers =====
-- Water Balloon: everyone in the splash is SOAKED for a while: a bit slower, and cold/electric things hit them harder
-- (freezeOn, drumPulse and zapChain read SOPWetUntil)
function ItemHandler.soakAt(pr, spot)
	local p = pr.def.proj
	local R = p.soakRadius or 7
	local dur = p.wetTime or 6
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), R + 1)) do
		if CombatUtil.isProtected(e.model) then
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			n += 1
			e.model:SetAttribute("SOPWetUntil", os.clock() + dur)
			CombatUtil.setMod(e.hum, "item_wet", { mult = p.wetSpeed or 0.8 }, dur)
			local away = e.root.Position - spot
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude < 0.3 then away = Vector3.new(1, 0, 0) end
			if push(e.root, away, p.knockMin or 10, p.lift or 0.2, pr.knocker) then
				fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, p.knockMin or 10)
			end
			fxEvent:FireAllClients("wet", e.model, dur)
		end
	end
	fxEvent:FireAllClients("soak", spot, R)
	return n
end

-- Lucky Dice: lands, tumbles, shows a number; 1 = a dud, 2-5 = a blast that grows, 6 = a huge blast + stun
function ItemHandler.diceRoll(pr, spot, forced)
	local n = forced or math.random(1, 6)
	local rt = pr.def.proj.rollTime or 0.7
	fxEvent:FireAllClients("dice", spot, n, rt)
	local function go()
		if n == 1 then fxEvent:FireAllClients("diceDud", spot) return 0 end
		local bp = { blastRadius = 3 + n * 1.5, blastMax = 12 + n * 8, blastMin = 8 + n * 4, lift = 0.3 + n * 0.05 }
		if n == 6 then bp = { blastRadius = 13, blastMax = 70, blastMin = 36, lift = 0.6 } end
		local hits = blast(pr.def.id, bp, spot + Vector3.new(0, 1, 0), CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, nil)
		if n == 6 then
			for _, e in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), bp.blastRadius + 1)) do
				if not CombatUtil.isProtected(e.model) then CombatUtil.setMod(e.hum, "item_dice", { freeze = true, noJump = true }, 1.0) end
			end
		end
		return hits
	end
	if rt <= 0 then return go() end
	task.delay(rt, function()
		local ok, err = pcall(go)
		if not ok then warn("[ItemHandler] dice: " .. tostring(err)) end
	end)
	return n
end

-- Firework: the one it hits rides it up into the sky, then it bursts: they're flung off sideways and anyone near
-- the burst is knocked back
function ItemHandler.fireworkBurst(pr, pos, rider)
	local p = pr.def.proj
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(pos, pr.shooter, (p.burstRadius or 8) + 1)) do
		if e.model ~= rider then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				local d = e.root.Position - pos
				d = Vector3.new(d.X, 0, d.Z)
				if d.Magnitude < 0.3 then d = Vector3.new(0, 0, 1) end
				if push(e.root, d, (p.burstKnock or 36) * 0.75, 0.4, pr.knocker) then
					hits += 1
					fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, (p.burstKnock or 36) * 0.75)
				end
			end
		end
	end
	fxEvent:FireAllClients("fireworkBurst", pos)
	return hits
end
local riding = setmetatable({}, { __mode = "k" })
function ItemHandler.fireworkRide(pr, model, root)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local tok = {}
	riding[model] = tok
	local vel = Ballistics.pathVel(p, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
	local drift = Vector3.new(vel.X, 0, vel.Z)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFirework"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 4000
	bv.Velocity = Vector3.new(0, p.rideSpeed or 62, 0) + drift * 6
	bv.Parent = root
	local ride = p.rideTime or 1.0
	model:SetAttribute("SOPFireworkUntil", os.clock() + ride)
	fxEvent:FireAllClients("fireworkRide", model, ride)
	task.delay(ride, function()
		if riding[model] ~= tok then return end
		riding[model] = nil
		local wasOn = bv.Parent ~= nil
		if bv.Parent then bv:Destroy() end
		if model.Parent then model:SetAttribute("SOPFireworkUntil", nil) end
		if not (wasOn and root.Parent) then return end
		local a = math.random() * math.pi * 2
		push(root, Vector3.new(math.cos(a), 0, math.sin(a)), p.burstKnock or 36, 0.15, pr.knocker)
		ItemHandler.fireworkBurst(pr, root.Position, model)
	end)
end

-- Clock Bomb: TIME STOPS around it: everyone within the radius (not its owner) is frozen in time for a moment,
-- even in mid-air, then carries on with exactly the velocity they had
local stopped = setmetatable({}, { __mode = "k" })
ItemHandler.stopped = stopped
function ItemHandler.timeStop(e)
	local p = e.def.place
	local R = p.radius or 13
	local dur = p.stopTime or 2.5
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif not stopped[t.model] then
			n += 1
			local v = Vector3.zero
			pcall(function() v = t.root.AssemblyLinearVelocity end)
			local tok = { v = v }
			stopped[t.model] = tok
			t.model:SetAttribute("SOPTimeStopUntil", os.clock() + dur)
			t.root.Anchored = true
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			fxEvent:FireAllClients("timeFrozen", t.model, dur)
			local model, root = t.model, t.root
			task.delay(dur, function()
				if stopped[model] ~= tok then return end
				stopped[model] = nil
				pcall(function()
					if model.Parent then model:SetAttribute("SOPTimeStopUntil", nil) end
					if root.Parent then
						root.Anchored = false
						root.AssemblyLinearVelocity = tok.v
					end
				end)
				fxEvent:FireAllClients("timeResume", model)
			end)
		end
	end
	fxEvent:FireAllClients("timeStop", e.def.id, e.pos, R, dur)
	return n
end

-- Plunger: suction on, hoist them over your head (helpless), then THROW them the way you face
function ItemHandler.plungerGrab(char, root, e, def, knocker, ownerId, aim)
	local vr, vm, vh = e.root, e.model, e.hum
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework", "SOPGrab" }) do
		local o = vr:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if knocker then KnockTag:tag(vm, knocker) end
	local hold = def.holdTime or 0.7
	vm:SetAttribute("SOPGrabbedUntil", os.clock() + hold + 0.1)
	if vh then vh.PlatformStand = true end
	local bp = Instance.new("BodyPosition")
	bp.Name = "SOPGrab"
	bp.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bp.P = 20000
	bp.D = 900
	bp.Position = root.Position + Vector3.new(0, 6.6, 0)
	bp.Parent = vr
	fxEvent:FireAllClients("grab", char, vm, hold)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < hold do
			if not (bp.Parent and root.Parent and vr.Parent) then break end
			bp.Position = root.Position + Vector3.new(0, 6.6, 0)
			task.wait(0.03)
		end
		local held = bp.Parent ~= nil
		if bp.Parent then bp:Destroy() end
		if vh and vh.Parent then vh.PlatformStand = false end
		if vm.Parent then vm:SetAttribute("SOPGrabbedUntil", nil) end
		if not (held and vr.Parent and root.Parent) then return end
		local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if lk.Magnitude < 0.1 and aim then lk = Vector3.new(aim.X, 0, aim.Z) end
		if lk.Magnitude < 0.1 then lk = Vector3.new(0, 0, -1) end
		if push(vr, lk, def.knock or 56, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, vr.Position, vm, ownerId, def.knock or 56)
		end
		fxEvent:FireAllClients("grabThrow", char, vm)
	end)
end


-- ===== v129 batch L2 helpers =====
ItemHandler.combos = setmetatable({}, { __mode = "k" }) -- Squeaky Hammer combo per target: { by, n, t }
-- Harpoon Gun: skewered: carried straight and flat along the shot, then pinned in place (no moving/jumping)
local harpooned = setmetatable({}, { __mode = "k" })
function ItemHandler.harpoonCarry(pr, model, root, vel)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework", "SOPGrab", "SOPHarpoon" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	local tok = {}
	harpooned[model] = tok
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPHarpoon"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 5000
	bv.Velocity = flat * (p.carrySpeed or 70) + Vector3.new(0, 3, 0)
	bv.Parent = root
	fxEvent:FireAllClients("harpooned", model, (p.carryTime or 0.45) + (p.pinTime or 1.2))
	task.delay(p.carryTime or 0.45, function()
		if harpooned[model] ~= tok then return end
		if bv.Parent then bv:Destroy() end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not (hum and root.Parent) then harpooned[model] = nil return end
		local pin = p.pinTime or 1.2
		model:SetAttribute("SOPPinnedUntil", os.clock() + pin)
		CombatUtil.setMod(hum, "item_pin", { freeze = true, noJump = true }, pin)
		pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0) end)
		fxEvent:FireAllClients("pinned", model, pin)
		task.delay(pin, function()
			if harpooned[model] ~= tok then return end
			harpooned[model] = nil
			if model.Parent then model:SetAttribute("SOPPinnedUntil", nil) end
		end)
	end)
end

-- Crystal Shard: a wall of crystals bursts up out of the ground across the throw; whoever stood there is launched up.
-- It blocks people and shots (an invisible solid box inside the crystal meshes) for a few seconds
function ItemHandler.crystalWall(pr, spot, vel)
	local p = pr.def.proj
	local sc = p.wallScale or 1.6
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	if spot.Y < WATER_Y + 1 then return nil end
	local g = groundUnderAny(pr.shooter, spot + Vector3.new(0, 2, 0), 6)
	if g then spot = g.Position end
	local cf = CFrame.lookAt(spot, spot + flat) -- the wall runs along its X: across the throw
	local W, H, Dp = 4.1 * sc, 2.95 * sc, 1.2 * sc
	local m = Instance.new("Model")
	m.Name = "SOPCrystalWall"
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CrystalWall")
	if tpl then
		local vis = tpl:Clone()
		for _, q in ipairs(vis:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
		pcall(function() vis:ScaleTo(sc) end)
		vis:PivotTo(cf)
		vis.Parent = m
	end
	local box = Instance.new("Part")
	box.Name = "CrystalBlock"
	box.Size = Vector3.new(W, H, Dp)
	box.CFrame = cf * CFrame.new(0, H / 2, 0)
	box.Anchored = true box.CanCollide = true box.CanQuery = true box.CanTouch = false box.CastShadow = false
	box.Transparency = 1
	box.Parent = m
	-- whoever stands where it bursts up is launched into the air
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, nil, W / 2 + 2)) do
		local lp = cf:PointToObjectSpace(e.root.Position)
		if math.abs(lp.X) <= W / 2 + 0.6 and math.abs(lp.Z) <= Dp / 2 + 1.4 and lp.Y > -2 and lp.Y < H + 4 then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				n += 1
				for _, nm in ipairs({ "SOPItemKnock", "SOPCrystalUp" }) do local o = e.root:FindFirstChild(nm) if o then o:Destroy() end end
				if pr.knocker then KnockTag:tag(e.model, pr.knocker) end
				local side = lp.Z >= 0 and 1 or -1 -- thrown off to whichever side of the wall they were on
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPCrystalUp"
				bv.MaxForce = Vector3.new(1e5, 1e6, 1e5)
				bv.Velocity = Vector3.new(0, p.launch or 72, 0) + cf:VectorToWorldSpace(Vector3.new(0, 0, side * 10))
				bv.Parent = e.root
				Debris:AddItem(bv, 0.25)
				fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, p.launch or 72)
			end
		end
	end
	m.Parent = domeFolder
	fxEvent:FireAllClients("crystalWall", spot, m, p.wallTime or 6)
	task.delay(p.wallTime or 6, function()
		if m.Parent then
			fxEvent:FireAllClients("crystalGone", spot, m)
			task.delay(0.3, function() if m.Parent then m:Destroy() end end)
		end
	end)
	return m, n
end

-- ===== [v363] JELLY WALL + MIRROR DECOY (item overhaul batch 6) =====
ItemHandler.jellyWalls = {}
function ItemHandler.jellyWall(pr, spot, vel)
	local p = pr.def.proj
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	if spot.Y < WATER_Y + 1 then return nil end
	local g = groundUnderAny(pr.shooter, spot + Vector3.new(0, 2, 0), 6)
	if g then spot = g.Position end
	-- at most maxPerOwner standing: the oldest of yours goes
	local mine = {}
	for _, o in ipairs(ItemHandler.jellyWalls) do if o.alive and o.owner == pr.shooter then table.insert(mine, o) end end
	if #mine >= (p.maxPerOwner or 2) then mine[1].kill() end
	local W, Hh, Dp = p.wallW or 8, p.wallH or 6, p.wallD or 1.4
	local cf = CFrame.lookAt(spot, spot + flat) * CFrame.new(0, Hh / 2, 0) -- the wall runs along its X: across the throw
	local m = Instance.new("Model")
	m.Name = "SOPJellyWall"
	local box = Instance.new("Part")
	box.Name = "JellyBlock"
	box.Size = Vector3.new(W, Hh, Dp)
	box.CFrame = cf
	box.Anchored = true box.CanCollide = true box.CanQuery = true box.CanTouch = false box.CastShadow = false
	box.Material = Enum.Material.Glass
	box.Color = Color3.fromRGB(110, 255, 170)
	box.Transparency = 0.42
	box.Parent = m
	local core = Instance.new("Part")
	core.Name = "JellyCore"
	core.Size = Vector3.new(W - 0.8, Hh - 0.8, Dp * 0.4)
	core.CFrame = cf
	core.Anchored = true core.CanCollide = false core.CanQuery = false core.CanTouch = false core.CastShadow = false
	core.Material = Enum.Material.Neon
	core.Color = Color3.fromRGB(190, 255, 220)
	core.Transparency = 0.78
	core.Parent = m
	m.PrimaryPart = box
	m.Parent = domeFolder
	local w = { model = m, box = box, owner = pr.shooter, knocker = pr.knocker, cf = cf, alive = true, cd = {}, t0 = os.clock() }
	function w.kill()
		if not w.alive then return end
		w.alive = false
		fxEvent:FireAllClients("jellyGone", cf.Position, m)
		task.delay(0.3, function() if m.Parent then m:Destroy() end end)
	end
	table.insert(ItemHandler.jellyWalls, w)
	for i = #ItemHandler.jellyWalls, 1, -1 do if not ItemHandler.jellyWalls[i].alive and ItemHandler.jellyWalls[i] ~= w then table.remove(ItemHandler.jellyWalls, i) end end
	fxEvent:FireAllClients("jellyWall", cf.Position, m, p.wallTime or 6, flat)
	ItemHandler.jellyStep(w, p) -- the pop-up moment: whoever stands in it is bounced out to their side
	task.spawn(function()
		while w.alive and m.Parent and os.clock() - w.t0 < (p.wallTime or 6) do
			task.wait(0.05)
			if w.alive then ItemHandler.jellyStep(w, p) end
		end
		w.kill()
	end)
	return m
end
-- one tick of a jelly wall: anyone touching it, or running / flying into it, BOINGS back out on their own side
function ItemHandler.jellyStep(w, p)
	local W, Hh, Dp = p.wallW or 8, p.wallH or 6, p.wallD or 1.4
	local now = os.clock()
	for _, e in ipairs(CombatUtil.inRadius(w.cf.Position, nil, W / 2 + 4)) do
		local lp = w.cf:PointToObjectSpace(e.root.Position)
		if math.abs(lp.X) <= W / 2 + 0.6 and math.abs(lp.Y) <= Hh / 2 + 2.5 and math.abs(lp.Z) <= Dp / 2 + 2.2 and (w.cd[e.model] or 0) <= now then
			local side = lp.Z >= 0 and 1 or -1
			local vz = 0
			pcall(function() vz = w.cf:VectorToObjectSpace(e.root.AssemblyLinearVelocity).Z end)
			local touching = math.abs(lp.Z) <= Dp / 2 + 1.0
			local into = vz * side < -4 -- moving at the wall from their side
			if touching or into then
				w.cd[e.model] = now + (p.rebounce or 0.6)
				local dir = w.cf:VectorToWorldSpace(Vector3.new(0, 0, side))
				local kn = (e.model ~= w.owner) and w.knocker or nil
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					local old = e.root:FindFirstChild("SOPItemKnock")
					if old then old:Destroy() end -- a knock flying them into the jelly ends here: they bounce back
					if push(e.root, dir, p.bounceKnock or 30, p.bounceLift or 0.3, kn) then
						fxEvent:FireAllClients("jellyBoing", e.root.Position, w.model, dir)
						stats.hits += 1
					end
				end
			end
		end
	end
end

ItemHandler.decoys = {}
function ItemHandler.mirrorDecoy(pr, spot, vel)
	local p = pr.def.proj
	local char = pr.shooter
	if typeof(char) ~= "Instance" or not char.Parent then return nil end
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	if spot.Y < WATER_Y + 1 then return nil end
	local g = groundUnderAny(char, spot + Vector3.new(0, 2, 0), 6)
	if g then spot = g.Position end
	local croot = char:FindFirstChild("HumanoidRootPart")
	if not croot then return nil end
	local off = 3
	local cg = groundUnderAny(char, croot.Position, 14)
	if cg then off = math.clamp(croot.Position.Y - cg.Position.Y, 1.5, 6) end
	local was = char.Archivable
	char.Archivable = true
	local ok, m = pcall(function() return char:Clone() end)
	char.Archivable = was
	if not ok or not m then return nil end
	m.Name = "SOPMirrorDecoy"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("Sound") or d:IsA("Tool") or d:IsA("BodyMover") or d:IsA("ForceField")
			or d:IsA("AlignPosition") or d:IsA("AlignOrientation") or d:IsA("LinearVelocity") or d:IsA("VectorForce") then
			d:Destroy()
		end
	end
	for k in pairs(m:GetAttributes()) do m:SetAttribute(k, nil) end
	pcall(function()
		local CS = game:GetService("CollectionService")
		for _, t in ipairs(CS:GetTags(m)) do CS:RemoveTag(m, t) end
	end)
	local root = m:FindFirstChild("HumanoidRootPart")
	if not root then m:Destroy() return nil end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = true -- shots hit it
			d.Massless = true
		end
	end
	local hl = Instance.new("Highlight")
	hl.Name = "MirrorShimmer"
	hl.FillColor = Color3.fromRGB(170, 230, 255)
	hl.FillTransparency = 0.55
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.OutlineTransparency = 0.15
	hl.Parent = m
	local up = Vector3.new(0, off, 0)
	root.CFrame = CFrame.lookAt(spot + up, spot + up + flat)
	-- the limbs swing like a run (R6 motors in the Torso; a rig without them just glides)
	local motors = {}
	local torso = m:FindFirstChild("Torso")
	if torso then
		for _, nm in ipairs({ "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip" }) do
			local mo = torso:FindFirstChild(nm)
			if mo and mo:IsA("Motor6D") then table.insert(motors, { mo = mo, c0 = mo.C0, sign = (nm == "Left Shoulder" or nm == "Right Hip") and 1 or -1 }) end
		end
	end
	m.Parent = domeFolder
	local d = { model = m, root = root, owner = char, knocker = pr.knocker, ownerId = pr.ownerId, alive = true, t0 = os.clock(), dir = flat, p = p, def = pr.def }
	table.insert(ItemHandler.decoys, d)
	for i = #ItemHandler.decoys, 1, -1 do if not ItemHandler.decoys[i].alive and ItemHandler.decoys[i] ~= d then table.remove(ItemHandler.decoys, i) end end
	-- v733: the copy mirrors the owner's own last few seconds of running (from the 5 Hz trail), not a straight line
	d.pathTime = math.min(p.runTime or 4, 3)
	local list = trail[char]
	if list and #list > 1 then
		local cut = os.clock() - d.pathTime
		local first, last, total = nil, nil, 0
		local pts, cum = {}, {}
		for _, smp in ipairs(list) do
			if smp.t >= cut then
				local p0 = smp.cf.Position
				if not first then first = p0 end
				if last then
					total += (Vector3.new(p0.X - last.X, 0, p0.Z - last.Z)).Magnitude
				end
				table.insert(cum, total)
				table.insert(pts, Vector3.new(p0.X - first.X, 0, p0.Z - first.Z))
				last = p0
			end
		end
		if #pts > 1 and total > 2 then
			d.path, d.pathCum, d.pathLen, d.origin = pts, cum, total, root.Position
		end
	end
	fxEvent:FireAllClients("decoyIn", root.Position, m)
	task.spawn(function()
		local last = os.clock()
		while d.alive and m.Parent and os.clock() - d.t0 < (p.runTime or 4) do
			task.wait()
			local now = os.clock()
			local dt = math.min(0.1, now - last)
			last = now
			if not d.alive then break end
			-- run on while there is ground ahead (it stops at a pillar's edge instead of jumping into the sea)
			local here = root.Position
			local moving
			if d.path then -- v733: replay the mirrored path at the owner's own pace
				local el = math.clamp(now - d.t0, 0, d.pathTime)
				local travel = d.pathLen * (el / math.max(d.pathTime, 0.01))
				local i2 = 1
				for k = 2, #d.pathCum do if d.pathCum[k] <= travel then i2 = k else break end end
				local pa = d.path[i2]
				local pb = d.path[math.min(i2 + 1, #d.path)]
				local span = math.max((d.pathCum[i2 + 1] or d.pathLen) - d.pathCum[i2], 0.001)
				local rel = pa + (pb - pa) * math.clamp((travel - d.pathCum[i2]) / span, 0, 1)
				local tgt = Vector3.new(d.origin.X + rel.X, here.Y, d.origin.Z + rel.Z)
				local gnd = groundUnderAny(m, tgt + Vector3.new(0, 1, 0), off + 4)
				moving = gnd ~= nil and gnd.Position.Y > WATER_Y + 0.5
				if moving then
					local dv = pb - pa
					local face = dv.Magnitude > 0.3 and dv.Unit or d.dir
					root.CFrame = CFrame.lookAt(Vector3.new(tgt.X, gnd.Position.Y + off, tgt.Z), Vector3.new(tgt.X, gnd.Position.Y + off, tgt.Z) + face)
				end
			else
				local ahead = here + d.dir * ((p.runSpeed or 14) * dt)
				local gnd = groundUnderAny(m, ahead + d.dir * 1.2 + Vector3.new(0, 1, 0), off + 4)
				moving = gnd ~= nil and gnd.Position.Y > WATER_Y + 0.5
				if moving then
					root.CFrame = CFrame.lookAt(Vector3.new(ahead.X, gnd.Position.Y + off, ahead.Z), Vector3.new(ahead.X, gnd.Position.Y + off, ahead.Z) + d.dir)
				end
			end
			local a = moving and math.sin((now - d.t0) * 11) * 0.9 or 0
			for _, q in ipairs(motors) do q.mo.C0 = q.c0 * CFrame.Angles(0, 0, a * q.sign) end
			-- the first enemy to touch it makes it pop
			local near = CombatUtil.inRadius(root.Position, char, p.touch or 3.6)
			if near[1] then ItemHandler.decoyPop(d, near[1].model) break end
		end
		if d.alive then
			d.alive = false
			fxEvent:FireAllClients("decoyGone", root.Position, m)
			task.delay(0.35, function() if m.Parent then m:Destroy() end end)
		end
	end)
	return m
end
function ItemHandler.decoyPop(d, by)
	if not d.alive then return end
	d.alive = false
	local p = d.p
	local pos = d.root.Position
	fxEvent:FireAllClients("decoyPop", pos, d.model, p.popRadius or 6)
	for _, e in ipairs(CombatUtil.inRadius(pos, d.owner, p.popRadius or 6)) do
		local to = Vector3.new(e.root.Position.X - pos.X, 0, e.root.Position.Z - pos.Z)
		local dir = to.Magnitude > 0.3 and to.Unit or d.dir
		if CombatUtil.isProtected(e.model) or CombatUtil.barrierBlocks(e.model, pos) then -- Nov 12: a forward barrier facing the pop
			if CombatUtil.barrierBlocks(e.model, pos) and CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, e.model, d.knocker, p.popKnock or 30, pos) end
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, d.knocker, nil) end
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		elseif push(e.root, dir, p.popKnock or 30, p.popLift or 0.4, d.knocker) then
			fxEvent:FireAllClients("hit", d.def.id, e.root.Position, e.model, d.ownerId, p.popKnock or 30)
			stats.hits += 1
		end
	end
	task.delay(0.15, function() if d.model.Parent then d.model:Destroy() end end)
end
-- a shot that hits a decoy pops it (unless it is its owner's own shot); the shot then lands as it normally would
function ItemHandler.decoyHit(inst, pr)
	for _, d in ipairs(ItemHandler.decoys) do
		if d.alive and inst:IsDescendantOf(d.model) and pr.shooter ~= d.owner then
			ItemHandler.decoyPop(d, pr.shooter)
			return true
		end
	end
	return false
end
-- ===== [/v363] =====

-- Paint Bucket: a row of paint puddles ahead; on your own paint you zoom, everyone else is bogged down
function ItemHandler.paintTrail(char, spot, dir, def)
	local pl = def.place
	local m = Instance.new("Model")
	m.Name = "SOP" .. def.id
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PaintSplat")
	local spots = {}
	for i = 1, (pl.count or 3) do
		local at = spot + dir * ((i - 1) * (pl.spacing or 3.6))
		local g = (i == 1) and { Position = spot } or groundUnderAny(char, at + Vector3.new(0, 3, 0), 7)
		if g then
			local p0 = g.Position
			table.insert(spots, p0)
			if tpl then
				local s0 = tpl:Clone()
				for _, q in ipairs(s0:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() s0:ScaleTo(pl.scale or 1.35) end)
				s0:PivotTo(CFrame.new(p0 + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
				s0.Parent = m
			end
		end
	end
	m.Parent = placedFolder or Workspace
	return m, spots
end
function ItemHandler.paintStep(e)
	local pl = e.def.place
	local R = pl.radius or 2.3
	for _, spot in ipairs(e.spots or {}) do
		for _, t in ipairs(CombatUtil.inRadius(spot, nil, R + 3)) do
			local d = t.root.Position - spot
			if Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -1 and d.Y < 5 then
				if t.model == e.owner then
					CombatUtil.setMod(t.hum, "item_paintfast", { mult = pl.fast or 1.6, jumpMult = pl.jump or 1.3 }, 0.3)
				else
					CombatUtil.setMod(t.hum, "item_paintslow", { mult = pl.slow or 0.5 }, 0.3)
				end
			end
		end
	end
end


-- ===== v131 batch M1 helpers =====
-- Chili Pepper: on fire for a few seconds: anyone close is burned and blown away (melee on you burns the attacker:
-- see the melee hit loop)
local spicy = {}
ItemHandler.spicy = spicy
function ItemHandler.spicyOn(char, def)
	local dur = def.duration or 5
	char:SetAttribute("SOPSpicyUntil", os.clock() + dur)
	spicy[char] = { def = def, untilT = os.clock() + dur, cool = {} }
	fxEvent:FireAllClients("spicy", char, dur)
end
local spicyAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(spicy) == nil then return end
	spicyAcc += dt
	if spicyAcc < 0.1 then return end
	spicyAcc = 0
	local now = os.clock()
	for char, sp in pairs(spicy) do
		local ok, err = pcall(function()
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and root and hum and hum.Health > 0) or now > sp.untilT then
				spicy[char] = nil
				if char.Parent then char:SetAttribute("SOPSpicyUntil", nil) end
				fxEvent:FireAllClients("spicyEnd", char)
				return
			end
			local R = sp.def.auraRadius or 3.6
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R + 1)) do
				local d = t.root.Position - root.Position
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 5 and now >= (sp.cool[t.model] or 0) then
					sp.cool[t.model] = now + 0.6
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), sp.def.auraKnock or 26, 0.4, Players:GetPlayerFromCharacter(char) or char) then
						fxEvent:FireAllClients("burn", t.model, t.root.Position)
						fxEvent:FireAllClients("hit", "ChiliPepper", t.root.Position, t.model, 0, sp.def.auraKnock or 26)
					end
				end
			end
		end)
		if not ok then spicy[char] = nil warn("[ItemHandler] spicy: " .. tostring(err)) end
	end
end)

-- Ice Cream: each hit stacks a scoop (8 s): 1 = slower, 2 = slower + no jump, 3 = topple, then the stack resets
local scoops = setmetatable({}, { __mode = "k" })
ItemHandler.scoops = scoops
function ItemHandler.scoopOn(model, root, def, knocker)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local st = scoops[model]
	local now = os.clock()
	local T = def.proj.stackTime or 8
	if not st or now > st.untilT then st = { n = 0 } end
	st.n += 1
	st.untilT = now + T
	scoops[model] = st
	local n = st.n
	model:SetAttribute("SOPScoops", n)
	if n >= 3 then
		scoops[model] = nil
		model:SetAttribute("SOPScoops", nil)
		pcall(function() CombatUtil.clearMod(hum, "item_scoop") end)
		hum.PlatformStand = true
		model:SetAttribute("SOPTangledUntil", now + 1.2)
		fxEvent:FireAllClients("scoop", model, 3, 1.2)
		task.delay(1.2, function()
			if hum.Parent then
				hum.PlatformStand = false
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			end
			if model.Parent then model:SetAttribute("SOPTangledUntil", nil) end
		end)
	else
		CombatUtil.setMod(hum, "item_scoop", n == 1 and { mult = 0.8 } or { mult = 0.6, noJump = true }, T)
		fxEvent:FireAllClients("scoop", model, n, T)
		task.delay(T + 0.05, function()
			if scoops[model] == st and os.clock() >= st.untilT then
				scoops[model] = nil
				if model.Parent then model:SetAttribute("SOPScoops", nil) end
				fxEvent:FireAllClients("scoop", model, 0, 0)
			end
		end)
	end
	return n
end

-- Gong: each bong silences everyone near it (not its owner): no items for a moment
function ItemHandler.gongBong(e)
	local p = e.def.place
	local R = p.radius or 15
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			t.model:SetAttribute("SOPSilenceUntil", os.clock() + (p.silence or 2))
			fxEvent:FireAllClients("silenced", t.model, p.silence or 2)
		end
	end
	fxEvent:FireAllClients("bong", e.pos, R, e.model)
	return n
end

-- Magnifying Glass: the beam locks on and heats them up; if they're still in range and in sight when it's hot: POP
function ItemHandler.sunbeam(char, e, def, knocker, ownerId)
	local heat = def.heatTime or 1.3
	fxEvent:FireAllClients("sunbeam", char, e.model, heat)
	task.spawn(function()
		local t0 = os.clock()
		local broke = false
		while os.clock() - t0 < heat do
			task.wait(0.1)
			local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
			if not (char.Parent and head and e.root.Parent and e.hum and e.hum.Health > 0) then broke = true break end
			local to = e.root.Position - head.Position
			if to.Magnitude > (def.range or 42) + 6 then broke = true break end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char, e.model, projFolder, placedFolder }
			local hit = Workspace:Raycast(head.Position, to, rp)
			if hit and not (hit.Instance and hit.Instance:IsDescendantOf(e.model)) then broke = true break end
		end
		if broke then fxEvent:FireAllClients("sunbeamOff", char, e.model) return end
		if CombatUtil.isProtected(e.model) then
			fxEvent:FireAllClients("block", e.root.Position, e.model)
			fxEvent:FireAllClients("sunbeamOff", char, e.model)
			return
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local d = root and (e.root.Position - root.Position) or Vector3.new(0, 0, -1)
		if push(e.root, Vector3.new(d.X, 0, d.Z), def.knock or 52, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 52)
		end
		fxEvent:FireAllClients("sunPop", e.model, e.root.Position)
	end)
end


-- ===== v132 batch M2 helpers =====
-- Watermelon: SMASH (a small blast) and 4 slices fly out in a cross: anyone near a slice's line within range is bowled over
function ItemHandler.melonSmash(pr, spot)
	local p = pr.def.proj
	local hits = blast(pr.def.id, { blastRadius = p.blastRadius or 5, blastMax = p.blastMax or 36, blastMin = p.blastMin or 20, lift = p.lift or 0.4 },
		spot + Vector3.new(0, 1, 0), CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, nil)
	local a0 = math.random() * math.pi * 2
	local dirs = {}
	for i = 1, (p.slices or 4) do
		local a = a0 + (i - 1) * (math.pi * 2 / (p.slices or 4))
		table.insert(dirs, Vector3.new(math.cos(a), 0, math.sin(a)))
	end
	local done = {}
	for _, t in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), (p.sliceRange or 15) + 1)) do
		local d = t.root.Position - spot
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > (p.blastRadius or 5) and math.abs(d.Y) < 7 and not done[t.model] then
			for _, sd in ipairs(dirs) do
				local along = fl:Dot(sd)
				local off = (fl - sd * along).Magnitude
				if along > 0 and along <= (p.sliceRange or 15) and off <= 2.2 then
					done[t.model] = true
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, sd, p.sliceKnock or 34, 0.35, pr.knocker) then
						hits += 1
						fxEvent:FireAllClients("hit", pr.def.id, t.root.Position, t.model, pr.ownerId, p.sliceKnock or 34)
					end
					break
				end
			end
		end
	end
	fxEvent:FireAllClients("melonSmash", spot, dirs, p.sliceRange or 15)
	return hits
end

-- Fishing Net: held up, it catches shots from the front; the catcher gets that item (one use)
local netTok = setmetatable({}, { __mode = "k" })
function ItemHandler.netUp(char, def)
	local tok = {}
	netTok[char] = tok
	char:SetAttribute("SOPNetUntil", os.clock() + (def.duration or 3.5))
	fxEvent:FireAllClients("netUp", char, def.duration or 3.5)
	task.delay(def.duration or 3.5, function()
		if netTok[char] == tok and char.Parent then char:SetAttribute("SOPNetUntil", nil) end
	end)
end
function ItemHandler.netCatch(pr, model, pos)
	if (model:GetAttribute("SOPNetUntil") or 0) <= os.clock() then return false end
	local def = pr.def
	if def.proj.path == "boomerang" then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
	local inc = Vector3.new(-vel.X, 0, -vel.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 or inc.Unit:Dot(look.Unit) < 0.2 then return false end
	fxEvent:FireAllClients("projEnd", pr.id, pos, Vector3.new(0, 1, 0), "reflect", model)
	local gotName
	local items = game:GetService("ServerStorage"):FindFirstChild("Items")
	local tpl = items and def.tool and items:FindFirstChild(def.tool)
	if tpl then
		local t = tpl:Clone()
		t:SetAttribute("Uses", 1)
		t:SetAttribute("UsedUp", nil)
		t.Parent = backpackFor(model, true) or model
		gotName = def.tool
	end
	fxEvent:FireAllClients("netCatch", model, pos, gotName)
	return true
end

-- Confetti Cannon: a cone of confetti blows everyone in front away; the kick throws you backward (and up)
function ItemHandler.confettiPop(char, root, def, look, aim, knocker, ownerId)
	local hits = 0
	local cosA = math.cos(math.rad(def.coneDeg or 40))
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 11) + 1.5)) do
		local to = e.root.Position - root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude <= (def.range or 11) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(look) >= cosA) then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			elseif push(e.root, fl.Magnitude > 0.3 and fl or look, def.knock or 42, def.lift or 0.45, knocker) then
				hits += 1
				fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 42)
			end
		end
	end
	-- the kick: opposite to where you aimed (aiming down kicks you up more)
	for _, n in ipairs({ "SOPItemKnock", "SOPRecoil" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local back = -Vector3.new(aim.X, 0, aim.Z)
	back = back.Magnitude > 0.1 and back.Unit or -look
	local up = (def.recoilUp or 30) + math.max(0, -aim.Y) * 35
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPRecoil"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	local kick = (ownerId == 0) and 0.45 or 1 -- bots (beginners) get a gentler kick so they don't launch themselves off
	bv.Velocity = (back * (def.recoil or 52) * (1 - math.max(0, -aim.Y) * 0.5) + Vector3.new(0, up, 0)) * kick
	bv.Parent = root
	Debris:AddItem(bv, 0.22)
	fxEvent:FireAllClients("confetti", char, root.Position, look)
	return hits
end

-- Anchor: chained to a spot for a few seconds: knocked past the chain's length, you're stopped and hauled back
local anchors = {}
ItemHandler.anchors = anchors
function ItemHandler.anchorOn(char, root, def)
	local old = anchors[char]
	if old and old.model and old.model.Parent then old.model:Destroy() end
	local g = groundUnderAny(char, root.Position, 12)
	local spot = g and g.Position or (root.Position - Vector3.new(0, feetOf(char, root), 0))
	local m
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local items = game:GetService("ServerStorage"):FindFirstChild("Items")
	local tpl = items and items:FindFirstChild(def.tool)
	m = Instance.new("Model")
	m.Name = "SOPAnchor"
	if tpl then
		local h = tpl:FindFirstChild("Handle")
		for _, p in ipairs(tpl:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.Parent = m
			end
		end
	end
	-- the anchor hangs down from its grip ring (origin) about 1.8: stand it on the ground, scaled up a bit
	m.WorldPivot = CFrame.new()
	pcall(function() m:ScaleTo(1.5) end)
	m:PivotTo(CFrame.new(spot + Vector3.new(0, 1.82 * 1.5 - 0.3, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	m.Parent = placedFolder
	anchors[char] = { root = root, spot = spot, untilT = os.clock() + (def.duration or 6), L = def.chain or 7, model = m }
	char:SetAttribute("SOPAnchorUntil", os.clock() + (def.duration or 6))
	fxEvent:FireAllClients("anchorOn", char, m, spot, def.duration or 6)
end
local function anchorEnd(char)
	local a = anchors[char]
	anchors[char] = nil
	if a then
		if a.model and a.model.Parent then a.model:Destroy() end
		local pull = a.root and a.root:FindFirstChild("SOPAnchorPull")
		if pull then pull:Destroy() end
	end
	if char.Parent then char:SetAttribute("SOPAnchorUntil", nil) end
	fxEvent:FireAllClients("anchorEnd", char)
end
local anchorAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(anchors) == nil then return end
	anchorAcc += dt
	if anchorAcc < 0.05 then return end
	anchorAcc = 0
	local now = os.clock()
	for char, a in pairs(anchors) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and a.root.Parent and hum and hum.Health > 0) or now > a.untilT then anchorEnd(char) return end
			local d = a.root.Position - (a.spot + Vector3.new(0, 3, 0))
			local dist = d.Magnitude
			if dist > 45 then anchorEnd(char) return end -- teleported / rewound far away: the chain lets go
			local pull = a.root:FindFirstChild("SOPAnchorPull")
			if dist > a.L then
				local k = a.root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end -- the chain snaps tight: the knock ends here
				if not pull then
					pull = Instance.new("BodyVelocity")
					pull.Name = "SOPAnchorPull"
					pull.MaxForce = Vector3.new(1e5, 1e5, 1e5)
					pull.P = 4000
					pull.Parent = a.root
					fxEvent:FireAllClients("anchorTug", char)
				end
				pull.Velocity = -d.Unit * math.clamp(dist * 5, 18, 60)
			elseif pull and dist < a.L - 1.5 then
				pull:Destroy()
			end
		end)
		if not ok then anchors[char] = nil warn("[ItemHandler] anchor: " .. tostring(err)) end
	end
end)

-- ===== v141 Bounce Shroom: a ballistic launch that lands on the nearest other fighter, then a stomp =====
function ItemHandler.shroomBounce(e, t)
	local p = e.def.place
	local best, bd = nil, p.sight or 50
	for _, o in ipairs(CombatUtil.inRadius(t.root.Position, t.model, p.sight or 50)) do
		local dd = (o.root.Position - t.root.Position).Magnitude
		if dd < bd and dd > 4 then best, bd = o, dd end
	end
	local T = p.flight or 1.1
	local g = Workspace.Gravity
	local v
	if best then
		local to = best.root.Position - t.root.Position
		v = Vector3.new(to.X / T, (to.Y + 0.5 * g * T * T) / T, to.Z / T)
	else
		v = Vector3.new(0, 0.5 * g * T, 0) -- nobody around: straight up and back down
	end
	for _, n in ipairs({ "SOPItemKnock", "SOPShroom" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPShroom"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = v
	bv.Parent = t.root
	Debris:AddItem(bv, 0.12)
	pcall(function() t.root.AssemblyLinearVelocity = v end)
	if e.knocker and t.model ~= e.owner then KnockTag:tag(t.model, e.knocker) end
	fxEvent:FireAllClients("shroom", e.pos, t.model, e.model)
	if best then
		local gen = ItemHandler.roundGen
		task.delay(T * 0.95, function()
			if ItemHandler.roundGen ~= gen or not (t.root.Parent and best.root.Parent) then return end
			local dd = best.root.Position - t.root.Position
			if dd.Magnitude <= (p.stompRadius or 5) then
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", best.root.Position, best.model)
				else
					local kn = Players:GetPlayerFromCharacter(t.model) or t.model
					if push(best.root, Vector3.new(dd.X, 0, dd.Z), p.stompKnock or 44, 0.45, kn) then
						fxEvent:FireAllClients("stomp", best.root.Position, best.model)
						fxEvent:FireAllClients("hit", e.def.id, best.root.Position, best.model, 0, p.stompKnock or 44)
					end
				end
			end
		end)
	end
end

-- ===== v139 batch O2 helpers =====
-- Bubble Tea: auto-spit boba pearls at the nearest enemy
local bobas = {}
ItemHandler.bobas = bobas
function ItemHandler.bobaOn(char, root, def, knocker, ownerId)
	local tok = {}
	bobas[char] = tok
	char:SetAttribute("SOPBobaUntil", os.clock() + (def.duration or 8))
	fxEvent:FireAllClients("boba", char, def.duration or 8)
	task.spawn(function()
		local t0 = os.clock()
		while bobas[char] == tok and os.clock() - t0 < (def.duration or 8) do
			task.wait(def.every or 0.8)
			local hum = char:FindFirstChildOfClass("Humanoid")
			local head = char:FindFirstChild("Head")
			if not (char.Parent and root.Parent and hum and hum.Health > 0 and head) then break end
			local best, bd = nil, def.sight or 42
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local dd = (t.root.Position - head.Position).Magnitude
				if dd < bd and (t.model:GetAttribute("SOPGhostUntil") or 0) <= os.clock() then best, bd = t, dd end
			end
			if best and ItemHandler._launch then
				local o = head.Position + Vector3.new(0, -0.3, 0)
				local spd = Ballistics.speedFor(def.proj, 1)
				local dir = Ballistics.solve(o, best.root.Position, spd, def.proj.gravity, false) or (best.root.Position - o).Unit
				ItemHandler._launch(def, char, knocker, ownerId, o, dir, 1, 0)
			end
		end
		if bobas[char] == tok then bobas[char] = nil if char.Parent then char:SetAttribute("SOPBobaUntil", nil) end end
	end)
end

-- Spray Can: everyone in the mist sneezes 3 times; each ACHOO jolts them backward
function ItemHandler.sprayOut(char, root, def, look, knocker, ownerId)
	local cosA = math.cos(math.rad(def.coneDeg or 32))
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 13) + 1)) do
		local to = t.root.Position - root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude <= (def.range or 13) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(look) >= cosA) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				KnockTag:tag(t.model, knocker)
				t.model:SetAttribute("SOPSneezeUntil", os.clock() + (def.sneezes or 3) * (def.sneezeEvery or 0.7) + 0.2)
				fxEvent:FireAllClients("sprayed", t.model)
				local gen = ItemHandler.roundGen
				task.spawn(function()
					for k = 1, def.sneezes or 3 do
						task.wait(def.sneezeEvery or 0.7)
						if not (t.root.Parent and t.hum and t.hum.Health > 0) or ItemHandler.roundGen ~= gen then break end
						local lk = t.root.CFrame.LookVector
						push(t.root, -Vector3.new(lk.X, 0, lk.Z), def.sneezeKnock or 26, def.sneezeLift or 0.3, knocker)
						fxEvent:FireAllClients("sneeze", t.model, k)
					end
					if t.model.Parent then t.model:SetAttribute("SOPSneezeUntil", nil) end
				end)
			end
		end
	end
	fxEvent:FireAllClients("spray", char, root.Position, look, def.range or 13)
	return n
end

-- Trumpet: a ring of sound rolls out in every direction; jump over it to dodge
function ItemHandler.trumpetWave(char, root, def, knocker, ownerId)
	local center = root.Position
	local floorY = center.Y
	local R, T = def.range or 30, def.waveTime or 1.5
	fxEvent:FireAllClients("wave", char, center, R, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local done = {}
		local t0 = os.clock()
		while os.clock() - t0 < T and ItemHandler.roundGen == gen do
			task.wait(0.05)
			local r = R * math.min(1, (os.clock() - t0) / T)
			for _, t in ipairs(CombatUtil.inRadius(center, char, R + 2)) do
				if not done[t.model] then
					local d = t.root.Position - center
					local fl = Vector3.new(d.X, 0, d.Z).Magnitude
					if math.abs(fl - r) <= 2.2 then
						done[t.model] = true
						if d.Y > (def.jumpClear or 2.6) then
							fxEvent:FireAllClients("waveDodge", t.model)
						elseif CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 36, def.lift or 0.4, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 36)
						end
					end
				end
			end
		end
	end)
end

-- Bomb Bag: a land mine where it lands (owner's placed item; the first enemy close sets it off)
function ItemHandler.mineAt(pr, spot)
	local pl = ItemHandler.placed
	if not pl then return end
	local def = pr.def
	local mine = {}
	for _, e in ipairs(pl) do if e.kind == "mine" and e.owner == pr.shooter and not e.dead then table.insert(mine, e) end end
	while #mine >= 2 do local old = table.remove(mine, 1) old.dead = true if old.model and old.model.Parent then old.model:Destroy() end end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BombBag")
	local m = tpl and tpl:Clone() or Instance.new("Model")
	m.Name = "SOPMine"
	for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
	pcall(function() m:ScaleTo(1.6) end)
	m:PivotTo(CFrame.new(spot + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	m:SetAttribute("Owner", pr.ownerId)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	table.insert(pl, { kind = "mine", model = m, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, pos = spot, t0 = os.clock(),
		def = { id = def.id, place = def.proj, selfAffect = def.selfAffect, selfLeaveR = def.selfLeaveR } }) -- v200: Bomb Bag mines catch their owner too
	fxEvent:FireAllClients("mineSet", spot, m)
end

-- ===== v142 batch P1 helpers =====
-- Karma Bell: whoever knocked you last (10 s) gets a ghost bell slammed down on them, wherever they are
function ItemHandler.karmaBell(char, root, def, knocker, ownerId)
	local foeModel
	local rec = ItemHandler.lastBy[char]
	if rec and os.clock() - rec.t <= (def.karmaWindow or 10) and rec.kc and rec.kc.Parent and rec.kc ~= char then foeModel = rec.kc end
	if not foeModel then
		local pl = KnockTag:getLast(char, KnockTag.LEGACY_WINDOW or 6) -- v229: kill credit lost its time limit; the bell keeps its old 6 s
		if pl and pl.Character and pl.Character ~= char then foeModel = pl.Character end
	end
	local foe
	if foeModel then
		for _, t in ipairs(CombatUtil.getTargets(char)) do if t.model == foeModel then foe = t break end end
	end
	local karma = foe ~= nil
	if not foe then foe = CombatUtil.nearest(root.Position, char, def.fallbackRange or 35) end
	fxEvent:FireAllClients("bellRing", char, root.Position, foe and foe.model or nil, karma)
	if not foe then return 0 end
	local kn = karma and (def.karmaKnock or 56) or (def.fallbackKnock or 28)
	local lf = karma and (def.karmaLift or 0.55) or 0.35
	local gen = ItemHandler.roundGen
	task.delay(0.4, function()
		if ItemHandler.roundGen ~= gen or not (foe.root.Parent and foe.hum.Health > 0) then return end
		if CombatUtil.isProtected(foe.model) then fxEvent:FireAllClients("block", foe.root.Position, foe.model) return end
		local away = foe.root.Position - (root.Parent and root.Position or foe.root.Position)
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 0.5 then local lk = foe.root.CFrame.LookVector away = -Vector3.new(lk.X, 0, lk.Z) end
		if push(foe.root, away, kn, lf, knocker) then
			fxEvent:FireAllClients("karmaHit", foe.model, foe.root.Position, karma)
			fxEvent:FireAllClients("hit", def.id, foe.root.Position, foe.model, ownerId, kn)
			stats.hits += 1
		end
	end)
	return 1
end

-- Pizza Slice: a cheese string links the victim to the nearest other person; yanked together, BONK
function ItemHandler.cheeseLink(pr, model, root, vel, power)
	local p = pr.def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	local pos = root.Position
	local best, bd = nil, p.linkRange or 30
	for _, t in ipairs(CombatUtil.inRadius(pos, pr.shooter, p.linkRange or 30)) do
		if t.model ~= model and not CombatUtil.isProtected(t.model) then
			local d = (t.root.Position - pos).Magnitude
			if d < bd then best, bd = t, d end
		end
	end
	if not best or not hum or CombatUtil.isProtected(model) then
		push(root, vel, p.knockMax or 28, p.lift or 0.3, pr.knocker)
		fxEvent:FireAllClients("cheeseSplat", model, pos)
		return false
	end
	local a = { model = model, root = root, hum = hum }
	local b = best
	fxEvent:FireAllClients("cheeseLink", a.model, b.model, p.pullTime or 0.8)
	local bvs = {}
	for _, t in ipairs({ a, b }) do
		local o = t.root:FindFirstChild("SOPCheese") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPCheese"
		bv.MaxForce = Vector3.new(4e4, 0, 4e4)
		bv.P = 3000
		bv.Velocity = Vector3.zero
		bv.Parent = t.root
		Debris:AddItem(bv, (p.pullTime or 0.8) + 0.2)
		bvs[t] = bv
		t.model:SetAttribute("LastItemHit", os.clock())
	end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (p.pullTime or 0.8) and ItemHandler.roundGen == gen do
			if not (a.root.Parent and b.root.Parent and bvs[a].Parent and bvs[b].Parent) then break end
			local d = b.root.Position - a.root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude < 3.2 then break end
			local u = fl.Unit * (p.pullSpeed or 34)
			bvs[a].Velocity = u
			bvs[b].Velocity = -u
			task.wait(0.05)
		end
		local pulled = bvs[a].Parent ~= nil and bvs[b].Parent ~= nil
		for _, bv in pairs(bvs) do if bv.Parent then bv:Destroy() end end
		if ItemHandler.roundGen ~= gen or not pulled then return end
		if not (a.root.Parent and b.root.Parent and a.hum.Health > 0 and b.hum.Health > 0) then return end
		local d = b.root.Position - a.root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude < 0.2 then fl = Vector3.new(1, 0, 0) end
		local mid = (a.root.Position + b.root.Position) / 2
		push(a.root, -fl, p.bonk or 46, p.bonkLift or 0.5, pr.knocker)
		push(b.root, fl, p.bonk or 46, p.bonkLift or 0.5, pr.knocker)
		fxEvent:FireAllClients("cheeseBonk", mid, a.model, b.model)
		fxEvent:FireAllClients("hit", pr.def.id, b.root.Position, b.model, pr.ownerId, p.bonk or 46)
		stats.hits += 1
	end)
	return true
end

-- Water Gun: a 3 s stream that follows the way you face; the longer it stays on someone, the harder it pushes
function ItemHandler.hoseOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 3
	fxEvent:FireAllClients("hose", char, dur, def.range or 28)
	local press, lastWet, lastBlock = {}, {}, {}
	task.spawn(function()
		local t0 = os.clock()
		local first = true
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local dir = look
			if not first then
				local lk = root.CFrame.LookVector
				dir = Vector3.new(lk.X, 0, lk.Z)
				dir = dir.Magnitude > 0.1 and dir.Unit or look
			end
			first = false
			local origin = root.Position
			local best, bAlong = nil, (def.range or 28)
			for _, t in ipairs(CombatUtil.inRadius(origin, char, (def.range or 28) + 2)) do
				local to = t.root.Position - origin
				local along = to:Dot(dir)
				if along > 0 and along <= (def.range or 28) and math.abs(to.Y) < 6 then
					local perp = to - dir * along
					perp = Vector3.new(perp.X, 0, perp.Z)
					if perp.Magnitude <= (def.beam or 2.2) + along * 0.04 and along < bAlong then best, bAlong = t, along end
				end
			end
			if best then
				local now = os.clock()
				if CombatUtil.isProtected(best.model) then
					if now - (lastBlock[best.model] or 0) > 0.6 then lastBlock[best.model] = now fxEvent:FireAllClients("block", best.root.Position, best.model) end
				else
					press[best.model] = (press[best.model] or 0) + 1
					local kn = math.min((def.knockStart or 6) + (def.knockStep or 3.5) * (press[best.model] - 1), def.knockMax or 32)
					push(best.root, dir, kn, def.lift or 0.06, knocker)
					if now - (lastWet[best.model] or 0) > 1 then
						lastWet[best.model] = now
						best.model:SetAttribute("SOPWetUntil", now + (def.wetTime or 4))
						CombatUtil.setMod(best.hum, "item_wet", { mult = def.wetSpeed or 0.85 }, def.wetTime or 4)
						fxEvent:FireAllClients("wet", best.model, def.wetTime or 4)
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, kn)
					end
					stats.hits += 1
				end
			end
			task.wait(def.tick or 0.15)
		end
	end)
	return 1
end

-- Feather Duster: every swing sweeps the same way for everyone (alternating left / right)
ItemHandler.sweepSide = setmetatable({}, { __mode = "k" })
function ItemHandler.sweepDir(char, root, look)
	local side = -(ItemHandler.sweepSide[char] or -1)
	ItemHandler.sweepSide[char] = side
	local right = Vector3.new(-look.Z, 0, look.X)
	local d = right * side * 0.85 + look * 0.4
	fxEvent:FireAllClients("sweep", char, root.Position, look, side)
	return d.Magnitude > 0.1 and d.Unit or look
end

-- Treasure Chest (mimic): CHOMP, hold them in its jaws, then spit them out the way the chest faces
function ItemHandler.mimicChomp(e, t)
	local p = e.def.place
	local hold = p.hold or 1.4
	local gen = ItemHandler.roundGen
	local fwd = e.model:GetPivot().LookVector
	fwd = Vector3.new(fwd.X, 0, fwd.Z)
	if fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 0, -1) end
	fxEvent:FireAllClients("chomp", e.pos, t.model, e.model, hold)
	CombatUtil.setMod(t.hum, "item_mimic", { freeze = true, noJump = true }, hold)
	local o = t.root:FindFirstChild("SOPMimic") if o then o:Destroy() end
	local bp = Instance.new("BodyPosition")
	bp.Name = "SOPMimic"
	bp.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bp.P = 2e4
	bp.D = 900
	bp.Position = e.pos + Vector3.new(0, 2.2, 0)
	bp.Parent = t.root
	Debris:AddItem(bp, hold)
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	task.delay(hold, function()
		if bp.Parent then bp:Destroy() end
		e.done = true
		if ItemHandler.roundGen ~= gen or not (t.root.Parent and t.hum.Health > 0) then return end
		CombatUtil.clearMod(t.hum, "item_mimic")
		push(t.root, fwd, p.spit or 64, p.spitLift or 0.7, e.knocker)
		fxEvent:FireAllClients("spit", e.pos, t.model, e.model)
		fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.spit or 64)
	end)
end
-- ===== v143 batch P2 helpers =====
-- Snowman: the longer you stand in its cold, the slower you get; 2.5 s and you freeze solid
function ItemHandler.frostStep(e, now)
	local p = e.def.place
	if now - (e.lastT or e.t0) < 0.2 then return end
	local dt = math.min(0.4, now - (e.lastT or e.t0))
	e.lastT = now
	e.chill = e.chill or {}
	e.immune = e.immune or {}
	local R, F = p.radius or 12, p.freezeAt or 2.5
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local inside = Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 9
		local c = e.chill[t.model] or 0
		if inside and now >= (e.immune[t.model] or 0) and not CombatUtil.isProtected(t.model) then
			if c == 0 then fxEvent:FireAllClients("frosty", t.model) end
			c += dt
			if c >= F then
				c = 0
				e.immune[t.model] = now + (p.freezeTime or 1.6) + 2
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				CombatUtil.clearMod(t.hum, "item_frost")
				freezeOn(t.model, { duration = p.freezeTime or 1.6, shatter = p.shatter or 1.5 })
				fxEvent:FireAllClients("frostFreeze", t.model, t.root.Position)
				stats.hits += 1
			else
				CombatUtil.setMod(t.hum, "item_frost", { mult = math.max(0.3, 1 - (c / F) * 0.7) }, 0.35)
			end
		else
			c = math.max(0, c - dt * 1.5)
		end
		e.chill[t.model] = c
	end
end

-- Frisbee: a hit sends it right back to you (the throw isn't used up)
function ItemHandler.frisbeeReturn(pr, pos)
	local def = pr.def
	local shooter = pr.shooter
	if not (shooter and shooter.Parent) then return end
	local sr = shooter:FindFirstChild("HumanoidRootPart")
	fxEvent:FireAllClients("frisbeeBack", pos, shooter)
	local gen = ItemHandler.roundGen
	task.delay(0.45, function()
		if ItemHandler.roundGen ~= gen or not shooter.Parent then return end
		local hum = shooter:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local bp = backpackFor(shooter, true)
		local tool
		for _, where in ipairs({ shooter, bp }) do
			if where then
				for _, c in ipairs(where:GetChildren()) do
					if c:IsA("Tool") and c.Name == def.tool and not c:GetAttribute("UsedUp") then tool = c break end
				end
			end
			if tool then break end
		end
		if tool then
			tool:SetAttribute("Uses", math.min((tool:GetAttribute("Uses") or 0) + 1, def.uses or 2))
		else
			local items = game:GetService("ServerStorage"):FindFirstChild("Items")
			local tpl = items and items:FindFirstChild(def.tool)
			if tpl then
				local t = tpl:Clone()
				t:SetAttribute("Uses", 1)
				t:SetAttribute("UsedUp", nil)
				t.Parent = bp or shooter
			end
		end
		fxEvent:FireAllClients("frisbeeCaught", shooter)
	end)
end

-- OFFLINE TRIAL (v723 fixes): a REFUSED shot (Hookshot anchor refusal, Swap Blaster no-room cancel) gives one charge back.
-- Same give-back model as frisbeeReturn, but immediate: bump the pending-destroy token so a used-up tool is not destroyed,
-- hand the use back on the live tool, or re-grant a fresh 1-use copy if the tool is already gone (the 0.25 s destroy beat
-- the refusal, which lands when the shot does, up to ~1 s after the fire).
ItemHandler.refundUse = function(shooter, def, why, gen)
	if gen ~= nil and gen ~= ItemHandler.roundGen then return end -- OFFLINE TRIAL: round turned over since the shot - no re-grant into a new round
	if not (shooter and shooter.Parent) then return end
	if not def or (def.uses or 0) <= 0 then return end
	local hum = shooter:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local bp = backpackFor(shooter, true)
	local tool
	for _, where in ipairs({ shooter, bp }) do
		if where then
			for _, c in ipairs(where:GetChildren()) do
				if c:IsA("Tool") and Defs.idForTool(c) == def.id then tool = c break end
			end
		end
		if tool then break end
	end
	if tool then
		tool:SetAttribute("SOPConsumeTok", (tool:GetAttribute("SOPConsumeTok") or 0) + 1)
		tool:SetAttribute("UsedUp", nil)
		tool:SetAttribute("Uses", math.min((tool:GetAttribute("Uses") or 0) + 1, def.uses))
	else
		local items = game:GetService("ServerStorage"):FindFirstChild("Items")
		local tpl = items and items:FindFirstChild(def.tool)
		if not tpl then return end
		tool = tpl:Clone()
		tool:SetAttribute("Uses", 1)
		tool:SetAttribute("UsedUp", nil)
		tool.Parent = bp or shooter
	end
	local pl = Players:GetPlayerFromCharacter(shooter)
	if pl then fxEvent:FireClient(pl, "miss", def.id, why or "Shot saved!") end
end

-- Slime: rides their head and makes them hop around at random
local slimeTok = setmetatable({}, { __mode = "k" })
function ItemHandler.slimeOn(model, root, def, knocker)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	slimeTok[model] = tok
	local dur = p.slimeTime or 4
	model:SetAttribute("SOPSlimeUntil", os.clock() + dur)
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("slimed", model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and slimeTok[model] == tok and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			task.wait(p.hopEvery or 0.6)
			if slimeTok[model] ~= tok or not root.Parent or (model:GetAttribute("SOPSlimeUntil") or 0) <= os.clock() then break end
			if not root:FindFirstChild("SOPItemKnock") then
				local a = math.random() * math.pi * 2
				local o = root:FindFirstChild("SOPSlimeHop") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPSlimeHop"
				bv.MaxForce = Vector3.new(2.5e4, 6e4, 2.5e4)
				bv.P = 4000
				bv.Velocity = Vector3.new(math.cos(a) * (p.hopSide or 10), p.hopUp or 30, math.sin(a) * (p.hopSide or 10))
				bv.Parent = root
				Debris:AddItem(bv, 0.16)
				if knocker then KnockTag:tag(model, knocker) end
				fxEvent:FireAllClients("slimeHop", model)
			end
		end
		if slimeTok[model] == tok and model.Parent then
			model:SetAttribute("SOPSlimeUntil", nil)
			fxEvent:FireAllClients("unslimed", model)
		end
	end)
end

-- Rain Cloud: chases the nearest enemy (slower than walking), rains on whoever's under it
function ItemHandler.rainStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	local cf = e.model:GetPivot()
	e.cpos = e.cpos or (e.pos + Vector3.new(0, p.height or 6, 0))
	local cpos = e.cpos
	local best, bd = nil, p.sight or 60
	for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
		local d = t.root.Position - cpos
		local fd = Vector3.new(d.X, 0, d.Z).Magnitude
		if fd < bd then best, bd = t, fd end
	end
	local goal = cpos
	if best then
		local tp = best.root.Position
		local fl = Vector3.new(tp.X - cpos.X, 0, tp.Z - cpos.Z)
		local step = math.min(fl.Magnitude, (p.speed or 11) * dt)
		local ny = cpos.Y + math.clamp(tp.Y + (p.height or 6) - 1 - cpos.Y, -8 * dt, 8 * dt)
		goal = Vector3.new(cpos.X, ny, cpos.Z) + (fl.Magnitude > 0.05 and fl.Unit * step or Vector3.zero)
		e.cpos = goal
		e.model:PivotTo(cf.Rotation + goal)
	end
	e.pos = Vector3.new(goal.X, goal.Y - (p.height or 6), goal.Z)
````

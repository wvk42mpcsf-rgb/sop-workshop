# v1398 source pack 16

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0177-part-5

Path: `ServerScriptService/ItemHandler.server.lua`

Class: Script. Source line 15561; part 5 of 5. Full script SHA-256: `0b3a9fbb01fca1e8adf8f6ccece66c40edca3ccb1d0e8a16026695be3bf86fe6`.

````lua
			-- heavy swings land a beat after the click (matches the animation); nothing if you died or dropped it meanwhile
			task.delay(def.windup, function()
				if char.Parent and hum.Health > 0 and tool.Parent == char then
					local ok, err = pcall(doHits)
					if not ok then warn("[ItemHandler] swing " .. id .. ": " .. tostring(err)) end
				elseif def.travel then
					ItemHandler.tideRelease() -- died / dropped it during the windup: give the reserved wave slot back
				end
			end)
		else
			doHits()
		end
	elseif phase == "use" then
		if def.kind == "self" then
			startCooldown(key, id, def, player)
			tool:SetAttribute("UsedUp", true) -- one drink / one shield; no double use during the animation
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			task.delay(def.useTime or 0, function()
				if not char.Parent or hum.Health <= 0 then return end
				if id == "EnergyDrink" or def.effect == "energy" then -- [ItemsV2] Turbo Soda
					CombatUtil.setMod(hum, "item_energy", { mult = def.speedMult, jumpMult = def.jumpMult }, def.duration)
					energyFx(root, def.duration)
					fxEvent:FireAllClients("energy", char, def.duration)
				elseif id == "Shield" then
					shieldUp(char, root, def.duration)
					fxEvent:FireAllClients("shield", char, def.duration)
				elseif id == "Feather" then
					featherUp(char, root, def)
				elseif id == "GoldenApple" then
					appleUp(char, def)
				elseif id == "MirrorShield" then -- v112
					mirrorUp(char, def)
				elseif id == "BalloonBunch" then -- v114
					balloonUp(char, root, def, tool)
				elseif id == "Hourglass" then -- v115
					rewindTo(char, root, def)
				elseif id == "GhostPotion" then -- v120
					ghostOn(char, def)
				elseif id == "FishingNet" then -- v132
					ItemHandler.netUp(char, def)
				elseif id == "BubbleTea" then -- v139
					ItemHandler.bobaOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Popsicle" then -- v138
					ItemHandler.popsicleRefill(char, player, tool)
				elseif id == "Lightbulb" then -- v138
					ItemHandler.bulbFlash(char, root, def, knocker)
				elseif id == "ParachutePack" then -- v137
					ItemHandler.chuteArm(char, root, def)
				elseif id == "Bell" then -- v142
					ItemHandler.karmaBell(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Cupcake" then -- v143
					ItemHandler.frostingOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "RollerSkate" then -- v144
					ItemHandler.skateOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "BirthdayCake" then -- v144
					ItemHandler.cakeOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CrystalBall" then -- v145
					char:SetAttribute("SOPForesightUntil", os.clock() + (def.duration or 10))
					fxEvent:FireAllClients("foresight", char, def.duration or 10)
				elseif id == "Lollipop" then -- v147
					ItemHandler.hypnoSpin(char, root, def, knocker)
				elseif id == "Shovel" then -- v149
					ItemHandler.burrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "GlowStick" then -- v149
					ItemHandler.glowOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FoamFinger" then -- v150
					char:SetAttribute("SOPHypeUntil", os.clock() + (def.duration or 10))
					char:SetAttribute("SOPHype", 0)
					fxEvent:FireAllClients("hypeOn", char, def.duration or 10)
				elseif id == "Accordion" then -- v150
					ItemHandler.accordionClap(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "WateringCan" then -- v150
					ItemHandler.beanstalk(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Guitar" then -- v151
					ItemHandler.powerChord(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Wrench" then -- v151
					ItemHandler.wrenchRewire(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CoffeeMug" then -- v154
					char:SetAttribute("SOPCoffeeUntil", os.clock() + (def.duration or 8))
					fxEvent:FireAllClients("coffeeOn", char, def.duration or 8)
				elseif id == "ButterflyNet" then -- v154
					ItemHandler.netSnatch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Tambourine" then -- v154
					ItemHandler.tambourineSkip(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "ChessKnight" then -- v147
					ItemHandler.knightHop(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TopHat" then -- v148
					ItemHandler.hatHide(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Battery" then -- v155
					ItemHandler.staticOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sandwich" then -- v155
					char:SetAttribute("SOPLayersUntil", os.clock() + (def.duration or 15))
					char:SetAttribute("SOPLayers", def.layers or 4)
					char:SetAttribute("SOPLayerAbsorb", def.absorb or 0.35)
					fxEvent:FireAllClients("layersOn", char, def.layers or 4, def.duration or 15)
				elseif id == "CuckooClock" then -- v155
					ItemHandler.cuckooOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Candle" then -- v156
					ItemHandler.lightsOut(char, root, def)
				elseif id == "FireflyJar" then -- v156
					ItemHandler.fireflyBridge(char, root, def)
				elseif id == "HotAirBalloon" then -- v157
					ItemHandler.hotAirOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "IceSkate" then -- v157
					char:SetAttribute("SOPSpinUntil", os.clock() + (def.duration or 2.5))
					char:SetAttribute("SOPSpinRange", def.counterRange or 14)
					char:SetAttribute("SOPSpinMult", def.counterMult or 1.2)
					fxEvent:FireAllClients("pirouette", char, def.duration or 2.5)
				elseif id == "Teapot" then -- v157
					ItemHandler.teaParty(char, root, def, knocker)
				elseif id == "Tuba" then -- v159
					ItemHandler.oomPah(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "RubiksCube" then -- v159
					ItemHandler.cubeShuffle(char, root, def, knocker)
				elseif id == "Kazoo" then -- v159
					ItemHandler.kazooGiggles(char, root, def, knocker)
				elseif id == "HamsterBall" then -- v160
					ItemHandler.hamsterOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Quill" then -- v197
					ItemHandler.quillForge(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Mitten" then -- v197
					ItemHandler.thumbWar(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Frog" then -- v197
					ItemHandler.leapfrog(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Shark" then -- v197
					ItemHandler.sharkFin(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Ukulele" then -- v197
					ItemHandler.islandTime(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Tumbleweed" then -- v197
					ItemHandler.tumbleRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lunchbox" then -- v197
					ItemHandler.snackAttack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hairbrush" then -- v197
					ItemHandler.brushTangle(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Panda" then -- v197
					ItemHandler.pandaMonium(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Owl" then -- v197
					ItemHandler.owlWatch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bagel" then -- v190
					ItemHandler.bagelBounce(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Periscope" then -- v190
					ItemHandler.torpedoRun(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Thermos" then -- v190
					ItemHandler.thermalOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lobster" then -- v190
					ItemHandler.lobsterSnip(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SaltShaker" then -- v188
					ItemHandler.spillSalt(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Walrus" then -- v188
					ItemHandler.blubberOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Wheelbarrow" then -- v188
					ItemHandler.runawayBarrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pancake" then -- v187
					ItemHandler.pancakeRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Snowflake" then -- v187
					ItemHandler.snowflakeStar(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "ServiceBell" then -- v187
					ItemHandler.lastCall(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "OrigamiCrane" then -- v185
					ItemHandler.craneFlock(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Gavel" then -- v185
					ItemHandler.gavelVerdict(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TuningFork" then -- v185
					ItemHandler.tuningResonance(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Castanets" then -- v185
					ItemHandler.castanetsOle(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PaperFan" then -- v185
					ItemHandler.paperLight(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SnowShovel" then -- v184
					ItemHandler.snowPlow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Rollerblade" then -- v184
					ItemHandler.hipCheck(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Gumdrop" then -- v184
					ItemHandler.sweetSpot(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Unicycle" then -- v184
					ItemHandler.tightrope(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Flute" then -- v182
					ItemHandler.melodyLine(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Coconut" then -- v182
					ItemHandler.palmTree(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Waffle" then -- v182
					ItemHandler.shortStack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Taco" then -- v181
					ItemHandler.tooSpicy(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sushi" then -- v181
					ItemHandler.sushiFillet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pretzel" then -- v181
					ItemHandler.pretzelKnot(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bellows" then -- v181
					ItemHandler.bellowsRaspberry(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Snorkel" then -- v179
					ItemHandler.holdBreath(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Joystick" then -- v179
					ItemHandler.mirrorMode(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Acorn" then -- v179
					ItemHandler.acornNuts(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Burger" then -- v179
					ItemHandler.stackAttack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Raygun" then -- v178
					ItemHandler.polarityRay(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Nunchucks" then -- v178
					ItemHandler.nunchuckFlurry(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Violin" then -- v178
					ItemHandler.violinCrescendo(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Compass" then -- v178
					ItemHandler.compassOff(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pineapple" then -- v178
					ItemHandler.pineConga(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Crown" then -- v176
					ItemHandler.crownKing(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pinecone" then -- v176
					ItemHandler.pineBurst(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Shuriken" then -- v176
					ItemHandler.ninjaStep(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Didgeridoo" then -- v175
					ItemHandler.didgeRumble(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Trophy" then -- v175
					ItemHandler.trophyFetch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Scooter" then -- v175
					ItemHandler.scooterOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Abacus" then -- v175
					ItemHandler.abacusLine(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "MagicLamp" then -- v173
					ItemHandler.geniePuppet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Horseshoe" then -- v173
					ItemHandler.luckyStreak(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Trident" then -- v173
					ItemHandler.tridentThrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Stopwatch" then -- v173
					ItemHandler.timeBank(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hula" then -- v173
					ItemHandler.hulaLoop(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Microphone" then -- v172
					ItemHandler.simonSays(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hoverboard" then -- v172
					ItemHandler.hoverOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Dynamite" then -- v172
					ItemHandler.fuseChase(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SnowCone" then -- v170
					ItemHandler.snowballEffect(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CroquetMallet" then -- v170
					ItemHandler.roquet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FortuneCookie" then -- v170
					ItemHandler.fortune(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PaperLantern" then -- v169
					ItemHandler.lanternOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Banjo" then -- v169
					ItemHandler.banjoString(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "KayakPaddle" then -- v169
					ItemHandler.kayakRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Ladder" then -- v168
					ItemHandler.timber(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Mop" then -- v168
					ItemHandler.sweepUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Chopsticks" then -- v167
					ItemHandler.pluck(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Maracas" then -- v165
					char:SetAttribute("SOPRhythmUntil", os.clock() + (def.duration or 8))
					char:SetAttribute("SOPRhythmT0", os.clock())
					fxEvent:FireAllClients("rhythmOn", char, def.duration or 8, def.beat or 0.6)
				elseif id == "Bagpipes" then -- v165
					ItemHandler.fling(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FlamingoFloat" then -- v164
					char:SetAttribute("SOPFloatieUntil", os.clock() + (def.duration or 8))
					char:SetAttribute("SOPFloatieSide", def.sideMult or 0.3)
					char:SetAttribute("SOPFloatieLift", def.upLift or 1.1)
					fxEvent:FireAllClients("floatieOn", char, def.duration or 8)
				elseif id == "Snowboard" then -- v164
					ItemHandler.shred(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TreasureMap" then -- v164
					ItemHandler.treasureHunt(char, root, def)
				elseif id == "Sombrero" then -- v163
					ItemHandler.siesta(char, root, def)
				elseif id == "Harmonica" then -- v163
					ItemHandler.blues(char, root, def, knocker)
				elseif id == "RockingHorse" then -- v163
					ItemHandler.rodeo(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Popcorn" then -- v161
					ItemHandler.popcornOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Xylophone" then -- v161
					ItemHandler.xyloChairs(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sponge" then -- v135
					ItemHandler.spongeOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Anchor" then -- v132
					ItemHandler.anchorOn(char, root, def)
				elseif id == "ChiliPepper" then -- v131
					ItemHandler.spicyOn(char, def)
				elseif id == "SpikedShell" then -- v131
					ItemHandler.shellOut(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SpringShoes" then -- v126
					springOn(char, root, def, tool)
				elseif id == "Mushroom" then -- v125
					growOn(char, def)
				elseif id == "Whistle" then -- v125
					whistleBlow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lantern" then -- v125
					lanternFlash(char, root, def)
				elseif id == "GravityRemote" then -- v122
					gravityRemote(char, root, def)
				elseif id == "MysteryBox" then -- v122
					mysteryOpen(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Umbrella" then -- v121
					umbrellaUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bubblegum" then -- v121
					gumUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "MagicCarpet" then -- v118
					carpetOn(char, root, def, tool)
				elseif id == "Kite" then -- v118
					kiteOn(char, root, def)
				elseif id == "BeeHive" then -- v117
					beesOut(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PogoStick" then -- v116
					pogoOn(char, root, def, knocker, tool)
				elseif id == "RocketBoots" then -- v116
					rocketOn(char, root, def, knocker, player and player.UserId or 0, tool)
				end
			end)
			if id == "Shield" or id == "MirrorShield" or id == "PogoStick" or id == "Umbrella" or id == "FishingNet" then -- v132: the net stays up in your hand -- v116: the pogo stays in hand while you ride
				-- the shield stays in hand (raised) while it protects, then it is used up
				tool:SetAttribute("Uses", 0)
				task.delay((def.useTime or 0) + def.duration, function() if tool.Parent then tool:Destroy() end end)
			else
				tool:SetAttribute("Uses", 0)
				task.delay((def.useTime or 0) + 0.25, function() if tool.Parent then tool:Destroy() end end)
			end
		elseif def.kind == "place" or (isBot and def.kind == "throw" and def.place ~= nil) then -- v329: bots still set a Banana Peel / Launch Pad down
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local dir = a.dir
			if finite(dir) then
				local f = Vector3.new(dir.X, 0, dir.Z)
				if f.Magnitude > 0.1 then look = f end
			end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if not place(char, root, knocker, player and player.UserId or 0, def, tool, look) then
				if player then fxEvent:FireClient(player, "miss", id, "No ground there") end
				return false
			end
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			consume(tool, def, 0.25)
		elseif def.kind == "pulse" then -- v113 Thunder Drum: a beat after the hit, the shockwave
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			consume(tool, def, (def.windup or 0) + 0.3)
			task.delay(def.windup or 0, function()
				if char.Parent and hum.Health > 0 then
					local ok, err = pcall(drumPulse, char, root, def, knocker, player and player.UserId or 0)
					if not ok then warn("[ItemHandler] drum: " .. tostring(err)) end
				end
			end)
		elseif def.kind == "dash" then -- v121 Jetpack: a blast the way you look (mid-air too)
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			local dir = a.dir
			if not finite(dir) then dir = nil end
			jetDash(char, root, def, dir)
			consume(tool, def, 0.4)
		elseif def.kind == "drill" then -- v126 Drill
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			drillOn(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 1.5) + 0.2)
		elseif def.kind == "confetti" then -- v132 Confetti Cannon: a cone blast in front + recoil on you
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local aim = look
			if finite(a.dir) and a.dir.Magnitude > 0.5 then aim = a.dir.Unit local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.confettiPop(char, root, def, look, aim, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "vacuum" then -- v126 Leaf Blower: suck, then blow
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			vacuumOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2) + 0.4)
		elseif def.kind == "remote" then -- v123 Teleport Remote: first click drops the beacon, the second beams someone onto it
			if not beacons[char] then
				if not beaconDrop(char, root, def, tool) then
					if player then fxEvent:FireClient(player, "miss", id, "No ground there") end
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
			else
				local okB, why = beaconBeam(char, root, def, tool)
				if not okB then
					if player then fxEvent:FireClient(player, "miss", id, why or "No one in range") end
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				tool:SetAttribute("Uses", 0)
				tool:SetAttribute("UsedUp", true)
				task.delay(0.35, function() if tool.Parent then tool:Destroy() end end)
			end
		elseif def.kind == "yoyo" then -- v122 Yo-Yo: out and back along where you look
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			local dir = a.dir
			if not finite(dir) then dir = nil end
			yoyoThrow(char, root, def, dir, knocker, player and player.UserId or 0)
			consume(tool, def, (def.outTime or 0.2) + (def.backTime or 0.25) + 0.1)
		elseif def.kind == "roll" then -- v120 Bowling Ball
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			bowl(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, 0.3)
		elseif def.kind == "gust" and def.effect == "dryer" then -- v144 Hair Dryer: lifts and floats the first in line
			startCooldown(key, id, def, player, (def.duration or 2.5) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.dryerOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.5) + 0.2)
		elseif def.kind == "gust" and def.effect == "crash" then -- v147 Cymbals: CRASH, everyone near is rattled
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.cymbalCrash(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "foam" then -- v151 Fire Extinguisher: foam shoves them, the kick shoves you
			startCooldown(key, id, def, player, (def.duration or 2.5) + (def.cooldown or 1))
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.foamOn(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.5) + 0.3)
		elseif def.kind == "gust" and def.effect == "tsunami" then -- v154 Seashell: a wave that surfs everyone along
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f2 = Vector3.new(a.dir.X, 0, a.dir.Z) if f2.Magnitude > 0.1 then look = f2 end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.tsunami(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "vac" then -- v148 Vacuum: hoover up traps and shots, then spit the junk
			startCooldown(key, id, def, player, (def.duration or 2.2) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.vacuumOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.2) + 0.3)
		elseif def.kind == "gust" and def.effect == "hose" then -- v142 Water Gun: a stream that builds pressure
			startCooldown(key, id, def, player, (def.duration or 3) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.hoseOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 3) + 0.2)
		elseif def.kind == "gust" and (def.effect == "sneeze" or def.effect == "wave") then -- v139 Spray Can / Trumpet
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			if def.effect == "sneeze" then ItemHandler.sprayOut(char, root, def, look, knocker, player and player.UserId or 0)
			else ItemHandler.trumpetWave(char, root, def, knocker, player and player.UserId or 0) end
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "fear" then -- v118 Megaphone: BOO! everyone in the cone runs away
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("shout", char, root.Position, look, def.range or 24)
			local cosA = math.cos(math.rad(def.coneDeg or 35))
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 24)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude > 0.5 and fl.Unit:Dot(look) >= cosA and math.abs(d.Y) < 10 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						fearOn(t, fl.Unit, def, knocker)
					end
				end
			end
			consume(tool, def, 0.3)
		elseif def.kind == "gust" then -- v111 Wind Fan: a few seconds of wind out of the front
			startCooldown(key, id, def, player, def.duration + (def.cooldown or 0.5))
			local fixed = nil
			if isBot and finite(a.dir) then -- bots point it once (a player turns with the camera while it blows)
				local f = Vector3.new(a.dir.X, 0, a.dir.Z)
				if f.Magnitude > 0.1 then fixed = f.Unit end
			end
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			gust(char, root, tool, def, knocker, player and player.UserId or 0, fixed)
			consume(tool, def, def.duration + 0.1)
			if isBot then task.delay(def.duration, function() if char.Parent and tool.Parent == char then botAnim(char, def.anims.idle, def.anims.use) end end) end
		elseif def.kind == "target" then
			local head = char:FindFirstChild("Head") or root
			local dir = a.dir
			if not finite(dir) or dir.Magnitude < 0.5 then dir = root.CFrame.LookVector end
			local e = pickTarget(char, head.Position, dir.Unit, def.range, def.coneDeg)
			if not e then
				if player then fxEvent:FireClient(player, "miss", id, def.effect and "No one in range" or nil) end
				return false
			end
			if def.effect == "sunbeam" then -- v131 Magnifying Glass: lock on, heat up, POP
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.sunbeam(char, e, def, knocker, player and player.UserId or 0)
				consume(tool, def, (def.heatTime or 1.3) + 0.2)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "ufo" then -- v135 UFO: beam them up and fly them the way you face
				if CombatUtil.isProtected(e.model) or (e.model:GetAttribute("SOPUfoUntil") or 0) > os.clock() then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return true
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.ufoAbduct(char, root, e, def, knocker, tool)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "earworm" then -- v149 Saxophone: a contagious earworm
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				fxEvent:FireAllClients("saxRiff", char, e.model)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					ItemHandler.earworm(e, def, knocker, char, player and player.UserId or 0)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "prey" or def.effect == "mail" then -- v152 Pumpkin (your prey) / Mailbox (return to sender)
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				elseif def.effect == "prey" then
					ItemHandler.preyBy = ItemHandler.preyBy or setmetatable({}, { __mode = "k" })
					ItemHandler.preyBy[e.model] = char
					e.model:SetAttribute("SOPPreyUntil", os.clock() + (def.duration or 6))
					e.model:SetAttribute("SOPPreyMult", def.mult or 1.6)
					if knocker then KnockTag:tag(e.model, knocker) end
					fxEvent:FireAllClients("preyOn", e.model, def.duration or 6, char)
					stats.hits += 1
				else
					ItemHandler.mailBack(e, def, knocker, char)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "hex" then -- v147 Magic Wand: backfire hex
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					ItemHandler.hexOn(e.model, def, knocker, char)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "mark" then -- v148 Spyglass: spotted from afar
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					e.model:SetAttribute("SOPMarkedUntil", os.clock() + (def.duration or 8))
					e.model:SetAttribute("SOPMarkMult", def.mult or 1.4)
					if knocker then KnockTag:tag(e.model, knocker) end
					fxEvent:FireAllClients("marked", e.model, def.duration or 8, char)
					stats.hits += 1
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "grab" then -- v128 Plunger: suction on, hoist them over your head, throw them
				if CombatUtil.isProtected(e.model) or (e.model:GetAttribute("SOPGrabbedUntil") or 0) > os.clock() then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return true
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.plungerGrab(char, root, e, def, knocker, player and player.UserId or 0, dir.Unit)
				consume(tool, def, (def.holdTime or 0.7) + 0.2)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "zap" then -- v112 Lightning Staff: strikes and chains (each link checks its own Shield)
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				local tip = tool:FindFirstChild("LightningStaff_Bolt") or head
				zapChain(char, tip.Position, e, def, knocker, player and player.UserId or 0)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "anvil" then -- v117 Anvil: a shadow, then it drops on that spot
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local spot = e.root.Position
				local g = groundUnderAny(e.model, spot, 40)
				spot = g and g.Position or (spot - Vector3.new(0, 3, 0))
				fxEvent:FireAllClients("anvilWarn", spot, def.delay or 0.9, def.radius or 4)
				local ownerId = player and player.UserId or 0
				task.delay(def.delay or 0.9, function()
					local ok, err = pcall(anvilDrop, spot, def, char, knocker, ownerId)
					if not ok then warn("[ItemHandler] anvil: " .. tostring(err)) end
				end)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "freeze" then -- v115 Freeze Ray
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local tip = tool:FindFirstChild("RodTip", true)
				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) and Defs.VERSION and Defs.VERSION >= 300 then -- [ItemsV2] shielded = fizzle, zap kept
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					if player then fxEvent:FireClient(player, "miss", id, "Blocked by a shield") end
					return false
				end
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					freezeOn(e.model, def)
					if knocker then KnockTag:tag(e.model, knocker) end
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "shrink" then -- v113 Shrink Ray
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local tip = tool:FindFirstChild("RodTip", true)
				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					shrinkOn(e.model, def)
					if knocker then KnockTag:tag(e.model, knocker) end
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "magnet" then -- v112 Magnet: yank + steal their item
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local toMe = root.Position - e.root.Position
				push(e.root, Vector3.new(toMe.X, 0, toMe.Z), def.yank or 18, def.lift or 0.3, knocker)
				local stolen = magnetSteal(char, e.model)
				fxEvent:FireAllClients("magnet", id, char, e.model, stolen)
				fxEvent:FireAllClients("hit", id, e.root.Position, e.model, player and player.UserId or 0, def.yank or 18)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
				startCooldown(key, id, def, player)
				return false
			end
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			local myCF, theirCF = root.CFrame, e.root.CFrame
			local myPos, theirPos = myCF.Position, theirCF.Position
			if not ItemHandler.swapSafe(char, e.model, myPos, theirPos) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
				return false -- (cooldown already started above, as for a shielded target)
			end
			root.CFrame = CFrame.new(theirPos + Vector3.new(0, 3, 0)) * myCF.Rotation
			e.root.CFrame = CFrame.new(myPos + Vector3.new(0, 3, 0)) * theirCF.Rotation
			root.AssemblyLinearVelocity = Vector3.zero
			e.root.AssemblyLinearVelocity = Vector3.zero
			KnockTag:tag(e.model, knocker) -- swapping someone onto a crumbling pillar counts as your knock
			fxEvent:FireAllClients("swap", myPos, theirPos, char, e.model)
			consume(tool, def, 0.3)
		else
			return false
		end
	else
		return false
	end
	stats.uses += 1
	SSS:SetAttribute("ItemUsesTotal", stats.uses)
	SSS:SetAttribute("ItemHitsTotal", stats.hits)
	if player then usedEvent:FireClient(player, id, root.Position) end
	return true
end
ItemHandler.perform = perform

actionEvent.OnServerEvent:Connect(function(player, id, a)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ItemAction", 14, 1) then return end
	if type(id) ~= "string" or not Defs.Items[id] or type(a) ~= "table" then return end
	if type(a.phase) ~= "string" then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end -- v58: nothing before GO!
	local char = player.Character
	if not char then return end
	local ok, e = pcall(perform, player.UserId, player, char, player, id, a)
	if not ok then warn("[ItemHandler] " .. player.Name .. " " .. id .. ": " .. tostring(e)) end
	-- v110: a shot the server didn't take (cooldown race, shot cap, tool gone...) is taken back on the shooter's screen
	-- too, instead of a phantom arrow that flies but can't hit anything
	if a.phase == "fire" and not (ok and e == true) and type(a.nonce) == "number" then
		fxEvent:FireClient(player, "refused", id, a.nonce)
	end
end)

-- bots use their held item through the same perform(): BotUseItem:Invoke(model, id, actionTable)
local botUse = SSS:FindFirstChild("BotUseItem")
if not botUse then
	botUse = Instance.new("BindableFunction")
	botUse.Name = "BotUseItem"
	botUse.Parent = SSS
end
botUse.OnInvoke = function(model, id, a)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not model:GetAttribute("IsBot") then return false end
	local bots = Workspace:FindFirstChild("Bots")
	if not bots or model.Parent ~= bots or model:GetAttribute("Frozen") then return false end -- nothing before GO!
	if type(id) ~= "string" or not Defs.Items[id] then return false end
	if type(a) ~= "table" then a = { phase = (Defs.Items[id].kind == "melee") and "swing" or "use" } end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local ok, used = pcall(perform, model, nil, model, model, id, a)
	if not ok then warn("[ItemHandler] bot " .. id .. ": " .. tostring(used)) end
	return ok and used == true
end


-- v101: the Bow and Slingshot are held in the LEFT hand (the right hand draws the string). The tool's visuals hang off an
-- invisible HoldRoot: at rest it is welded to the Handle (HandleHold); while the tool sits in a character it is welded to
-- the left hand's grip instead (replicates to everyone; works for R15, R6 kit morphs and bots).
local function leftHandOf(char)
	local hand = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
	if not hand or not hand:IsA("BasePart") then return nil end
	local att = hand:FindFirstChild("LeftGripAttachment")
	local pos = (att and att:IsA("Attachment")) and att.Position
		or (hand.Name == "LeftHand" and Vector3.new(0, -0.15, 0) or Vector3.new(0, -1, 0))
	return hand, pos
end
local lhConns = setmetatable({}, { __mode = "k" }) -- [tool] = the hand-swap watcher
local setLeftHold
function setLeftHold(tool, char)
	if lhConns[tool] then lhConns[tool]:Disconnect() lhConns[tool] = nil end
	local root = tool:FindFirstChild("HoldRoot")
	if not root or not root:IsA("BasePart") then return end
	local hw = root:FindFirstChild("HandleHold")
	local lw = root:FindFirstChild("LeftHold")
	if char then
		local hand, pos = leftHandOf(char)
		if not hand then -- no left hand (odd morph): keep it on the Handle instead of letting it fall
			if lw then lw:Destroy() end
			if hw then hw.Enabled = true end
			return
		end
		local id = Defs.idForTool(tool)
		local d = id and Defs.Items[id]
		local cant = (d and d.leftHold and d.leftHold.cant) or 0
		if not lw then lw = Instance.new("Weld") lw.Name = "LeftHold" end
		lw.Part0 = hand
		lw.Part1 = root
		lw.C0 = CFrame.new(pos) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(cant))
		lw.C1 = CFrame.new()
		lw.Parent = root
		if hw then hw.Enabled = false end
		-- v105: if the arm is swapped out while held (a morph rebuilding limbs), re-seat it on the new hand
		local conn
		local sig = hand.AncestryChanged -- (the lune harness mock has no AncestryChanged)
		if sig then conn = sig:Connect(function()
			if hand:IsDescendantOf(char) then return end
			conn:Disconnect()
			task.defer(function()
				if tool.Parent == char then setLeftHold(tool, char) else setLeftHold(tool, nil) end
			end)
		end) lhConns[tool] = conn end
	else
		if lw then lw:Destroy() end
		if hw then hw.Enabled = true end
	end
end
local function watchLeftHold(char)
	local function isLH(c) return c:IsA("Tool") and c:GetAttribute("LeftHold") == true end
	char.ChildAdded:Connect(function(c) if isLH(c) then setLeftHold(c, char) end end)
	char.ChildRemoved:Connect(function(c) if isLH(c) then setLeftHold(c, nil) end end)
	for _, c in ipairs(char:GetChildren()) do if isLH(c) then setLeftHold(c, char) end end
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchLeftHold)
	if p.Character then watchLeftHold(p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
ItemHandler.setLeftHold = setLeftHold

-- bots: hold the equipped item with its idle animation
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hook(m)
		if not m:IsA("Model") then return end
		watchLeftHold(m)
		m.ChildAdded:Connect(function(c)
			local id = c:IsA("Tool") and Defs.idForTool(c)
			if id then
				local d = Defs.Items[id]
				task.defer(function() if c.Parent == m then botStopAll(m) botAnim(m, d.anims.equip) botAnim(m, d.anims.idle) end end)
			end
		end)
		m.ChildRemoved:Connect(function(c) if c:IsA("Tool") then botStopAll(m) end end)
	end
	for _, m in ipairs(bots:GetChildren()) do hook(m) end
	bots.ChildAdded:Connect(hook)
	bots.ChildRemoved:Connect(function(m) lastUse[m] = nil chargeStart[m] = nil swingCount[m] = nil botTracks[m] = nil end)
end)

-- v59: cooldowns start fresh each round; projectiles in flight end with the round
task.spawn(function()
	local rse = SSS:WaitForChild("RoundStateEvent", 30)
	if rse then rse.Event:Connect(function(s)
		if s == "RoundStart" or s == "Intermission" then
			ItemHandler.roundGen = (ItemHandler.roundGen or 0) + 1
			ItemHandler._launchSteer:roundChanged() -- v139: timed effects (sneezes, boba, waves, chutes, sponges) stop with the round
			table.clear(ItemHandler.bobas or {}) table.clear(ItemHandler.sponges or {}) table.clear(ItemHandler.chutes or {})
			-- v108: tell every screen the shots in flight are over too (a boomerang or fishing line could hang on otherwise)
			for id, pr in pairs(active) do pcall(function() fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "expire") end) end
			table.clear(lastUse) table.clear(chargeStart) table.clear(active) table.clear(smokes)
			-- v111: gravity wells, grapples and gusts end with the round too
			for _, w in ipairs(wells) do for _, bv in pairs(w.bvs) do pcall(function() bv:Destroy() end) end end
			table.clear(wells)
			for _, g in pairs(grapples) do pcall(function() g.bv:Destroy() end) end
			table.clear(grapples)
			table.clear(gustTok)
			table.clear(portals) -- v112 (their models go with the placed list)
			for _, l in pairs(lassos) do if l.bv then pcall(function() l.bv:Destroy() end) end end
			table.clear(lassos) table.clear(glues) -- v113
			for c in pairs(balloons) do pcall(balloonEnd, c, true) end -- v114
			table.clear(pogos) for c, r in pairs(rockets) do pcall(rocketEnd, c, r) end -- v116
			for _, b in ipairs(bees) do pcall(function() b.model:Destroy() end) end table.clear(bees) -- v117
			for _, b in ipairs(balls) do pcall(function() b.model:Destroy() end) end table.clear(balls) -- v120
			for _, pt in ipairs(potatoes) do pcall(function() pt.model:Destroy() end) end table.clear(potatoes)
			for c in pairs(ghosts) do pcall(ghostOff, c) end
			for c in pairs(ItemHandler.floaties) do pcall(floatyOff, c) end -- v122
			for c in pairs(ItemHandler.springs) do pcall(springEnd, c) end -- v126
			for _, g in ipairs(ItemHandler.caltrops) do for _, sp in ipairs(g.spikes) do pcall(function() sp.model:Destroy() end) end end table.clear(ItemHandler.caltrops) -- v123
			for c, b in pairs(ItemHandler.beacons) do pcall(function() b.model:Destroy() end) end table.clear(ItemHandler.beacons)
			for c in pairs(ItemHandler.umbrellas) do pcall(umbrellaEnd, c) end for c in pairs(ItemHandler.gums) do pcall(gumPop, c) end -- v121
			for _, d in ipairs(ItemHandler.domes) do pcall(function() d.model:Destroy() end) end table.clear(ItemHandler.domes) table.clear(ItemHandler.jets)
			for c, cp in pairs(carpets) do pcall(carpetEnd, c, cp) end for c, k in pairs(kites) do pcall(function() local o = k.root:FindFirstChild("SOPKite") if o then o:Destroy() end end) end table.clear(kites) -- v118
			for _, e in ipairs(placed) do if e.model.Parent then e.model:Destroy() end end
			table.clear(placed)
		end
	end) end
end)
Players.PlayerRemoving:Connect(function(p) lastUse[p.UserId] = nil chargeStart[p.UserId] = nil swingCount[p.UserId] = nil end)

-- ===================== [ItemOverhaul v362] Firework Rocket star burst + Rubber Ball ricochet =====================
-- STAR BURST: 5 arms of sparks around the rocket's flight direction. A direct hit gets the rocket's own small knock; then
-- everyone within burstRadius of the centre, or on an arm (along it, within armWidth of its line), is knocked out along
-- the arm. Never the owner (CombatUtil.inRadius leaves them out), never twice, blocked by a raised Shield.
function ItemHandler.starBurst(pr, pos, direct)
	local P = pr.def.proj
	local v = Ballistics.pathVel(P, pr.origin, pr.v0, pr.t or 0)
	local fwd = Vector3.new(v.X, 0, v.Z)
	if fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 0, -1) end
	fwd = fwd.Unit
	local arms = {}
	for i = 0, (P.arms or 5) - 1 do
		local a = (i / (P.arms or 5)) * math.pi * 2
		table.insert(arms, (CFrame.fromAxisAngle(Vector3.new(0, 1, 0), a)):VectorToWorldSpace(fwd))
	end
	local done = {}
	local hits = 0
	local function knockOne(e, dir, power, lift)
		if CombatUtil.isProtected(e.model) then
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, pr.knocker, nil) end
			fxEvent:FireAllClients("block", e.root.Position, e.model)
			return
		end
		if push(e.root, dir, power, lift, pr.knocker) then
			fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, power)
			hits += 1
			stats.hits += 1
		end
	end
	if direct and direct ~= pr.shooter and isFighter(direct) then
		local r = direct:FindFirstChild("HumanoidRootPart")
		if r then
			done[direct] = true
			knockOne({ model = direct, root = r }, fwd, P.knockMax or 18, P.lift or 0.35)
		end
	end
	local reach = (P.armLen or 8) + (P.armWidth or 1.7) + 1
	for _, e in ipairs(CombatUtil.inRadius(pos, pr.shooter, reach)) do
		if not done[e.model] and e.model ~= pr.shooter then
			local to = e.root.Position - pos
			local flatTo = Vector3.new(to.X, 0, to.Z)
			if math.abs(to.Y) <= (P.burstHeight or 6) then
				local dir = nil
				if flatTo.Magnitude <= (P.burstRadius or 2.4) then
					dir = flatTo.Magnitude > 0.3 and flatTo.Unit or fwd
				else
					for _, arm in ipairs(arms) do
						local along = flatTo:Dot(arm)
						if along > 0 and along <= (P.armLen or 8) and (flatTo - arm * along).Magnitude <= (P.armWidth or 1.7) then dir = arm break end
					end
				end
				if dir then
					done[e.model] = true
					knockOne(e, dir, P.armKnock or 22, P.armLift or 0.35)
				end
			end
		end
	end
	fxEvent:FireAllClients("starBurst", pr.def.id, pos, fwd, P.arms or 5, P.armLen or 8)
	return hits
end

-- RICOCHET: off the world it bounces like light off a mirror (keeping 80 % of its speed), up to 3 times; a floor bounce
-- stays low. The relaunch is a new shot with the bounce count carried along (the client draws each leg).
function ItemHandler.ballBounce(pr, pos, normal, surf)
	local P = pr.def.proj
	-- v732 (design CSV RubberBall: "bank shots amplify only once per unique surface bounce"): a physical bounce still
	-- relaunches and decays like before (3 max), but the POWER count only grows when the ball meets a surface part it has
	-- not touched yet. Bouncing twice off the same floor tile no longer stacks.
	pr.bounceAll = (pr.bounceAll or 0) + 1
	if pr.bounceAll > (P.bounces or 3) then
		fxEvent:FireAllClients("ballBounce", pos, pr.bounces or 0, true)
		return
	end
	local surfs = pr.surfs
	if not surfs then surfs = {} pr.surfs = surfs end
	if not surf or not surfs[surf] then
		if surf then surfs[surf] = true end
		pr.bounces = (pr.bounces or 0) + 1
	end
	local v = Ballistics.pathVel(P, pr.origin, pr.v0, pr.t or 0)
	if not v or v.Magnitude < 1 then return end
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
	local dir = (v - 2 * v:Dot(n) * n)
	if dir.Magnitude < 1e-3 then return end
	dir = dir.Unit
	if n.Y > 0.6 then dir = Vector3.new(dir.X, math.clamp(dir.Y, 0.03, 0.35), dir.Z).Unit end -- off the floor: a low hop, not straight up
	local speed = (P.speedMax or 85) * ((P.keep or 0.8) ^ pr.bounceAll)
	local span = math.max((P.speedMax or 85) - (P.speedMin or 0), 1e-3)
	local charge = math.clamp((speed - (P.speedMin or 0)) / span, 0, 1) ^ (1 / 0.85) -- Ballistics.speedFor inverted
	local np = ItemHandler._launch(pr.def, pr.shooter, pr.knocker, pr.ownerId, pos + n * ((P.radius or 0.6) + 0.15), dir, charge, 0)
	if np then np.bounces = pr.bounces np.bounceAll = pr.bounceAll np.surfs = surfs end
	fxEvent:FireAllClients("ballBounce", pos, pr.bounces or 0, false)
end

function ItemHandler.ballHit(pr, model, pos)
	local P = pr.def.proj
	local r = model and model:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local vel = Ballistics.pathVel(P, pr.origin, pr.v0, pr.t or 0)
	if CombatUtil.isProtected(model) then
		if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, pr.knocker, nil) end
		fxEvent:FireAllClients("block", r.Position, model)
		return
	end
	if panBlocks(model, r, vel) then return end
	local power = math.min(P.knockMax or 44, (P.knockMin or 26) + (P.perBounce or 6) * (pr.bounces or 0))
	if push(r, vel, power, P.lift or 0.4, pr.knocker) then
		fxEvent:FireAllClients("hit", pr.def.id, pos, model, pr.ownerId, power)
		stats.hits += 1
	end
	return power
end
-- ===================== [/ItemOverhaul v362] =====================

ItemHandler.stats = stats
ItemHandler.active = active
_G.SOPItemHandler = ItemHandler -- harness / live-smoke handle (read only)
````

## s0178-part-1

Path: `ServerScriptService/ItemHoldServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `99dd6d9a02033278443869ff9689169b8c9acb40c3ff9971fd0fc9fb879d5ee1`.

````lua
-- ItemHoldServer. Places the roster Tools on the avatar when they are equipped (a Tool whose parent is a character).
-- Held items get the Tool.Grip for the avatar's rig (R15 or R6); Rocket Dash is welded to the back and Stomp Boots to both feet.
-- Tools given to players and bots are CLONES of ServerStorage.Items, and a clone does not keep Lua event connections from its
-- template, so this one script watches every Tool that enters the Workspace (player characters and bot models alike).
local Workspace = game:GetService("Workspace")
local Tools = require(script.Parent:WaitForChild("Roster20Tools"))

local function isRoster(tool)
	return tool:GetAttribute("Roster20") == true
end

local function worn(tool)
	local p = tool.Parent
	return p ~= nil and p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") ~= nil
end

local hooked = setmetatable({}, { __mode = "k" })

local function hook(tool)
	if hooked[tool] or not isRoster(tool) then
		return
	end
	hooked[tool] = true
	if worn(tool) then
		task.defer(Tools.onEquipped, tool)
	end
	tool.AncestryChanged:Connect(function(_, parent)
		if parent and worn(tool) then
			task.defer(Tools.onEquipped, tool)
		else
			Tools.onUnequipped(tool)
		end
	end)
end

Workspace.DescendantAdded:Connect(function(d)
	if d.ClassName == "Tool" then
		hook(d)
	end
end)
for _, d in ipairs(Workspace:GetDescendants()) do
	if d.ClassName == "Tool" then
		hook(d)
	end
end
````

## s0179-part-1

Path: `ServerScriptService/ItemModelRecovery.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ae9eaedff958f27bfad595e301331aeb45a2ded535d339b6bcaf7c72c178a1f4`.

````lua
-- Preparation only. No new timer loop. At most one fetch per Intermission event.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Tools = require(SSS:WaitForChild("Roster20Tools"))
local IS = RS:WaitForChild("ItemSystem")
local Roster = require(IS:WaitForChild("ItemRoster20"))
local Assets = require(IS:WaitForChild("ItemAssets"))
local event = SSS:WaitForChild("RoundStateEvent", 10)
if not event then return end
local epoch, intermission, running, cursor = 0, false, false, 0
local nextPass = 0
local function emptyRound()
    for _, p in ipairs(Players:GetPlayers()) do
        if p:GetAttribute("InRound") == true then return false end
    end
    local bots = Workspace:FindFirstChild("Bots")
    if bots and #bots:GetChildren() > 0 then return false end
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") and child:GetAttribute("RoundActiveDummy") == true then return false end
    end
    return true
end
event.Event:Connect(function(state)
    if state ~= "Intermission" and state ~= "RoundStart" then return end
    epoch += 1
    intermission = state == "Intermission"
    if not intermission or running or os.clock() < nextPass then return end
    local mine = epoch
    running = true
    task.defer(function()
        local ok, err = pcall(function()
            -- Intermission is broadcast before resetToLobby clears player attributes.
            task.wait(1)
            local function safe() return mine == epoch and intermission and emptyRound() end
            if not safe() then return end
            local parent = SS:FindFirstChild("Items")
            if not parent then return end
            for _ = 1, #Roster.ITEMS do
                if not safe() then return end
                cursor = cursor % #Roster.ITEMS + 1
                local item = Roster.ITEMS[cursor]
                local spec = Assets.get(item.tool)
                local recovered, why = Tools.recoverOne(item, spec, parent, safe)
                -- These outcomes mean a fetch or build was attempted. End this event's pass.
                if recovered or why == "load-failed" or why == "no-mesh"
                    or why == "changed-during-load" or why == "build-failed" or why == "staging-refused" then
                    nextPass = os.clock() + 60
                    return
                end
            end
        end)
        running = false
        if not ok then warn("[ItemModelRecovery] preparation worker error: " .. tostring(err)) end
    end)
end)
````

## s0180-part-1

Path: `ServerScriptService/ItemModelsNov11.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e87450256f1671a211a9bf2ec4d4845016c1531628a4d0a5d1ee93cbd5934e37`.

````lua
-- ItemModelsNov11 (Tab, Nov 11 2026, SOP Test). Switch for the five Blender item models (Soap Bar, Hover Board, Decoy Duck,
-- Bridge Roll, Rolling Log; approved uploads). The place is saved with the NEW look in place:
--   each Tool in ServerStorage.Items holds Handle + one MeshPart "N11Mesh" (model + baked outline, texture), and
--   ReplicatedStorage.N9Meshes.soap / .board are the new soap (thrown) and board (ridden) meshes.
-- The OLD look (the exact old parts with their welds, and the old N9Meshes entries) is kept in ServerStorage.ItemModelsNov11_Old.
-- ReplicatedStorage.ItemModelsNov11 (BoolValue): true = new look; false = this script puts every old part back and takes the new
-- ones out (into ServerStorage.ItemModelsNov11_New), so the old look comes back exactly. Flipping it live affects items handed
-- out after the flip. The world Decoy Duck reads the same switch in PillarItems11DServer.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:WaitForChild("ItemModelsNov11", 10)
local OLD = SS:FindFirstChild("ItemModelsNov11_Old")
local Items = SS:FindFirstChild("Items")
if not (flag and OLD and Items) then warn("[ItemModelsNov11] switch, old-look store or Items missing; left as saved") return end
local NEW = SS:FindFirstChild("ItemModelsNov11_New")
if not NEW then NEW = Instance.new("Folder") NEW.Name = "ItemModelsNov11_New" NEW.Parent = SS end
local cur = true -- as saved
local function store(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f
end
-- N9Meshes keys (soap = the thrown soap, board = the ridden hover board) swap through their own stores
local function applyLib(on)
	local N9 = RS:FindFirstChild("N9Meshes")
	local o = OLD:FindFirstChild("_N9Meshes")
	if not (N9 and o) then return end
	local n = store(NEW, "_N9Meshes")
	for _, key in ipairs({ "soap", "board" }) do
		local want = on and n:FindFirstChild(key) or (not on and o:FindFirstChild(key))
		if want then
			local have = N9:FindFirstChild(key)
			if have then have.Parent = on and o or n end
			want.Parent = N9
		end
	end
end
local function set(on)
	on = on == true
	if on == cur then return end
	-- tools
	for _, rec in ipairs(OLD:GetChildren()) do
		if rec.Name ~= "_N9Meshes" then
			local tool = Items:FindFirstChild(rec.Name)
			local nf = store(NEW, rec.Name)
			if tool then
				if on then
					for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c.Name ~= "Handle" then c.Parent = rec end end
					for _, c in ipairs(nf:GetChildren()) do c.Parent = tool end
				else
					for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c.Name ~= "Handle" then c.Parent = nf end end
					for _, c in ipairs(rec:GetChildren()) do c.Parent = tool end
				end
			end
		end
	end
	applyLib(on)
	cur = on
	print("[ItemModelsNov11] item models " .. (on and "NEW (Nov 11 Blender)" or "OLD"))
end
set(flag.Value)
flag.Changed:Connect(function() set(flag.Value) end)
````

## s0181-part-1

Path: `ServerScriptService/ItemModelsNov12.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `82faaa060ca84ef0ad14615b08e0b2ab0c313c63b84d2819dd17c03c0fd940cd`.

````lua
-- ItemModelsNov12 (Tab, Nov 12 2026, overnight). Switch for the Nov 12 Blender item models (helpers ART-A / ART-B, approved uploads).
-- The place is saved with the NEW look: each remade Tool holds Handle + one MeshPart "N12Mesh"; its old visual parts (with their welds)
-- are kept in ServerStorage.ItemModelsNov12_Old/<tool name>.
-- ReplicatedStorage.ItemModelsNov12 (BoolValue): true = new look; false = the old parts go back and N12Mesh goes to
-- ServerStorage.ItemModelsNov12_New, so the old look comes back exactly. Looks only (Handle, grip and attributes never change).
-- Covers the Tools in ServerStorage.Items AND ServerStorage.ShelvedItems_Nov12 (so a shelved item flips too).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:WaitForChild("ItemModelsNov12", 10)
local OLD = SS:FindFirstChild("ItemModelsNov12_Old")
if not (flag and OLD) then return end
local NEW = SS:FindFirstChild("ItemModelsNov12_New")
if not NEW then NEW = Instance.new("Folder") NEW.Name = "ItemModelsNov12_New" NEW.Parent = SS end
local function toolNamed(n)
	for _, fname in ipairs({ "Items", "ShelvedItems_Nov12", "ShelvedItems_Nov9" }) do
		local f = SS:FindFirstChild(fname)
		local t = f and f:FindFirstChild(n)
		if t and t:IsA("Tool") then return t end
	end
	return nil
end
local function store(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new("Folder") f.Name = name f.Parent = parent end
	return f
end
-- the REAL Handle (Leaf Blower also has a visual part named "Handle"): the one the ModelWelds use as Part0 / the invisible one
local function realHandle(tool)
	local hs = {}
	for _, c in ipairs(tool:GetChildren()) do if c.Name == "Handle" and c:IsA("BasePart") then table.insert(hs, c) end end
	if #hs <= 1 then return hs[1] end
	for _, h in ipairs(hs) do if h.Transparency >= 1 then return h end end
	return tool:FindFirstChild("Handle")
end
local cur = true
local function set(on)
	on = on == true
	if on == cur then return end
	for _, rec in ipairs(OLD:GetChildren()) do
		local tool = toolNamed(rec.Name)
		local nf = store(NEW, rec.Name)
		if tool then
			local real = realHandle(tool)
			if on then
				for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c ~= real then c.Parent = rec end end
				for _, c in ipairs(nf:GetChildren()) do c.Parent = tool end
			else
				for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c ~= real then c.Parent = nf end end
				for _, c in ipairs(rec:GetChildren()) do c.Parent = tool end
			end
		end
	end
	cur = on
	print("[ItemModelsNov12] item models " .. (on and "NEW (Nov 12 Blender)" or "OLD"))
end
set(flag.Value)
flag.Changed:Connect(function() set(flag.Value) end)
````

## s0182-part-1

Path: `ServerScriptService/ItemPace5s.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e9d22da6e68d09119050e3066336f8f93e086905242e0daee25e25cb1bcf73e3`.

````lua
-- ItemPace5s (Tab, Nov 8 2026, overnight job B). the owner, 12:32 AM Nov 8: "I think items every 5 seconds is a good addition
-- we gotta make". RoundSystem (locked, untouched) gives every fighter an item every 10 s and tells each player when the next
-- one lands (player attribute SOPNextItemAt). This script adds ONE extra give halfway, 5 s before each of RoundSystem's
-- gives, so there is an item every 5 s, for players and bots. It is the same give as RoundSystem's own: the same uniform
-- pick from ServerStorage.Items (no new odds), the same 6-item cap (ItemCap: a full fighter is skipped, "Backpack full"
-- toast), the same "You got an item!" event. While it waits it points SOPNextItemAt at its own give, so the hotbar's
-- "NEXT ITEM" pill counts 5 s, then hands RoundSystem's deadline back.
-- This used to live inside ClosingPillars (CONFIG.EXTRA_ITEMS, off since Nov 4) and only ran while the pillars were closing
-- in; here it runs every round, whatever the closing toggle says. ClosingPillars' copy stays off so nobody gets two.
-- Nothing during Chronos' time stop; nothing for a fighter in the water or dead; nothing outside a round.
-- ROLLBACK: delete this script (items go back to every 10 s).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local EARLY = 5 -- seconds before RoundSystem's 10 s give (= an item every 5 s)

-- Batch 28 (comeback items — Mario Kart rubber-band, batch8 4g): a fighter with 0 KOs 30 s into
-- the round is trailing, so their 5 s bonus drop is weighted toward the hard knockers half the
-- time instead of a uniform pick. The moment they score a KO the boost stops (the dead zone:
-- it never pays a leader). RoundSystem's own 10 s give stays uniform (locked script, untouched);
-- bots keep the uniform pick. No coins, XP, roll odds, prices or gamepasses touched.
local COMEBACK_AFTER = 30 -- seconds into the round before a 0-KO fighter counts as trailing
local COMEBACK_CHANCE = 0.5 -- a trailing fighter's bonus drop is a comeback pick this often
-- KNOCK-role items with card power >= 34 (ItemRoster20): Stomp Boots 50, Punch Glove 46,
-- Bonk Hammer 40, Boom Blaster 40, Thunder Staff 34 (range 38 + 0.55 s stun, the KO-securer).
-- Fake Item Box (trap, 36) and Rocket Dash (mobility, lab power 36) are not direct knockers.
local COMEBACK_SLUGS = { stomp_boots = true, punch_glove_gun = true, bonk_hammer = true, boom_blaster = true, thunder_staff = true }

local roundEvent = RS:FindFirstChild("RoundUIEvent") or RS:WaitForChild("RoundUIEvent", 10)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)

local itemPool = {}
local ItemsFolder = SS:FindFirstChild("Items")
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end
-- Batch 35 (no-repeat item gives — research §3.2, the #1 genre complaint in both
-- Pillars games: "repeated grappler drops" / "only building materials or heals"):
-- never hand a fighter an item they already hold, and never the same item twice
-- in a row. Filter on the pick, not a new system. No coins, XP, roll odds,
-- prices or gamepasses touched. RoundSystem's own 10 s give is a locked script
-- and stays uniform; this covers the 5 s bonus give (half of all gives).
local lastGiven = setmetatable({}, { __mode = "k" }) -- [model] = last picked item name
local function giveRandomItemToModel(model, comeback)
	if not model then return end
	local itemNames = {}
	-- ItemGate (v1162): only the AI-model items (EnabledItems) may be given. Read the live pool, the cache above can be stale.
	do
		local okG, G = pcall(function() return require(SSS:WaitForChild("ItemGate", 5)) end)
		if okG and type(G) == "table" and G.livePool then
			local live = G.livePool()
			if next(live) ~= nil then itemPool = live end
		end
	end
	for name in pairs(itemPool) do table.insert(itemNames, name) end
	if #itemNames == 0 then return end
	-- Batch 35: no-repeat — drop anything this model already holds (equipped
	-- Tool + Backpack for players, bot backpack for bots) and the last item
	-- this script gave them. Empty list = fall back to the full pool, so a
	-- give can never fail because of the filter (cap is 6 of 15, so the
	-- filtered list is normally 9+ names).
	local held = {}
	local equipped = model:FindFirstChildOfClass("Tool")
	if equipped then held[equipped.Name] = true end
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		local bp = owner:FindFirstChildOfClass("Backpack")
		if bp then
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then held[t.Name] = true end
			end
		end
	elseif BB then
		local bp = BB.get(model) -- no create: read-only, never spawns a backpack
		if bp then
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then held[t.Name] = true end
			end
		end
	end
	local fresh = {}
	for _, name in ipairs(itemNames) do
		if not held[name] and name ~= lastGiven[model] then table.insert(fresh, name) end
	end
	local pool = (#fresh > 0) and fresh or itemNames
	local picked = pool[math.random(1, #pool)]
	if comeback then
		-- Batch 28: trailing fighter — half the time pick from the hard knockers (matched by
		-- the R20Slug attribute Roster20Tools stamps on every built Tool; the Starter Sword
		-- has none, so it can never be a comeback pick). Empty list = uniform, as before.
		-- Batch 35: the comeback pick draws from the no-repeat pool, never a held item.
		local strong = {}
		for _, name in ipairs(pool) do
			local t = itemPool[name]
			if t and COMEBACK_SLUGS[t:GetAttribute("R20Slug")] then table.insert(strong, name) end
		end
		if #strong > 0 and math.random() < COMEBACK_CHANCE then
			picked = strong[math.random(1, #strong)]
		end
	end
	lastGiven[model] = picked
	local itemTemplate = itemPool[picked]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		local bp = BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
end
local function giveRandomItem(player)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
	-- Batch 28: trailing = 0 KOs this round and 30+ s into the round. The boost ends on the
	-- first KO (roundKOs below) and never applies without the KO feed connected (koHooked).
	local comeback = false
	if koHooked and live and roundStartedAt and (roundKOs[player] or 0) == 0 then
		comeback = (Workspace:GetServerTimeNow() - roundStartedAt) >= COMEBACK_AFTER
	end
	giveRandomItemToModel(player.Character, comeback)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end
local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end
local function aliveBody(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local wc = arena and arena:FindFirstChild("WaterController")
	local kp = wc and wc:FindFirstChild("KillPlane")
	if kp and kp:IsA("BasePart") and root.Position.Y < kp.Position.Y then return false end
	return true
end

-- the round is live from RoundStart until intermission (or until RoundSystem clears the water meter)
local live = false
local roundKOs = setmetatable({}, { __mode = "k" }) -- Batch 28: [player] = KOs this round, reset on RoundStart
local roundStartedAt = nil -- Batch 28: server time the current round started (nil outside a round)
local koHooked = false -- Batch 28: only weight drops once the KO feed is actually connected (fail-safe: no hook = uniform, as before)
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then live = true roundStartedAt = Workspace:GetServerTimeNow() roundKOs = setmetatable({}, { __mode = "k" }) elseif state == "Intermission" then live = false roundStartedAt = nil end
	end)
end
-- Batch 28: count round KOs off the same PlayerEliminated feed CoinHandler already uses
-- (RoundSystem fires it on every elimination: (victimPlayer, knocker) for players,
-- (nil, knocker, botModel) for bots — the knocker is the 2nd arg in both cases).
local pe = nil
pcall(function() pe = SSS:FindFirstChild("PlayerEliminated") or SSS:WaitForChild("PlayerEliminated", 5) end)
if pe then
	local ok = pcall(function()
		pe.Event:Connect(function(targetPlayer, knocker)
			if typeof(knocker) == "Instance" and knocker:IsA("Player") and knocker ~= targetPlayer then
				roundKOs[knocker] = (roundKOs[knocker] or 0) + 1
			end
		end)
	end)
	koHooked = ok
end
Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	if Workspace:GetAttribute("SOPWaterPct") == nil and live then live = false end
end)

local NEXT = "SOPNextItemAt"
local mine = setmetatable({}, { __mode = "k" })    -- [player] = the value we wrote ourselves
local pending = setmetatable({}, { __mode = "k" }) -- [player] = RoundSystem's deadline we scheduled an extra give for
local botCycles = {}
local function onNext(p)
	local v = p:GetAttribute(NEXT)
	if v ~= nil and mine[p] == v then return end
	mine[p] = nil
	pending[p] = nil
	if type(v) ~= "number" or not live then return end
	local now = Workspace:GetServerTimeNow()
	local at = v - EARLY
	if at - now < 1 then return end
	pending[p] = v
	mine[p] = at
	p:SetAttribute(NEXT, at)
	task.delay(at - now, function()
		if pending[p] ~= v or not live or not p.Parent then return end
		if p:GetAttribute("InRound") and not frozen() and aliveBody(p.Character) then pcall(giveRandomItem, p) end
		if pending[p] == v and p:GetAttribute(NEXT) == at then mine[p] = v p:SetAttribute(NEXT, v) end
	end)
	-- bots: once per RoundSystem cycle, the same extra give
	local key = math.floor(v * 2 + 0.5)
	if not botCycles[key] then
		botCycles[key] = true
		task.delay(at - now, function()
			botCycles[key] = nil
			if not live or frozen() then return end
			local bots = Workspace:FindFirstChild("Bots")
			if not bots then return end
			for _, b in ipairs(bots:GetChildren()) do
				if b:IsA("Model") and b:GetAttribute("IsBot") and aliveBody(b) and not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
					pcall(giveRandomItemToModel, b)
				end
			end
		end)
	end
end
local function hookPlayer(p)
	p:GetAttributeChangedSignal(NEXT):Connect(function() onNext(p) end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
````

## s0183-part-1

Path: `ServerScriptService/ItemPhase1Boot.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a10aa2a560dd97836cfb91f080ebc454a9f2a8d3356d4a2b0a2c1eae6dbc9ce0`.

````lua
-- ItemPhase1Boot. Creates the three switches (default ON, only if missing), builds the 20 roster
-- tools (procedural, until mesh ids are pasted), and shelves everything else into
-- ServerStorage.ShelvedItems_Phase1. Old tools are moved, not destroyed, except Snap Trap and
-- Ice Wall: those names are rebuilt so the live tool is the new model.
-- Flip ItemRoster24 off and the previous pool returns; the 20 park on the shelf (attribute Roster20).
-- Flip ItemEconomy off for the old cap-6 / force-equip / uniform drip (ItemPace5s resumes).
-- Flip ItemPhase1Tune off BEFORE a server start to keep the old Shockwave / Whale / Boomerang numbers.
-- Centre loot is not retargeted: it still clones a uniform Tool from ServerStorage.Items (the 20).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1"))
local Assets = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemAssets"))
local Tools = require(script.Parent:WaitForChild("Roster20Tools"))

local function ensureSwitch(name)
	local sw = RS:FindFirstChild(name)
	if sw and sw:IsA("BoolValue") then return sw end
	if sw then return sw end
	sw = Instance.new("BoolValue")
	sw.Name = name
	sw.Value = true
	sw.Parent = RS
	return sw
end

local rosterSw = ensureSwitch("ItemRoster24")
local economySw = ensureSwitch("ItemEconomy")
ensureSwitch("ItemPhase1Tune")

local function folder(name)
	local f = SS:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = SS
	end
	return f
end

local function snapshot()
	local items = folder("Items")
	local shelf = folder("ShelvedItems_Phase1")
	local tools = {}
	for _, t in ipairs(items:GetChildren()) do
		if t:IsA("Tool") then
			tools[#tools + 1] = {
				name = t.Name,
				starter = t:GetAttribute("SOPStarter") == true,
				shelved = false,
				phase1 = t:GetAttribute("Phase1Shelved") == true,
				roster20 = t:GetAttribute("Roster20") == true,
				inst = t,
			}
		end
	end
	for _, t in ipairs(shelf:GetChildren()) do
		if t:IsA("Tool") then
			tools[#tools + 1] = {
				name = t.Name,
				starter = t:GetAttribute("SOPStarter") == true,
				shelved = true,
				phase1 = t:GetAttribute("Phase1Shelved") == true,
				roster20 = t:GetAttribute("Roster20") == true,
				inst = t,
			}
		end
	end
	return items, shelf, tools
end

local function applyShelf()
	local items, shelf, tools = snapshot()
	local moves = Phase1.planShelfMoves(tools, rosterSw.Value == true)
	local byName = {}
	for _, t in ipairs(tools) do
		byName[t.name] = t
	end
	for _, move in ipairs(moves) do
		local t = byName[move.name]
		if t and t.inst and t.inst.Parent then
			if move.to == "shelf" then
				t.inst:SetAttribute("Phase1Shelved", true)
				t.inst.Parent = shelf
			elseif move.to == "items" then
				t.inst.Parent = items
			end
		end
	end
	local live = 0
	for _, t in ipairs(items:GetChildren()) do
		if t:IsA("Tool") then live += 1 end
	end
	print("[ItemPhase1] roster " .. tostring(rosterSw.Value) .. ", economy " .. tostring(economySw.Value) .. ", " .. live .. " tools in Items")
end

local function buildRoster()
	local items = folder("Items")
	pcall(function()
		Tools.preload(Assets)
	end)
	local built, errs = Tools.ensure(Phase1.Roster20, Assets, items)
	if errs and #errs > 0 then
		warn("[ItemPhase1] tool build: " .. table.concat(errs, "; "))
	end
	print("[ItemPhase1] roster tools ready (" .. tostring(built and #built or 0) .. " rebuilt)")
end

buildRoster()
applyShelf()
rosterSw.Changed:Connect(applyShelf)

local itemsFolder = folder("Items")
itemsFolder.ChildAdded:Connect(function(child)
	if rosterSw.Value ~= true then return end
	if not child:IsA("Tool") then return end
	if child:GetAttribute("SOPStarter") == true then return end
	if Phase1.inRoster(child.Name) then return end
	task.defer(function()
		if child.Parent ~= itemsFolder then return end
		child:SetAttribute("Phase1Shelved", true)
		child.Parent = folder("ShelvedItems_Phase1")
	end)
end)
````

## s0184-part-1

Path: `ServerScriptService/ItemShelfNov12.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `149b0a2b0bd5e5472b238e611918a74808f10790077fce155ff50f0e030d1f02`.

````lua
-- ItemShelfNov12 (Tab, Nov 12 2026, overnight lead). the owner 10:04 PM Nov 11: "delete or scrape all the items that aren't the ones we did";
-- his keep list (8:40 AM Nov 11): soap bar, swap, decoy duck, shockwave orb, leaf blower, all of the big moments, rolling log, bridge roll,
-- grapple plunger, boomerang (+ Hover Board, remade that morning, and the OG Shield back from the Nov 9 shelf).
-- The place is SAVED with the small pool: every other Tool sits in ServerStorage.ShelvedItems_Nov12 (marked Nov12Shelved), nothing deleted.
-- SWITCH ReplicatedStorage.ItemShelfNov12 (BoolValue): true = keep list only (as saved). false = every shelved Tool goes back into
-- ServerStorage.Items and the Shield back onto ServerStorage.ShelvedItems_Nov9 (the v1077 pool). Gives already in hands stay;
-- the next weighted give (SOPItemRehaulSwitch) draws from the new pool. The Index follows on its own (SOPLiveItemsIndex).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local sw = RS:WaitForChild("ItemShelfNov12", 30)
local Items = SS:FindFirstChild("Items")
local shelf = SS:FindFirstChild("ShelvedItems_Nov12")
local n9 = SS:FindFirstChild("ShelvedItems_Nov9")
if not (sw and sw:IsA("BoolValue") and Items and shelf and n9) then warn("[ItemShelfNov12] switch or folders missing; left as saved") return end
local cur = true
local function set(on)
	on = on == true
	if on == cur then return end
	if on then
		for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("Nov12Shelved") then t.Parent = shelf end end
		local sh = n9:FindFirstChild("Shield")
		if sh and sh:GetAttribute("Nov12FromShelf9") then sh.Parent = Items end
	else
		for _, t in ipairs(shelf:GetChildren()) do if t:IsA("Tool") then t.Parent = Items end end
		for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("Nov12FromShelf9") then t.Parent = n9 end end
	end
	cur = on
	local n = 0 for _, t in ipairs(Items:GetChildren()) do if t:IsA("Tool") then n += 1 end end
	print("[ItemShelfNov12] " .. (on and "keep list" or "full v1077 pool") .. ", " .. n .. " items")
end
set(sw.Value)
sw.Changed:Connect(function() set(sw.Value) end)
````

## s0185-part-1

Path: `ServerScriptService/ItemsV2Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `1f8e412d5673c40f59a336d8d1b27ae9b43ad7b4a63194f2b0d10bf57c67b117`.

````lua
-- ItemsV2Server (ServerScriptService Script) — Tab, lane C2, Oct 14 2026. The 14-item rebuild (night/ITEMS-REBUILD.md).
-- The v229 ItemHandler stays the ENGINE (its push / hit detection / cooldown / kill-credit code is unchanged and runs
-- every item from ItemDefs). This script adds what the roster needs on top:
--   * GIVING (rule from ITEMS-REBUILD "grant pacing"): one item every 10 s (RoundSystem's existing ITEM_INTERVAL = 10),
--     at most 6 held (ItemCap.MAX = 6, the starter Sword not counted), WEIGHTED by rarity (Common 10, Rare 6, Epic 3).
--     A duplicate tops the one you hold back up ("+REFILL") instead of a second Tool. Everyone gets the SWORD at GO!.
--     RoundSystem calls _G.SOPItemsV2.givePlayer / giveToModel (2-line patch, see INSTALL.md); without it RoundSystem
--     still hands out the 14 tools uniformly and this script still does the cap, the refill and the receive card.
--   * the RECEIVE CARD event (client draws it) and the USED-UP moment (a used-up item breaks in the hand, with a toast,
--     before the Tool goes; nothing just vanishes)
--   * the meter items' in-use effects: PHOENIX FEATHER (glide + flaps, fuel), GUST FAN (cone of wind, fuel). The meter
--     itself (and the Shield) is ServerScriptService.MeterItemServer.
--   * BOTS: ItemHandler hands every v2 item a bot uses to ItemHandler.v2Perform (patch), answered here: Shield = raise
--     for 1.5-2.5 s, Gust Fan = blow at the target 1-1.6 s, Phoenix Feather = BotAI's knock-recovery call: flap back
--     toward the pillar and glide.
-- AOE never hits its owner (CombatUtil.inRadius excludes the user). Every push goes through ItemHandler.push, so
-- protection, kill credit (KnockTag, last hitter) and the Tank's 35 % are exactly the game's.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)

local ItemsV2 = { rng = Random.new() }
ItemsV2.skipHand = setmetatable({}, { __mode = "k" }) -- v254: our own grants, already placed by the empty-hand rule

local ev = RS:FindFirstChild("ItemsV2Event")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "ItemsV2Event"
	ev.Parent = RS
end
ItemsV2.event = ev

local function IH() return _G.SOPItemHandler end
local function meterApi() return _G.SOPMeterItem end
local function fxRemote()
	local r = RS:FindFirstChild("ItemRemotes")
	return r and r:FindFirstChild("ItemFX")
end
local function fxAll(...) local f = fxRemote() if f then f:FireAllClients(...) end end
local function now() return os.clock() end

-- ===================== GIVING =====================
local function templates()
	return SS:FindFirstChild("Items")
end
local function templateFor(id)
	local f = templates()
	if not f then return nil end
	for _, t in ipairs(f:GetChildren()) do
		if t:IsA("Tool") and t:GetAttribute("ItemId") == id then return t end
	end
	local d = Defs.Items[id]
	local t = d and f:FindFirstChild(d.tool)
	return (t and t:IsA("Tool")) and t or nil
end

-- the weighted pool: every roster item that isn't the starter, with a template present
function ItemsV2.pool()
	local list, total = {}, 0
	for _, id in ipairs(Defs.Order or {}) do
		local d = Defs.Items[id]
		local w = d and not d.starter and d.ui and Defs.RarityWeight[d.ui.rarity]
		if w and w > 0 and templateFor(id) then
			table.insert(list, { id = id, w = w })
			total += w
		end
	end
	return list, total
end
function ItemsV2.pick(rng)
	local list, total = ItemsV2.pool()
	if total <= 0 then return nil end
	local x = (rng or ItemsV2.rng):NextNumber() * total
	for _, e in ipairs(list) do
		x -= e.w
		if x < 0 then return e.id end
	end
	return list[#list].id
end

local function containersOf(model)
	local out = { model }
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp then table.insert(out, bp) end
	elseif BB and model:GetAttribute("IsBot") then
		local bp = BB.get(model, false)
		if bp then table.insert(out, bp) end
	end
	return out
end
function ItemsV2.held(model, id)
	for _, c in ipairs(containersOf(model)) do
		for _, t in ipairs(c:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ItemId") == id and not t:GetAttribute("UsedUp") then return t end
		end
	end
	return nil
end

-- top a held item back up: charges to full, meter to 100 %
function ItemsV2.refill(tool)
	local id = tool:GetAttribute("ItemId")
	local d = Defs.Items[id]
	if not d then return end
	if (d.uses or 0) > 0 then
		tool:SetAttribute("Uses", tool:GetAttribute("MaxUses") or d.uses)
	end
	if d.kind == "meter" and meterApi() then meterApi().refill(tool) end
end

local function prepTool(t, id)
	local d = Defs.Items[id]
	t:SetAttribute("ItemId", id)
	if d and (d.uses or 0) > 0 and t:GetAttribute("Uses") == nil then -- (a partly used tool that was dropped keeps its count)
		t:SetAttribute("Uses", d.uses)
		t:SetAttribute("MaxUses", d.uses)
	end
	if d and d.starter then
		t:SetAttribute("SOPStarter", true)
		t.CanBeDropped = false
	end
	t:SetAttribute("SOPGivenV2", true) -- (the duplicate watcher leaves our own grants alone)
end

local function card(player, id, refill)
	if player then ev:FireClient(player, "card", id, refill == true) end
end

-- give `id` to a fighter (player character or bot model). Returns "given" | "refill" | "full" | nil
function ItemsV2.giveId(model, id)
	if not model or not Defs.Items[id] then return nil end
	local plr = Players:GetPlayerFromCharacter(model)
	local have = ItemsV2.held(model, id)
	if have then
		ItemsV2.refill(have)
		card(plr, id, true)
		return "refill"
	end
	local d = Defs.Items[id]
	if not d.starter and ItemCap then
		local full = plr and ItemCap.isFull(plr) or (not plr and ItemCap.isModelFull and ItemCap.isModelFull(model))
		if full then
			if plr and ItemCap.toast then ItemCap.toast(plr) end
			return "full"
		end
	end
	local tpl = templateFor(id)
	if not tpl then return nil end
	local clone = tpl:Clone()
	prepTool(clone, id)
	if model:GetAttribute("IsBot") then
		local bp = BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() return nil end
	else
		-- v254 (the owner 5:21 PM Oct 14): a new item goes into your hand ONLY if your hand is empty; if you're already
		-- holding something it waits in the backpack / hotbar (the starter Sword always goes to the backpack)
		local bp = plr and plr:FindFirstChildOfClass("Backpack")
		local holding = model:FindFirstChildOfClass("Tool") ~= nil
		if bp and (d.starter or holding) then
			ItemsV2.skipHand[clone] = true
			clone.Parent = bp
		else
			ItemsV2.skipHand[clone] = true
			clone.Parent = model
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum:EquipTool(clone) end) end
		end
	end
	card(plr, id, false)
	return "given"
end

function ItemsV2.giveToModel(model)
	if not model then return nil end
	local id = ItemsV2.pick()
	if not id then return nil end
	return ItemsV2.giveId(model, id), id
end
function ItemsV2.givePlayer(player)
	local char = player and player.Character
	if not char then return nil end
	return ItemsV2.giveToModel(char)
end

-- the GO! grant (players: RoundFrozen cleared while InRound; bots: Frozen cleared). Up to v366 a fixed starter (Sword, then
-- the Spring Glove); v367 none; v368 (the owner 7:56 AM Oct 20: "they should spawn with a random item and the 10 seconds thing"):
-- with no starter defined, everyone gets ONE random item at GO, then the item every 10 s as before. v369: players already
-- have theirs from RoundSystem (given when placed), so this tops up only fighters holding nothing (bots), same odds.
local function starterId()
	for id, d in pairs(Defs.Items) do if d.starter then return id end end
	return nil
end
local goGiven = setmetatable({}, { __mode = "k" }) -- v368: fighter -> when its GO item was given (once per GO)
function ItemsV2.giveStarter(model)
	if not model then return nil end
	local sid = starterId()
	if sid then
		if ItemsV2.held(model, sid) then return nil end
		return ItemsV2.giveId(model, sid)
	end
	-- v368: no fixed starter -> one random item, once per GO (a second unfreeze within 30 s gives nothing).
	-- v369: RoundSystem already gives every PLAYER one random item when placed (countdown), so only a fighter holding
	-- no round item at GO gets one here (the bots); picked like RoundSystem's (every item equally likely).
	local last = goGiven[model]
	if last and now() - last < 30 then return nil end
	for _, id in ipairs(Defs.Order or {}) do if ItemsV2.held(model, id) then return nil end end
	local list = ItemsV2.pool()
	if #list == 0 then return nil end
	goGiven[model] = now()
	local id = list[ItemsV2.rng:NextInteger(1, #list)].id
	return ItemsV2.giveId(model, id), id
end
local function hookPlayerStarter(plr)
	plr:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if plr:GetAttribute("RoundFrozen") or not plr:GetAttribute("InRound") then return end
		task.defer(function() if plr.Character then ItemsV2.giveStarter(plr.Character) end end)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayerStarter(p) end
Players.PlayerAdded:Connect(hookPlayerStarter)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hookBot(m)
		if not m:IsA("Model") then return end
		m:GetAttributeChangedSignal("Frozen"):Connect(function()
			if not m:GetAttribute("Frozen") and m.Parent == bots then task.defer(ItemsV2.giveStarter, m) end
		end)
	end
	for _, m in ipairs(bots:GetChildren()) do hookBot(m) end
	bots.ChildAdded:Connect(hookBot)
end)

-- ===================== USED-UP + DUPLICATES + CARD for tools from elsewhere =====================
local watched = setmetatable({}, { __mode = "k" })
local function holderOf(tool)
	local p = tool.Parent
	if not p then return nil, nil end
	if p:IsA("Backpack") then local plr = p.Parent return plr and plr:IsA("Player") and plr.Character or nil, plr end
	if p:IsA("Model") then return p, Players:GetPlayerFromCharacter(p) end
	return nil, nil
end
function ItemsV2.usedUp(tool, why)
	if tool:GetAttribute("SOPBroke") then return end
	tool:SetAttribute("SOPBroke", true)
	local id = tool:GetAttribute("ItemId")
	local model, plr = holderOf(tool)
	local h = tool:FindFirstChild("Handle")
	local pos = (h and h:IsA("BasePart")) and h.Position or (model and model:FindFirstChild("HumanoidRootPart") and model.HumanoidRootPart.Position) or Vector3.zero
	ev:FireAllClients("usedUp", id, model, pos, why)
end
local function watchTool(tool)
	if watched[tool] or not tool:IsA("Tool") then return end
	local id = tool:GetAttribute("ItemId")
	local d = id and Defs.Items[id]
	if not d then return end
	watched[tool] = true
	tool:GetAttributeChangedSignal("UsedUp"):Connect(function()
		if tool:GetAttribute("UsedUp") then ItemsV2.usedUp(tool, "uses") end
	end)
	if d.hidePart then -- the Hookshot's claw flies off the gun: its prongs hide and come back with the claw base
		local base = tool:FindFirstChild(d.hidePart, true)
		if base and base:IsA("BasePart") then
			local pre = d.hidePart:match("^(.-)_[^_]+_%x+$") or ""
			base:GetPropertyChangedSignal("Transparency"):Connect(function()
				for _, p in ipairs(tool:GetDescendants()) do
					if p:IsA("BasePart") and p ~= base and p.Name:find("_prong", 1, true) and p.Name:sub(1, #pre) == pre then p.Transparency = base.Transparency end
				end
			end)
		end
	end
	if d.kind == "meter" then
		local last = tool:GetAttribute("MeterState")
		tool:GetAttributeChangedSignal("MeterState"):Connect(function()
			local st = tool:GetAttribute("MeterState")
			if st == last then return end
			last = st
			ItemsV2.onMeterState(tool, d, st)
		end)
	end
end
ItemsV2.watchTool = watchTool
local function onToolArrived(container, tool)
	if not tool:IsA("Tool") then return end
	local id = tool:GetAttribute("ItemId")
	if not id or not Defs.Items[id] then return end
	watchTool(tool)
	if tool:GetAttribute("SOPGivenV2") then return end
	-- a tool from somewhere else (RoundSystem's own grant without the patch, the centre loot...): same rules
	tool:SetAttribute("SOPGivenV2", true)
	local model, plr = holderOf(tool)
	if not model then return end
	for _, c in ipairs(containersOf(model)) do
		for _, other in ipairs(c:GetChildren()) do
			if other ~= tool and other:IsA("Tool") and other:GetAttribute("ItemId") == id and not other:GetAttribute("UsedUp") then
				ItemsV2.refill(other)
				card(plr, id, true)
				task.defer(function() tool:Destroy() end)
				return
			end
		end
	end
	prepTool(tool, id)
	card(plr, id, false)
end
-- ===================== v254: A NEW ITEM NEVER STEALS YOUR HAND =====================
-- RoundSystem (untouched) hands out the timed items by parenting the new Tool straight into the character and equipping
-- it, which swapped whatever you were holding. Rule (the owner): if your hand was EMPTY the new item is equipped; if you were
-- already holding a tool, the new one goes to your backpack / hotbar and you keep holding yours.
-- How: every tool we have seen in a player's backpack/character is "known"; the tool in hand is remembered per character.
-- A tool that lands in the character without ever having been in the backpack is a grant (equipping from the hotbar
-- always comes from the backpack). If something else was in hand at that moment, the grant is moved to the backpack and
-- the previous tool re-equipped, on the next resumption point (after the giver's own EquipTool call).
local known = setmetatable({}, { __mode = "k" })
local inHand = setmetatable({}, { __mode = "k" }) -- [character] = Tool last seen in it
ItemsV2.inHand = inHand
local function stillOwned(tool, char, plr)
	if not tool or not tool.Parent or tool:GetAttribute("UsedUp") or tool:GetAttribute("SOPBroke") then return false end
	local bp = plr:FindFirstChildOfClass("Backpack")
	return tool.Parent == char or (bp ~= nil and tool.Parent == bp)
end
local ItemsFolder = SS:FindFirstChild("Items")
local function isRoundItem(tool) -- a round item (v2 ItemId, or one of RoundSystem's ServerStorage.Items tools)
	if tool:GetAttribute("ItemId") ~= nil then return true end
	return ItemsFolder ~= nil and ItemsFolder:FindFirstChild(tool.Name) ~= nil
end
local function onHandAdded(char, tool)
	if not tool:IsA("Tool") then return end
	local plr = Players:GetPlayerFromCharacter(char)
	local prev = inHand[char]
	local fresh = not known[tool] and not ItemsV2.skipHand[tool] and isRoundItem(tool)
	known[tool] = true
	inHand[char] = tool
	if not fresh or not plr or not prev or prev == tool or not stillOwned(prev, char, plr) then return end
	task.defer(function()
		local bp = plr:FindFirstChildOfClass("Backpack")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not bp or not hum or not stillOwned(prev, char, plr) or prev.Parent == char then return end
		if tool.Parent == char then tool.Parent = bp end -- (a duplicate already became a "+REFILL" and is gone)
		if not char:FindFirstChildOfClass("Tool") then pcall(function() hum:EquipTool(prev) end) end
		inHand[char] = prev
		ItemsV2.handKept = (ItemsV2.handKept or 0) + 1
	end)
end
local function onHandRemoved(char, tool)
	if inHand[char] == tool then inHand[char] = nil end
end
local function hookHand(char)
	if not char or not char:IsA("Model") then return end
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") then known[t] = true inHand[char] = t end end
	char.ChildAdded:Connect(function(t) onHandAdded(char, t) end)
	char.ChildRemoved:Connect(function(t) if t:IsA("Tool") then onHandRemoved(char, t) end end)
end
local function hookKnown(bp)
	if not bp then return end
	for _, t in ipairs(bp:GetChildren()) do known[t] = true end
	bp.ChildAdded:Connect(function(t) known[t] = true end)
end

local function hookContainer(c)
	if not c then return end
	for _, t in ipairs(c:GetChildren()) do onToolArrived(c, t) end
	c.ChildAdded:Connect(function(t) onToolArrived(c, t) end)
end
local function hookPlayer(plr)
	hookContainer(plr:FindFirstChildOfClass("Backpack"))
	hookKnown(plr:FindFirstChildOfClass("Backpack")) -- v254
	plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hookContainer(c) hookKnown(c) end end)
	if plr.Character then hookContainer(plr.Character) hookHand(plr.Character) end
	plr.CharacterAdded:Connect(function(ch) hookContainer(ch) hookHand(ch) end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hb(m) if m:IsA("Model") then hookContainer(m) end end
	for _, m in ipairs(bots:GetChildren()) do hb(m) end
	bots.ChildAdded:Connect(hb)
	local f = SS:FindFirstChild("BotBackpacks")
	local function hf(folder) if folder:IsA("Folder") then
		-- a bot's backpack folder: tools here belong to the bot whose BotBackpackId matches
		folder.ChildAdded:Connect(function(t) watchTool(t) end)
		for _, t in ipairs(folder:GetChildren()) do watchTool(t) end
	end end
	if not f then f = SS:WaitForChild("BotBackpacks", 600) end
	if f then for _, c in ipairs(f:GetChildren()) do hf(c) end f.ChildAdded:Connect(hf) end
end)

-- ===================== METER ITEMS' EFFECTS =====================
local feathers = {} -- [tool] = { char, root, hum, d, glideBV, lastFlap }
local fans = {} -- [tool] = { char, root, d, fixed, hitOnce, nextPulse, knocker, ownerId }
local botHolds = setmetatable({}, { __mode = "k" }) -- [tool] = token

local function knockerOf(char)
	local plr = Players:GetPlayerFromCharacter(char)
	return plr or char, plr and plr.UserId or 0
end
local function airborne(hum, root)
	return hum.FloorMaterial == Enum.Material.Air
end

local function clearGlide(f)
	if f.glideBV then f.glideBV:Destroy() f.glideBV = nil end
end
local function flap(tool, f, dir)
	local api = meterApi()
	if not api then return false end
	local t = now()
	if f.lastFlap and t - f.lastFlap < (f.d.flapGap or 0.35) then return false end
	local took = api.spend(tool, f.d.flapCost or 20)
	if not took or took <= 0 then return false end
	f.lastFlap = t
	clearGlide(f)
	local up = (f.d.flapSpeed or 50) * math.clamp(took / (f.d.flapCost or 20), 0, 1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFeatherFlap"
	local horiz = Vector3.zero
	if typeof(dir) == "Vector3" then
		local h = Vector3.new(dir.X, 0, dir.Z)
		if h.Magnitude > 0.1 then horiz = h.Unit * 24 end -- (bots aim the flap at their pillar; players steer with the stick)
	end
	bv.MaxForce = horiz.Magnitude > 0 and Vector3.new(4e4, 4e4, 4e4) or Vector3.new(0, 4e4, 0)
	bv.Velocity = horiz + Vector3.new(0, up, 0)
	bv.Parent = f.root
	game:GetService("Debris"):AddItem(bv, 0.18)
	ev:FireAllClients("flap", f.char, took)
	return true
end

local function featherOn(tool, d, char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	local f = feathers[tool]
	if not f then
		f = { char = char, root = root, hum = hum, d = d }
		feathers[tool] = f
	end
	-- pressing in the air is a FLAP (and holding keeps gliding); pressing on the ground just readies it (no drain)
	-- (bots flap explicitly through v2Perform, with a direction)
	if not airborne(hum, root) then
		if meterApi() then meterApi().setPaused(tool, true) end
	elseif Players:GetPlayerFromCharacter(char) then
		flap(tool, f)
	end
end
local function featherOff(tool)
	local f = feathers[tool]
	if f then clearGlide(f) feathers[tool] = nil ev:FireAllClients("glide", f.char, false) end
end

local function fanOn(tool, d, char, fixed)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local knocker, ownerId = knockerOf(char)
	fans[tool] = { char = char, root = root, d = d, fixed = fixed, hitOnce = {}, nextPulse = now(), knocker = knocker, ownerId = ownerId }
	local api = meterApi()
	local left = api and api.value(tool) or 100
	fxAll("gust", d.id, char, (left / 100) * 3, d.range)
end
local function fanOff(tool)
	local fa = fans[tool]
	if fa then fans[tool] = nil fxAll("gustEnd", fa.d.id, fa.char) end
end
-- one pulse of wind = the v229 Wind Fan's gust() maths exactly (cone, falloff, lift), through ItemHandler.push
function ItemsV2.fanPulse(fa)
	local ih = IH()
	local d, char, root = fa.d, fa.char, fa.root
	local look = fa.fixed or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude <= 0.1 then return 0 end
	look = look.Unit
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, d.range + 1.5)) do
		local to = e.root.Position - root.Position
		local f = Vector3.new(to.X, 0, to.Z)
		if f.Magnitude > 0.3 and f.Unit:Dot(look) >= d.coneDot and math.abs(to.Y) < 9 then
			if CombatUtil.isProtected(e.model) then
				if not fa.hitOnce[e.model] then
					fa.hitOnce[e.model] = true
					if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, fa.knocker) end
					fxAll("block", e.root.Position, e.model)
				end
			elseif ih and ih.push then
				local k = math.clamp(f.Magnitude / d.range, 0, 1)
				local power = d.gustMax + (d.gustMin - d.gustMax) * k
				if (ih.pushItem or ih.push)(e.root, look:Lerp(f.Unit, 0.35), power, d.lift, fa.knocker) then -- CANDIDATE: item path confirms "+knockback"
					n += 1
					if not fa.hitOnce[e.model] then
						fa.hitOnce[e.model] = true
						fxAll("hit", d.id, e.root.Position, e.model, fa.ownerId, power)
					end
				end
			end
		end
	end
	return n
end

function ItemsV2.onMeterState(tool, d, st)
	local char = tool.Parent
	if st == "active" then
		if d.id == "PhoenixFeather" then featherOn(tool, d, char)
		elseif d.id == "GustFan" then if not fans[tool] then fanOn(tool, d, char, nil) end end
	else
		if d.id == "PhoenixFeather" then featherOff(tool) end
		if d.id == "GustFan" then fanOff(tool) end
		if st == "empty" and not tool:GetAttribute("UsedUp") then
			-- fuel gone: the used-up moment (burns / sputters out in the hand), then the Tool goes
			tool:SetAttribute("UsedUp", true)
			task.delay(0.4, function() if tool.Parent then tool:Destroy() end end)
		end
	end
end

RunService.Heartbeat:Connect(function()
	local t = now()
	local api = meterApi()
	for tool, f in pairs(feathers) do
		if not tool.Parent or tool.Parent ~= f.char or not f.root.Parent or f.hum.Health <= 0 then
			featherOff(tool)
		else
			local vy = f.root.AssemblyLinearVelocity.Y
			local flapping = f.lastFlap and t - f.lastFlap < 0.2
			local gliding = airborne(f.hum, f.root) and (vy < -1 or f.glideBV ~= nil) and not flapping
			if api then api.setPaused(tool, not (gliding or flapping)) end -- drains only while gliding / flapping
			if gliding then
				if not f.glideBV then
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPFeatherGlide"
					bv.MaxForce = Vector3.new(0, 4e4, 0)
					bv.Velocity = Vector3.new(0, -(f.d.fallCap or 9), 0)
					bv.Parent = f.root
					f.glideBV = bv
					ev:FireAllClients("glide", f.char, true)
				end
			elseif f.glideBV and not airborne(f.hum, f.root) then
				clearGlide(f)
				ev:FireAllClients("glide", f.char, false)
			end
		end
	end
	for tool, fa in pairs(fans) do
		if not tool.Parent or tool.Parent ~= fa.char or not fa.root.Parent then
			fanOff(tool)
		elseif t >= fa.nextPulse then
			fa.nextPulse = t + (fa.d.pulse or 0.45)
			pcall(ItemsV2.fanPulse, fa)
		end
	end
end)

-- ===================== BOTS (ItemHandler.v2Perform) =====================
function ItemsV2.v2Perform(key, player, char, knocker, id, a, tool, def)
	if player ~= nil then return false end -- players use their meter items through the meter remote
	local api = meterApi()
	if not api or not char:GetAttribute("IsBot") then return false end
	local st = api.state(tool)
	if def.id == "Shield" then
		local v = api.value(tool) or 0
		if st == "active" or v < ((def.bot and def.bot.minMeter) or 40) then return false end
		local ok = api.start(tool, char)
		if not ok then return false end
		local tok = {}
		botHolds[tool] = tok
		local h = def.bot and def.bot.hold or { 1.5, 2.5 }
		task.delay(ItemsV2.rng:NextNumber(h[1], h[2]), function() if botHolds[tool] == tok then api.stop(tool) end end)
		return true
	elseif def.id == "GustFan" then
		if st == "active" then return false end
		local fixed = nil
		if typeof(a.dir) == "Vector3" then
			local f = Vector3.new(a.dir.X, 0, a.dir.Z)
			if f.Magnitude > 0.1 then fixed = f.Unit end
		end
		local ok = api.start(tool, char)
		if not ok then return false end
		if fans[tool] then fans[tool].fixed = fixed else fanOn(tool, def, char, fixed) end
		local tok = {}
		botHolds[tool] = tok
		local h = def.bot and def.bot.hold or { 1.0, 1.6 }
		task.delay(ItemsV2.rng:NextNumber(h[1], h[2]), function() if botHolds[tool] == tok then api.stop(tool) end end)
		return true
	elseif def.id == "PhoenixFeather" then
		-- BotAI's knock-recovery (the Jetpack branch) calls this with a dir toward its pillar, up to twice ~1 s apart
		if st ~= "active" then
			local ok = api.start(tool, char)
			if not ok then return false end
		end
		local f = feathers[tool]
		if not f then featherOn(tool, def, char) f = feathers[tool] end
		if not f then return false end
		local did = flap(tool, f, a.dir)
		local tok = {}
		botHolds[tool] = tok
		task.delay(2.5, function() if botHolds[tool] == tok and api.state(tool) == "active" then api.stop(tool) end end)
		return did
	end
	return false
end

-- ===================== wiring =====================
task.spawn(function()
	for _ = 1, 600 do
		local ih = IH()
		if ih then ih.v2Perform = ItemsV2.v2Perform return end
		task.wait(0.1)
	end
	warn("[ItemsV2] ItemHandler not found: bots can't use meter items")
end)

ItemsV2.feathers, ItemsV2.fans = feathers, fans
_G.SOPItemsV2 = ItemsV2
return nil

````

## s0186-part-1

Path: `ServerScriptService/JudasServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `541a8068d4151516ba0902a36e4187ecc0c6e886d0f29d731dcdc0ac8cfbf79d`.

````lua
-- JudasServer (Tab, SOP Test): JUDAS's blessing "Thirty Pieces".
-- v527 REWORK (the owner, Oct 27 2026 10:38 PM: "he should throw a gold coin with 30 written on it, the same one behind his back he
-- grabs it and throws it at a person BUT he don't gotta aim it it auto aims perfectly never misses at a person if it's in his range
-- and then after the 30 coin lands he teleports behind them leaving small golden coins in his spawn before he teleported, make him
-- all mischievous and cool and good and have aura"):
--   Press (Q / Y / the BLESSING button, 14 s): he plucks the gold "30" coin off his back (the back-bling coin hides while it flies)
--   and flicks it. The coin AUTO-AIMS: it locks onto the player/bot he points at if there is one (aim cone 14 deg), else the NEAREST
--   one in range (115 studs, any direction), and homes onto them every frame, spinning with a gold trail - it cannot miss.
--   When it lands (gold burst + clink, a gold mark on them) he vanishes in violet-gold smoke, leaving a little pile of small gold
--   coins where he stood, and steps out RIGHT BEHIND them with the backstab shove (power 58, kill credit to him).
--   No target in range / no safe ground behind anyone = refused, no cooldown spent. A target that dies or leaves mid-flight = the coin
--   drops and the cooldown is refunded.
--   AURA: whenever he wears the Judas avatar, faint gold glints and violet wisps drift around him (server-made, everyone sees it).
--   Coin look: ServerStorage.SOPJudasAssets.Coin30 / CoinSmall (the avatar's own coin mesh) when present, else a built gold disc
--   with "30" on both faces.
--   (The v513-v526 Betrayal is kept in ServerStorage.SOPv527_Removed.JudasServer_v526.)
--   v531 (Oct 28): the oct28 Judas avatar is in. His back coin is the "Coin30BackBling" MeshPart on the rig (the same mesh as
--   SOPJudasAssets.Coin30). The new THIRTY-COIN THROW signature (2.0 s, release at 0.72 s) plays at x1.4: at ~0.26 s his gold hand
--   reaches the back coin -> the back coin hides and a copy sits in his right hand; at ~0.51 s he throws it (WINDUP 0.5).
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "betrayal" has no entry there). The aim ray still comes from JudasClient.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Judas"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 14, RANGE = DEF.radius or 115, AIM_CONE = 14, AIM_FRESH = 1.5,
	WINDUP = 0.5, COIN_SPEED = 130, COIN_TMIN = 0.28, COIN_ARC = 0.1, COIN_ARC_MAX = 9, COIN_D = 1.7,
	STAB_DELAY = 0.14, POWER = 58, LIFT = 0.38, PILE = 9, PILE_LIFE = 3,
	STAB_PCT = 0, -- Nov 10 2026 balance (BalanceNov10Config): % the backstab adds to whoever it hits, with NO push (0 = v999)
	DISTS = { 3.5, 3, 2.5, 2, 1.5 }, BEHIND = { 0, 30, -30, 60, -60 }, SIDE = { 90, -90, 120, -120, 150, -150, 180 },
}
local ANIM = { cloak = "rbxassetid://110772175685862", stab = "rbxassetid://108750556547324" } -- v531: cloak = the oct28 Judas avatar's THIRTY-COIN THROW signature (was 103369230261988)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cloak = "rbxassetid://113547381948754" ANIM.stab = "rbxassetid://104796145542247" end -- the throw clip has the hand on the back coin at 0.26 s and the release at 0.51 s at x1, the strike hits at 0.14 s
local SND = { swoosh = "rbxassetid://9116412767", cloth = "rbxassetid://9113840530", coins = "rbxassetid://9113849492", stab = "rbxassetid://9119746598", swing = "rbxassetid://9120742729", rumble = "rbxassetid://9118749929" }
local TEX = { smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local SHADOW = Color3.fromRGB(40, 16, 52)
local VIOLET = Color3.fromRGB(120, 40, 160)
local CRIMSON = Color3.fromRGB(210, 24, 48)
local SILVER = Color3.fromRGB(215, 220, 230)
local GOLD = Color3.fromRGB(232, 176, 52)
local GOLD_HI = Color3.fromRGB(255, 225, 120)
local GOLD_DK = Color3.fromRGB(150, 98, 20)
local BLOOD = Color3.fromRGB(150, 0, 22)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local jEvent = RS:FindFirstChild("JudasEvent")
if not jEvent then jEvent = Instance.new("RemoteEvent") jEvent.Name = "JudasEvent" jEvent.Parent = RS end
local RunService = game:GetService("RunService")
local SS = game:GetService("ServerStorage")
local function now() return os.clock() end
local busy, readyAt, aimOf = {}, {}, {}
local Judas = { busy = busy, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPJudas = Judas

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function protected(m) return CombatUtil and CombatUtil.isProtected and CombatUtil.isProtected(m) or false end

-- every fighter but him: players in the round (not frozen before GO) and bots
local function targets(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and c ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then
			local r = c:FindFirstChild("HumanoidRootPart") local h = c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 and not protected(c) and c:GetAttribute("Phased") ~= true then table.insert(out, { model = c, root = r, player = p }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local r = b:FindFirstChild("HumanoidRootPart") local h = b:FindFirstChildOfClass("Humanoid")
			if b:IsA("Model") and r and h and h.Health > 0 and not protected(b) then table.insert(out, { model = b, root = r }) end
		end
	end
	return out
end
local function params(char, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons", "AbilityFX", "JudasFX", "PhoenixFX", "BerserkerRageFX", "SwimmerDashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg) local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
local function spotBehind(char, troot)
	local rp = params(char, troot.Parent)
	local tpos = troot.Position
	local under = Workspace:Raycast(tpos, Vector3.new(0, -40, 0), rp)
	local refY = under and under.Position.Y or (tpos.Y - 3)
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if Workspace:Raycast(tpos, dir * d, rp) then return nil end
		local spot = tpos + dir * d
		local hit = Workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), rp)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		local o2 = spot + dir * 0.5
		local hit2 = Workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), rp)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + 3.05, spot.Z)
		return CFrame.lookAt(p, Vector3.new(tpos.X, p.Y, tpos.Z))
	end
	for _, deg in ipairs(CFG.BEHIND) do for _, d in ipairs(CFG.DISTS) do local cf = try(deg, d) if cf then return cf end end end
	for _, deg in ipairs(CFG.SIDE) do for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf end end end
	return nil
end
Judas.spotBehind = spotBehind

-- ===== look =====
local fxFolder = Workspace:FindFirstChild("JudasFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "JudasFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
end
local function anchored(name, size, cf, color, material, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function smoke(pos, n, size, life, color, speed)
	local a = anchored("JudasSmoke", Vector3.new(1, 1, 1), CFrame.new(pos), SHADOW, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.smoke e.Color = ColorSequence.new(color or SHADOW, VIOLET) e.LightEmission = 0.15
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(1, size * 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new((speed or 6) * 0.4, speed or 6) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.RotSpeed = NumberRange.new(-60, 60) e.Rotation = NumberRange.new(0, 360) e.Acceleration = Vector3.new(0, 2, 0)
	e.Parent = a e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
-- v437: a shadow burst you can actually see on a bright pillar (the smoke alone was faint on the real client)
local function shadowBurst(pos)
	local b = anchored("JudasShadow", Vector3.new(2, 2, 2), CFrame.new(pos), VIOLET, Enum.Material.Neon, 0.35, Enum.PartType.Ball)
	TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 9, 9), Transparency = 1 }):Play()
	Debris:AddItem(b, 0.4)
	local a = anchored("JudasShade2", Vector3.new(1, 1, 1), CFrame.new(pos), SHADOW, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.smoke e.Color = ColorSequence.new(Color3.fromRGB(25, 5, 35)) e.LightEmission = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.8) e.Speed = NumberRange.new(3, 9) e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4
	e.RotSpeed = NumberRange.new(-60, 60) e.Rotation = NumberRange.new(0, 360) e.Parent = a
	e:Emit(30)
	Debris:AddItem(a, 1)
end
local function afterimage(char)
	for _, n in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			local g = anchored("JudasShade", p.Size * 1.04, p.CFrame, VIOLET, Enum.Material.Neon, 0.35)
			TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = p.Size * 1.25, CFrame = p.CFrame * CFrame.new(0, 0.6, 1.2) }):Play()
			Debris:AddItem(g, 0.75)
		end
	end
end
local function mark(model, t)
	local h = Instance.new("Highlight") h.Name = "JudasMark" h.FillColor = CRIMSON h.FillTransparency = 0.6 h.OutlineColor = CRIMSON h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = model h.Parent = fxFolder
	TweenService:Create(h, TweenInfo.new(t + 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(h, t + 0.6)
end
local function slash(cf)
	-- a crimson crescent: 7 thin neon blades fanned around the stab point, flashing out and fading
	local c = cf * CFrame.new(0, 0.3, -1.6)
	for i = -3, 3 do
		local b = anchored("JudasSlash", Vector3.new(0.18, 0.3, 2.6), c * CFrame.Angles(0, 0, math.rad(-35)) * CFrame.Angles(0, math.rad(i * 14), 0) * CFrame.new(0, 0, -0.8), BLOOD, Enum.Material.Neon, 0.2)
		TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(0.05, 0.1, 3.4) }):Play()
		Debris:AddItem(b, 0.3)
	end
	local a = anchored("JudasSpark", Vector3.new(1, 1, 1), c, CRIMSON, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.spark e.Color = ColorSequence.new(BLOOD, CRIMSON) e.LightEmission = 0.5 e.Size = NumberSequence.new(0.6, 0)
	e.Lifetime = NumberRange.new(0.25, 0.45) e.Speed = NumberRange.new(10, 22) e.SpreadAngle = Vector2.new(50, 50) e.Rate = 0 e.Drag = 4 e.Parent = a
	e:Emit(26)
	Debris:AddItem(a, 0.6)
end
local function playAnim(hum, id, fade, speed)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if protected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
Judas.push = push


-- auto-aim: the one he points at (aim cone), else the nearest in range in any direction; only ones with safe ground behind them
local function pickAll(char, root, aim)
	local list = targets(char)
	local cands = {}
	for _, t in ipairs(list) do
		local dist = (t.root.Position - root.Position).Magnitude
		if dist <= CFG.RANGE and dist > 1 then
			local score = dist
			if aim and aim.o and aim.d then
				local to = t.root.Position - aim.o
				if to.Magnitude > 1 then
					local a = math.deg(math.acos(math.clamp(to.Unit:Dot(aim.d), -1, 1)))
					if a <= CFG.AIM_CONE then score = a - 1000 end -- anything under the aim comes first
				end
			end
			table.insert(cands, { t = t, score = score })
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	return cands
end
local function pick(char, root, aim)
	local cands = pickAll(char, root, aim)
	if #cands == 0 then return nil, "No target in range!" end
	for _, c in ipairs(cands) do
		if spotBehind(char, c.t.root) then return c.t end
	end
	return nil, "No safe spot behind them!"
end
Judas.pick = pick

-- ===== the coin =====
local function assets() return SS:FindFirstChild("SOPJudasAssets") end
local function face(part, normal)
	local g = Instance.new("SurfaceGui") g.Name = "Face30" g.Face = normal g.LightInfluence = 0.6 g.CanvasSize = Vector2.new(200, 200)
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Font = Enum.Font.FredokaOne
	l.Text = "30" l.TextScaled = true l.TextColor3 = GOLD_DK l.TextStrokeColor3 = GOLD_HI l.TextStrokeTransparency = 0.2 l.Parent = g
	g.Parent = part
end
local function makeCoin(big)
	local a = assets()
	local tpl = a and a:FindFirstChild(big and "Coin30" or "CoinSmall")
	local c
	if tpl and tpl:IsA("BasePart") then
		c = tpl:Clone()
	else
		c = Instance.new("Part")
		c.Shape = Enum.PartType.Cylinder
		local d = big and CFG.COIN_D or 0.55
		c.Size = Vector3.new(d * 0.14, d, d)
		c.Color = GOLD c.Material = Enum.Material.Metal c.Reflectance = 0.25
		if big then face(c, Enum.NormalId.Right) face(c, Enum.NormalId.Left) end
	end
	c.Name = big and "JudasCoin30" or "JudasCoinSmall"
	-- v531: the avatar's coin mesh has its "30" face on local Z; the built disc on local X. zfix() turns X-normal poses into Z-normal ones.
	c:SetAttribute("ZFace", tpl ~= nil and tpl:IsA("BasePart"))
	c.Anchored = true c.CanCollide = false c.CanTouch = false c.CanQuery = false c.CastShadow = false
	return c
end
Judas.makeCoin = makeCoin
local ZFIX = CFrame.Angles(0, math.rad(90), 0)
local function zfix(c, cf) if c:GetAttribute("ZFace") then return cf * ZFIX end return cf end
local function backCoin(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and string.find(d.Name, "Coin", 1, true) and d.Transparency < 1 then return d end
	end
	return nil
end
local function goldBurst(pos)
	local a = anchored("JudasGoldBurst", Vector3.new(1, 1, 1), CFrame.new(pos), GOLD, Enum.Material.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI, GOLD) e.LightEmission = 1
	e.Size = NumberSequence.new(0.6, 0) e.Lifetime = NumberRange.new(0.25, 0.5) e.Speed = NumberRange.new(10, 20) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(26)
	local l = Instance.new("PointLight") l.Color = GOLD_HI l.Range = 14 l.Brightness = 4 l.Parent = a
	TweenService:Create(l, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	local f = anchored("JudasGoldFlash", Vector3.new(1.2, 1.2, 1.2), CFrame.new(pos), GOLD_HI, Enum.Material.Neon, 0.2, Enum.PartType.Ball)
	TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(5, 5, 5), Transparency = 1 }):Play()
	Debris:AddItem(f, 0.3) Debris:AddItem(a, 0.8)
end
local function goldMark(model, t)
	local h = Instance.new("Highlight") h.Name = "JudasMark" h.FillColor = GOLD h.FillTransparency = 0.55 h.OutlineColor = GOLD_HI h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = model h.Parent = fxFolder
	TweenService:Create(h, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(h, t + 0.1)
end
-- the little pile of gold coins left where he stood: they spill out, lie flat on the ground, then fade
local function coinPile(char, pos)
	local rp = params(char, nil)
	local hit = Workspace:Raycast(pos, Vector3.new(0, -10, 0), rp)
	local g = hit and hit.Position or (pos - Vector3.new(0, 3, 0))
	for i = 1, CFG.PILE do
		local c = makeCoin(false)
		local a = (i / CFG.PILE) * math.pi * 2 + math.random() * 0.6
		local r = 0.6 + math.random() * 2.2
		local fin = g + Vector3.new(math.cos(a) * r, 0.04 + i * 0.012, math.sin(a) * r)
		c.CFrame = zfix(c, CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0))
		c.Parent = fxFolder
		TweenService:Create(c, TweenInfo.new(0.28 + math.random() * 0.12, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = zfix(c, CFrame.new(fin) * CFrame.Angles(0, a, math.rad(90))) }):Play()
		task.delay(CFG.PILE_LIFE + i * 0.04, function() if c.Parent then TweenService:Create(c, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
		Debris:AddItem(c, CFG.PILE_LIFE + 0.6 + i * 0.04)
	end
	local s = anchored("JudasPileGlint", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 0.4, 0)), GOLD, Enum.Material.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI) e.LightEmission = 1
	e.Size = NumberSequence.new(0.35, 0) e.Lifetime = NumberRange.new(0.3, 0.6) e.Speed = NumberRange.new(0.5, 2) e.SpreadAngle = Vector2.new(180, 30)
	e.Rate = 6 e.Parent = s
	Debris:AddItem(s, CFG.PILE_LIFE)
end
Judas.coinPile = coinPile
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + root.CFrame.RightVector * 1.5
end
-- the throw: the coin homes onto the target's body every frame (it cannot miss); returns true when it lands on them
local function throwCoin(player, char, root, t)
	local coin = makeCoin(true)
	local p0 = handPos(char, root)
	coin.CFrame = CFrame.new(p0)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = coin
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = coin
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(GOLD_HI, GOLD) tr.LightEmission = 0.9
	tr.Transparency = NumberSequence.new(0.1, 1) tr.Lifetime = 0.22 tr.FaceCamera = true tr.Parent = coin
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI, GOLD) e.LightEmission = 1
	e.Size = NumberSequence.new(0.45, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(1, 3) e.SpreadAngle = Vector2.new(180, 180) e.Parent = coin
	local gl = Instance.new("PointLight") gl.Color = GOLD_HI gl.Range = 9 gl.Brightness = 2.5 gl.Parent = coin
	coin.Parent = fxFolder
	Judas.lastCoin = coin
	local dist0 = (t.root.Position - p0).Magnitude
	local T = math.max(CFG.COIN_TMIN, dist0 / CFG.COIN_SPEED)
	local arcH = math.min(CFG.COIN_ARC_MAX, dist0 * CFG.COIN_ARC)
	local t0 = now()
	local landed = false
	while true do
		RunService.Heartbeat:Wait()
		local th = t.model.Parent and t.model:FindFirstChildOfClass("Humanoid")
		if not t.root.Parent or not t.model.Parent or not th or th.Health <= 0 then break end
		local u = math.min(1, (now() - t0) / T)
		local goal = t.root.Position + Vector3.new(0, 0.4, 0)
		local p = p0:Lerp(goal, u) + Vector3.new(0, math.sin(u * math.pi) * arcH, 0)
		local dir = goal - p
		local spin = CFrame.Angles(0, 0, (now() - t0) * 28)
		coin.CFrame = zfix(coin, (dir.Magnitude > 0.05 and CFrame.lookAt(p, goal) or CFrame.new(p)) * CFrame.Angles(0, math.rad(90), 0) * spin)
		if u >= 1 then landed = true break end
	end
	-- land: the coin pings off them and drops spinning
	local at = coin.Position
	tr.Enabled = false e.Enabled = false
	if landed then
		goldBurst(at)
		soundAt(t.root, SND.coins, 1.0, 1.25)
	end
	TweenService:Create(coin, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = zfix(coin, CFrame.new(at - Vector3.new(0, 2.6, 0)) * CFrame.Angles(math.rad(90), 0, math.rad(200))), Transparency = 1 }):Play()
	Debris:AddItem(coin, 0.55)
	return landed
end
Judas.throwCoin = throwCoin

-- ===== the aura (whenever he wears the Judas avatar) =====
local function addAura(char)
	if not char or not char.Parent or char:GetAttribute("BlessingAvatar") ~= KIT then return end
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not torso or torso:FindFirstChild("JudasAura") then return end
	local at = Instance.new("Attachment") at.Name = "JudasAura" at.Parent = torso
	local g = Instance.new("ParticleEmitter") g.Name = "JudasGlint" g.Texture = TEX.spark g.Color = ColorSequence.new(GOLD_HI, GOLD) g.LightEmission = 1
	g.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
	g.Lifetime = NumberRange.new(0.8, 1.4) g.Rate = 5 g.Speed = NumberRange.new(0.3, 1) g.SpreadAngle = Vector2.new(180, 180)
	g.Acceleration = Vector3.new(0, 0.8, 0) g.Shape = Enum.ParticleEmitterShape.Box g.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume g.Parent = at
	local w = Instance.new("ParticleEmitter") w.Name = "JudasWisp" w.Texture = TEX.smoke w.Color = ColorSequence.new(VIOLET, SHADOW) w.LightEmission = 0.2
	w.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
	w.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
	w.Lifetime = NumberRange.new(1.2, 1.8) w.Rate = 4 w.Speed = NumberRange.new(0.2, 0.6) w.SpreadAngle = Vector2.new(180, 180)
	w.RotSpeed = NumberRange.new(-40, 40) w.Acceleration = Vector3.new(0, 0.6, 0) w.Parent = at
	-- (feet: a slow violet shadow pooling under him)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local ft = Instance.new("Attachment") ft.Name = "JudasAuraFeet" ft.Position = Vector3.new(0, -2.8, 0) ft.Parent = root
		local f = Instance.new("ParticleEmitter") f.Name = "JudasShadowPool" f.Texture = TEX.smoke f.Color = ColorSequence.new(SHADOW) f.LightEmission = 0
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.4) })
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.8), NumberSequenceKeypoint.new(1, 1) })
		f.Lifetime = NumberRange.new(1, 1.5) f.Rate = 3 f.Speed = NumberRange.new(0.1, 0.4) f.SpreadAngle = Vector2.new(180, 0)
		f.EmissionDirection = Enum.NormalId.Top f.Parent = ft
	end
end
Judas.addAura = addAura

local function still(player, char)
	return alive(player, char) ~= nil and not frozen(char) and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen")
		and KitManager:getKitName(player) == KIT
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or busy[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a or nil
	local t, why = pick(char, root, aim)
	if not t then fail(player, why or "No target in range!") return end
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	busy[player] = true
	sendCooldown(player, effCd)
	Judas.lastTarget = t.model
	local bc = backCoin(char)
	local ok, err = pcall(function()
		-- 1) pluck the coin off his back and flick it
		local sigTr = playAnim(hum, ANIM.cloak, 0.04, N11A and 1 or 1.4)
		soundAt(root, SND.cloth, 0.7, 1.1)
		-- v531: grab - the back coin moves into his right hand (0.36 s of the clip at x1.4), thrown at the release
		local handCoin
		task.wait(0.26)
		if bc and bc.Parent then
			bc.Transparency = 1
			local arm = char:FindFirstChild("Right Arm")
			if arm then
				handCoin = makeCoin(true)
				handCoin.Name = "JudasHandCoin" handCoin.Anchored = false handCoin.Massless = true
				handCoin.CFrame = zfix(handCoin, arm.CFrame * CFrame.new(0, -1.05, -0.15))
				local w = Instance.new("Weld") w.Part0 = arm w.Part1 = handCoin w.C0 = arm.CFrame:ToObjectSpace(handCoin.CFrame) w.Parent = handCoin
				handCoin.Parent = char
				Debris:AddItem(handCoin, 2)
			end
		end
		task.wait(math.max(0, CFG.WINDUP - 0.26))
		if handCoin then handCoin:Destroy() handCoin = nil end
		if not still(player, char) then
			readyAt[player] = nil
			if bc and bc.Parent then bc.Transparency = 0 end
			fail(player, "Interrupted!") return
		end
		if bc and bc.Parent then bc.Transparency = 1 end
		soundAt(root, SND.swing, 0.6, 1.5)
		pcall(function() jEvent:FireAllClients("throw", player, root.Position, t.model) end)
		local landed = throwCoin(player, char, root, t)
		if not landed then fail(player, "No target in range!") readyAt[player] = nil return end
		if not still(player, char) then return end
		goldMark(t.model, 0.6)
		-- 2) vanish: a pile of small gold coins where he stood, violet-gold smoke, step out right behind them
		local cf = spotBehind(char, t.root)
		if not cf then readyAt[player] = nil fail(player, "No safe spot behind them!") return end -- (Tab, Oct 31 sweep) refunded, as the owner's v60 rule says ("no ground near the target = fails, cooldown refunded"); before, the button showed ready while the server kept it locked for 14 s
		local p0 = root.Position
		coinPile(char, p0)
		afterimage(char)
		smoke(p0, 22, 4, 0.8, SHADOW, 7)
		shadowBurst(p0)
		soundAt(root, SND.coins, 0.9, 0.9)
		pcall(function() jEvent:FireAllClients("cloak", player, p0, t.model) end)
		root.AssemblyLinearVelocity = Vector3.new()
		root.CFrame = cf
		smoke(cf.Position, 18, 3.5, 0.7, SHADOW, 5)
		shadowBurst(cf.Position)
		goldBurst(cf.Position + Vector3.new(0, 1, 0))
		soundAt(root, SND.swoosh, 0.9, 1.1)
		pcall(function() jEvent:FireAllClients("arrive", player, cf.Position, t.model) end)
		-- 3) the backstab
		if sigTr then pcall(function() sigTr:Stop(0.05) end) end
		playAnim(hum, ANIM.stab, 0.03)
		task.wait(CFG.STAB_DELAY)
		if not still(player, char) or not t.root.Parent then return end
		local look = unitFlat(t.root.Position - root.Position, cf.LookVector)
		slash(CFrame.lookAt(root.Position, root.Position + look))
		soundAt(t.root, SND.stab, 1.0, 0.95)
		if (t.root.Position - root.Position).Magnitude <= 9 and not protected(t.model) then
			-- Nov 9 2026 (the owner: "For Judas, remove his Knockbac when he uses his ability I don't want that"): no shove any more -
			-- the backstab keeps its slash, sound, mark and kill-credit tag, but pushes nobody (was push(t.root, look, CFG.POWER, CFG.LIFT, char)).
			if KnockTag and CombatUtil and not CombatUtil.isSelfKnock(t.model, char) then pcall(function() KnockTag:tag(t.model, char) end) end
			-- Nov 10 2026 balance (the owner 2:28 PM, damage %): the backstab still pushes nobody, but it adds CFG.STAB_PCT % (10) to them
			if CombatUtil and CombatUtil.dmgAdd and (tonumber(CFG.STAB_PCT) or 0) > 0 and not CombatUtil.isSelfKnock(t.model, char) then pcall(CombatUtil.dmgAdd, t.model, CFG.STAB_PCT) end
			Judas.lastHit = t.model
			pcall(function() jEvent:FireAllClients("stab", player, t.root.Position, t.model) end)
		end
	end)
	if not ok then warn("[JudasServer] " .. tostring(err)) end
	if bc and bc.Parent then
		-- v531: the 30 coin is back on his back when the blessing is ready again (refund/fail = right away)
		local back = math.max(0.4, (readyAt[player] or 0) - now())
		task.delay(back, function()
			if bc.Parent and bc.Transparency >= 1 then
				bc.Transparency = 0
				pcall(function() goldBurst(bc.Position) end)
			end
		end)
	end
	busy[player] = nil
end
Judas.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "JudasPress", 8, 1) then return end -- (Tab, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
jEvent.OnServerEvent:Connect(function(player, what, o, d)
	if not AntiCheat:isSane(player) or not AntiCheat:rateLimit(player, "JudasAim", 30, 1) then return end -- v571 (Gritz): same checks as the other ability remotes
	if what == "aim" and typeof(o) == "Vector3" and typeof(d) == "Vector3" and o.X == o.X and d.X == d.X and d.Magnitude > 0.1 and d.Magnitude < 2 then -- (Tab, Nov 10 code health) < 2: an inf direction made NaN aim (the client sends a unit vector)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r and (o - r.Position).Magnitude < 60 then aimOf[player] = { o = o, d = d.Unit, t = now() } end
	end
end)
Players.PlayerRemoving:Connect(function(p) busy[p] = nil readyAt[p] = nil aimOf[p] = nil end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then readyAt[player] = nil end end)
	local function onChar(c)
		task.delay(0.5, function() pcall(addAura, c) end)
		task.delay(2, function() pcall(addAura, c) end)
	end
	player.CharacterAdded:Connect(onChar)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() task.delay(1, function() pcall(addAura, player.Character) end) end)
	if player.Character then onChar(player.Character) end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
print("[JudasServer] Ready (v527 Thirty Pieces)")
````

## s0187-part-1

Path: `ServerScriptService/KangarooServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `de60767f0a96a55934afb8c7390dd78766f09ad74c53abefbd6126137d34d487`.

````lua
-- KangarooServer (Tab, SOP Test, Oct 23 2026, task 1bcaddee): KANGAROO's blessing "Kangaroo Bound" (replaces Super Jump).
-- the owner 1:59 PM: "Check out all the other abilities and make them better too". Before: Q launched him straight up (power 175) and he
-- came back down on the same pillar - it never crossed a gap. Now (Q / Y / the BLESSING button, 10 s): he crouches, springs off in a
-- big bounding arc (a puff of dust, a tan trail, a front flip at the top) and lands on the pillar he is looking at (30 degree cone,
-- up to 150 studs, up to 32 higher or 70 lower) with a STOMP: a dust shockwave, cracks and a thud - anyone within 9 studs of where
-- he lands is knocked away (power 46, credit to him). Pressed in the air (falling off), he kicks off the air toward the nearest
-- pillar (up to 170 away, 75 below the top). "No pillar to jump to!" spends no cooldown. Built on Web Zip's checked path (it
-- never clips a capital); server-driven (AlignPosition): death, round end, a morph, Chronos's freeze or leaving let go at once.
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "bound" has no entry there, so the old straight-up jump no longer runs).
-- ROLLBACK: ServerStorage.SOProo_Removed (README inside).
-- Nov 10 2026 (task 97204762, the owner 8:27 AM: "it shouldn't be a instant dash to a pillar your looking at, it should just be a short
-- super high jump whenever the player uses it, super simple easy to understand ... high enough to actually go from pillar to pillar
-- but not too high that the player will hit their head on the ceiling"): while ReplicatedStorage.KangarooSuperJump is true (default)
-- the press is a plain SUPER JUMP straight up (vertical launch 165 studs/s for 0.1 s = about 85 studs up, ~1.9 s in the air). He
-- steers with normal movement and moves 1.5x faster in the air (CombatUtil.setMod "roo_air"), so walking or running he carries
-- ~50 studs sideways: enough to clear a 38-stud gap, not aimed for him. The apex is kept at least 60 studs under the arena's
-- invisible ceiling (Workspace.Arena.ArenaBarrier.Ceiling, bottom at Y 449; pillar tops 143-163). Works on the ground and in the
-- air. Landing on something = a STOMP (same as before: 9 studs, push 46; switch ReplicatedStorage.KangarooStomp). Animations: his
-- rig's own Animate already plays the Super Jump anim (crouch, stretch, front flip, spread) when a BodyVelocity of Y >= 120 lands
-- on his root, then the fall loop and the big landing squash. KangarooSuperJump = false brings the old aimed Kangaroo Bound back.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Kangaroo"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 10, CONE = 30, RANGE = 180, BACK_RANGE = 185, -- v539 (real client kg535a: from the middle pillar every press said "No pillar to jump to!" - the ring is 153+ from the middle's centre)
	 UP_MAX = 32, RESCUE_UP = 75, DOWN_MAX = 70, LAND_INSET = 7, FEET = 3.0,
	WEB_SPEED = 520, ZIP_SPEED = 95, T_MIN = 0.65, T_MAX = 1.3, CAST = 0.16, AIM_FRESH = 1.5, WATER_Y = -1,
	BUMP_R = 9, BUMP_POWER = 46, BUMP_LIFT = 0.5,
	-- Nov 10 super jump (task 97204762)
	JUMP_V = DEF.jumpVelocity or 121, PUSH_T = 0.4, ACK_WAIT = 0.6, RISE_MIN = 4, AIR_MULT = DEF.airSpeedMult or 1.5, CEIL_Y = 449, CEIL_MARGIN = 60,
	MIN_AIR = 0.3, MAX_AIR = 6, -- (R2: a 3-8 fps client took ~4 s of real time for the ~2 s jump)
}
local ANIM = { shoot = "rbxassetid://84453908338865", zip = "rbxassetid://131245898429276" }
local SND = { thwip = "rbxassetid://9126229490", splat = "rbxassetid://9113263647", boing = "rbxassetid://2772396665", stomp = "rbxassetid://9117982785" }
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WEB = Color3.fromRGB(226, 196, 150) -- (dust tan)
local RED = Color3.fromRGB(196, 132, 74)
local BLUE = Color3.fromRGB(120, 84, 52)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local wEvent = RS:FindFirstChild("KangarooEvent")
if not wEvent then wEvent = Instance.new("RemoteEvent") wEvent.Name = "KangarooEvent" wEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf, acks = {}, {}, {}, {}
local Web = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG, acks = acks }
_G.SOPKangaroo = Web

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("KangarooFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "KangarooFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
local function obstacles()
	local boxes = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return boxes end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then
					local c, s = d.Position, d.Size * 0.5
					table.insert(boxes, { min = c - s, max = c + s, model = m, part = d })
				end
			end
		end
	end
	return boxes
end
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end
-- ===== paths (centripetal Catmull-Rom, arc-length sampled) =====
local function crPoint(p0, p1, p2, p3, t)
	local function tj(ti, a, b) return ti + math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = tj(t0, p0, p1) local t2 = tj(t1, p1, p2) local t3 = tj(t2, p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end
local function buildPath(wp, perSeg)
	perSeg = perSeg or 16
	local ext = { wp[1] * 2 - wp[2] }
	for _, p in ipairs(wp) do table.insert(ext, p) end
	table.insert(ext, wp[#wp] * 2 - wp[#wp - 1])
	local pts = { wp[1] }
	for i = 2, #ext - 2 do
		for k = 1, perSeg do table.insert(pts, crPoint(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], k / perSeg)) end
	end
	local len = { 0 }
	for i = 2, #pts do len[i] = len[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { pts = pts, len = len, total = len[#len] }
end
local function pathAt(path, s)
	local pts, len = path.pts, path.len
	if s <= 0 then return pts[1] end
	if s >= path.total then return pts[#pts] end
	local lo, hi = 1, #len
	while hi - lo > 1 do local mid = (lo + hi) // 2 if len[mid] <= s then lo = mid else hi = mid end end
	local a = (s - len[lo]) / math.max(len[hi] - len[lo], 1e-6)
	return pts[lo]:Lerp(pts[hi], a)
end
local function pathClear(path, boxes, land, targetModel, ownModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					local leaving = ownModel and b.model == ownModel and path.len[i] < path.total * 0.35 and p.Y >= b.max.Y - 0.5
					if not onTarget and not leaving then return false, b, p end
				end
			end
		end
	end
	return true
end
local function landingOn(top, from, rp)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	local r = math.max(0, half - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	for _, rr in ipairs({ r, r * 0.5, 0 }) do
		local x, z = c.X + u.X * rr, c.Z + u.Z * rr
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + top.Size.Y * 0.5 + 30, z), Vector3.new(0, -60, 0), rp) end)
		if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then
			return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y
		end
	end
	return nil
end

-- ===== the plan =====
local function ownPillar(char, B, rp)
	local ok, hit = pcall(function() return Workspace:Raycast(B, Vector3.new(0, -9, 0), rp) end)
	if ok and hit then return pillarOf(hit.Instance) end
	return nil
end
-- the swing: from B, dip under the straight line (like a swing), then rise over the target's edge and drop onto the spot
local function swingPath(B, land, topY, dip, over)
	local d = land - B
	local fd = flat(d)
	local u = unitFlat(fd, Vector3.new(0, 0, -1))
	local lowY = math.min(B.Y, land.Y)
	local p1 = B + fd * 0.3 + Vector3.new(0, (land.Y - B.Y) * 0.2 - dip, 0)
	local p2 = B + fd * 0.62 + Vector3.new(0, (land.Y - B.Y) * 0.55 - dip * 0.55, 0)
	local pre = land - u * math.min(9, fd.Magnitude * 0.15)
	local p3 = Vector3.new(pre.X, math.max(topY + over, land.Y + over), pre.Z)
	if p1.Y < lowY - 40 then p1 = Vector3.new(p1.X, lowY - 40, p1.Z) end
	return buildPath({ B, p1, p2, p3, land }, 14)
end
-- the climb: when he is below the top beside the pillar (fell off), the web hauls him straight up past the lip, then over
local function climbPath(B, land, topY, over)
	local fd = flat(land - B)
	local u = unitFlat(fd, Vector3.new(0, 0, -1))
	local upY = math.max(topY, land.Y) + over
	local p1 = Vector3.new(B.X, upY, B.Z) - u * 3
	local pre = land - u * math.min(8, fd.Magnitude * 0.3)
	return buildPath({ B, B:Lerp(p1, 0.5) - u * 2, p1, Vector3.new(pre.X, upY + 2, pre.Z), land }, 12)
end
local function candidates(char, B, dir, own, rp, any)
	local feetY = B.Y - CFG.FEET
	local wl = waterLine()
	local out = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= own and not falling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			if topY > wl + 4 and topY - feetY <= (any and CFG.RESCUE_UP or CFG.UP_MAX) and feetY - topY <= CFG.DOWN_MAX and d.Magnitude > 8 then
				local land, gy = landingOn(top, B, rp)
				if land then
					local dl = flat(land - B)
					if any then
						if dl.Magnitude <= CFG.BACK_RANGE then table.insert(out, { m = m, top = top, land = land, gy = gy, topY = topY, dist = dl.Magnitude, score = dl.Magnitude }) end
					else
						local a = math.min(math.deg(math.acos(math.clamp(dl.Unit:Dot(dir), -1, 1))), math.deg(math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))))
						if dl.Magnitude <= CFG.RANGE and a <= CFG.CONE then table.insert(out, { m = m, top = top, land = land, gy = gy, topY = topY, dist = dl.Magnitude, score = a + dl.Magnitude * 0.1 }) end
					end
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.score < b.score end)
	return out
end
local function plan(char, B, dir)
	local rp = rayParams(char)
	local own = ownPillar(char, B, rp)
	local cands = candidates(char, B, dir, own, rp, false)
	local rescue = false
	if #cands == 0 and not own then cands = candidates(char, B, dir, own, rp, true) rescue = true end
	if #cands == 0 then return nil end
	local boxes = obstacles()
	for _, c in ipairs(cands) do
		for _, sh in ipairs({ { -26, 6 }, { -34, 8 }, { -44, 12 }, { -56, 16 } }) do -- (negative dip = a bound UP over the gap)
			local path = swingPath(B, c.land, math.max(c.gy or c.topY, c.topY), sh[1], sh[2])
			if pathClear(path, boxes, c.land, c.m, own) then
				-- where the web sticks: on the top's near edge, between him and the landing spot, a little in
				local anchor = c.land + Vector3.new(0, -CFG.FEET + 0.2, 0) + unitFlat(c.land - B, dir) * 3
				return { land = c.land, dist = c.dist, target = c.m, path = path, anchor = anchor, rescue = rescue }
			end
		end
		for _, over in ipairs({ 6, 12, 20 }) do
			local path = climbPath(B, c.land, math.max(c.gy or c.topY, c.topY), over)
			if pathClear(path, boxes, c.land, c.m, own) then
				local anchor = c.land + Vector3.new(0, -CFG.FEET + 0.2, 0) + unitFlat(c.land - B, dir) * 3
				return { land = c.land, dist = c.dist, target = c.m, path = path, anchor = anchor, rescue = rescue, climb = true }
			end
		end
	end
	return nil
end
Web.plan = plan
Web.candidates, Web.climbPath, Web.swingPath, Web.pathClear, Web.obstacles, Web.ownPillar, Web.rayParams = candidates, climbPath, swingPath, pathClear, obstacles, ownPillar, rayParams

-- ===== look =====
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 120 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function puff(pos, n, speed, color)
	local a = anchored("WebPuff", Vector3.new(1, 1, 1), CFrame.new(pos), WEB, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or WEB) e.LightEmission = 0.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.8)
end
-- the strand: a thick white cord with a thin bright core, from a to b
local function setStrand(st, a, b)
	local len = (b - a).Magnitude
	if len < 0.05 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	st.cord.Size = Vector3.new(0.32, 0.32, len) st.cord.CFrame = cf
	st.glow.Size = Vector3.new(0.75, 0.75, len) st.glow.CFrame = cf
end
local function newStrand()
	local st = {}
	st.cord = anchored("WebStrand", Vector3.new(0.32, 0.32, 1), CFrame.new(), WEB, 0, nil, Enum.Material.Neon)
	st.glow = anchored("WebStrandGlow", Vector3.new(0.75, 0.75, 1), CFrame.new(), WEB, 0.7, nil, Enum.Material.SmoothPlastic)
	return st
end
local function dropStrand(st)
	if not st then return end
	for _, p in ipairs({ st.cord, st.glow }) do
		if p and p.Parent then
			TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			Debris:AddItem(p, 0.3)
		end
	end
end
-- a cartoon web splat: a white disc, 8 spokes and two rings of thread, stuck flat on the top; fades after a couple of seconds
local function splat(pos, normal)
	local up = normal or Vector3.new(0, 1, 0)
	local base = CFrame.lookAt(pos, pos + up) * CFrame.Angles(math.rad(90), 0, 0) -- Y axis along the normal
	local parts = {}
	local disc = anchored("WebSplat", Vector3.new(0.12, 2.4, 2.4), base * CFrame.Angles(0, 0, math.rad(90)), WEB, 0.05, Enum.PartType.Cylinder)
	table.insert(parts, disc)
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.random() * 0.2
		local len = 4.6 + math.random() * 1.6
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.04, -len / 2)
		table.insert(parts, anchored("WebSpoke", Vector3.new(0.16, 0.08, len), cf, WEB, 0.05))
	end
	for _, r in ipairs({ 1.9, 3.4 }) do
		for k = 0, 7 do
			local a0 = k * math.pi / 4
			local seg = 2 * r * math.sin(math.pi / 8)
			local cf = base * CFrame.Angles(0, a0 + math.pi / 8, 0) * CFrame.new(0, 0.05, -r * math.cos(math.pi / 8))
			table.insert(parts, anchored("WebRing", Vector3.new(seg, 0.07, 0.12), cf, WEB, 0.1))
		end
	end
	for _, p in ipairs(parts) do
		local s = p.Size
		p.Size = s * 0.2
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = s }):Play()
		task.delay(2.2, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 3)
	end
	puff(pos, 10, 10)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("WebRingFX", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function bodyFX(root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "WebTrailA" a0.Position = Vector3.new(0, 1.4, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "WebTrailB" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "WebTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.45 tr.LightEmission = 0.4
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEB), ColorSequenceKeypoint.new(0.5, RED), ColorSequenceKeypoint.new(1, BLUE) })
	tr.Transparency = NumberSequence.new(0.2, 1) tr.WidthScale = NumberSequence.new(1, 0.2) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "WebSpeedLines" e.Texture = TEX.spark e.Color = ColorSequence.new(WEB) e.LightEmission = 0.6
	e.Size = NumberSequence.new(0.4, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(2, 5) e.SpreadAngle = Vector2.new(180, 180) e.Parent = root
	for _, x in ipairs({ a0, a1, tr, e }) do table.insert(made, x) end
	return made
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(root.Parent) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds % like every other push (Tank / Berserker / shields / Sloth as before)
	if CombatUtil and CombatUtil.kfFallbackMult then s *= CombatUtil.kfFallbackMult(model, power, kfBefore) end
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + Vector3.new(0, 1.5, 0)
end

-- ===== the zip =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	dropStrand(r.strand) r.strand = nil
	for _, k in ipairs({ "anim", "anim2" }) do if r[k] then pcall(function() r[k]:Stop(0.12) end) r[k] = nil end end
	if r.hum and r.hum.Parent then pcall(function() r.hum.AutoRotate = true end) end
	if r.root and r.root.Parent and r.char.Parent and r.player.Parent then pcall(function() r.root:SetNetworkOwner(r.player) end) end
	if r.char and r.char.Parent then r.char:SetAttribute("RooBound", nil) end
	-- Nov 10 super jump: the launch, the air speed and the trail end with the jump (land, death, round end, freeze, morph, leave)
	if r.bv then pcall(function() r.bv:Destroy() end) r.bv = nil end
	if r.jump and r.player and r.player.Parent then
		if acks[r.player] == r then acks[r.player] = nil end
		if not r.landed then pcall(function() wEvent:FireClient(r.player, "superjumpstop", r.player) end) end -- cut short: his client drops its lift
	end
	if r.airMod then r.airMod = nil if CombatUtil and r.hum then pcall(CombatUtil.clearMod, r.hum, "roo_air") end end
	if r.char and r.char.Parent then r.char:SetAttribute("RooJump", nil) end
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	release(r)
end
Web.stop = stop
local function still(r)
	return active[r.player] == r and not r.released and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
local function doZip(player, r, dir, p)
	local root, hum, char = r.root, r.hum, r.char
	local B = root.Position
	local face = CFrame.lookAt(Vector3.new(), dir)
	r.ao.CFrame = face
	-- the crouch: a squash, a puff of dust under his feet and the spring sound
	soundAt(root, SND.boing, 1.0, 0.85)
	pcall(function() wEvent:FireAllClients("crouch", player, B) end)
	local g0 = B - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(g0, 2, 14, 0.3, WEB)
	puff(g0 + Vector3.new(0, 0.4, 0), 14, 12)
	local t0 = now()
	while now() - t0 < 0.14 do if not still(r) then return end r.ap.Position = B - Vector3.new(0, 0.6 * (now() - t0) / 0.14, 0) task.wait() end
	-- the yank
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	pcall(function() wEvent:FireAllClients("zip", player, B, p.land) end)
	local path = p.path
	local T = math.clamp(path.total / CFG.ZIP_SPEED, CFG.T_MIN, CFG.T_MAX)
	local tStart = now()
	local flipped = false
	while true do
		if not still(r) then return end
		local u = math.clamp((now() - tStart) / T, 0, 1)
		local e = u < 0.5 and 2 * u * u or 1 - (-2 * u + 2) ^ 2 / 2 -- ease in-out: slow start, whip through the bottom, ease onto the top
		e = 0.75 * e + 0.25 * u
		local pos = pathAt(path, e * path.total)
		r.ap.Position = pos
		-- the last third: a front flip over the edge, the web lets go
		if u > 0.4 and u < 0.75 then
			local f = math.clamp((u - 0.4) / 0.35, 0, 1)
			r.ao.CFrame = face * CFrame.Angles(-math.pi * 2 * (f * f * (3 - 2 * f)), 0, 0) -- a front flip at the top of the bound
		elseif false then
			if not flipped then flipped = true end
			local f = math.clamp((u - 0.68) / 0.3, 0, 1)
			r.ao.CFrame = face * CFrame.Angles(-math.pi * 2 * (f * f * (3 - 2 * f)), 0, 0)
		else
			r.ao.CFrame = face
		end
		if u >= 1 then break end
		task.wait()
	end
	local L = p.land
	r.ap.Position = L
	r.ao.CFrame = face
	local t1 = now()
	while now() - t1 < 0.2 and (root.Position - L).Magnitude > 1 do task.wait() if not still(r) then return end end
	pcall(function()
		if (root.Position - L).Magnitude > 1 then root.CFrame = CFrame.new(L) * face end
		root.AssemblyLinearVelocity = Vector3.new() root.AssemblyAngularVelocity = Vector3.new()
	end)
	-- held still on the spot for a beat so he doesn't skid off (the Phoenix v435 lesson), then handed back
	local t2 = now()
	while now() - t2 < 0.12 do if not still(r) then return end r.ap.Position = L task.wait() end
	release(r)
	active[player] = nil
	local g = L - Vector3.new(0, CFG.FEET - 0.1, 0)
	-- the STOMP: two dust shockwaves, a ring of dust, ground cracks, rocks kicked up, a thud
	ring(g, 3, 34, 0.45, WEB)
	task.delay(0.07, function() ring(g + Vector3.new(0, 0.1, 0), 2, 20, 0.4, RED) end)
	puff(g + Vector3.new(0, 0.6, 0), 30, 22)
	for i = 1, 6 do
		local a = math.rad(i * 60 + math.random(-12, 12))
		local len = 5 + math.random() * 4
		local mid = g + Vector3.new(math.cos(a), 0, math.sin(a)) * (len * 0.5 + 1) + Vector3.new(0, 0.06, 0)
		local c = anchored("RooCrack", Vector3.new(len, 0.12, 0.45), CFrame.lookAt(mid, mid + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0), BLUE, 0.1, nil, Enum.Material.Slate)
		TweenService:Create(c, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(c, 1.5)
	end
	for i = 1, 8 do
		local rock = Instance.new("Part") rock.Name = "RooRock" rock.Size = Vector3.new(0.6, 0.5, 0.6) * (0.7 + math.random() * 0.8)
		rock.Material = Enum.Material.Slate rock.Color = BLUE rock.CanCollide = false rock.CanQuery = false rock.CanTouch = false rock.CastShadow = false rock.Massless = true
		rock.CFrame = CFrame.new(g + Vector3.new(0, 0.6, 0)) rock.Parent = fxFolder
		local a = math.rad(i * 45 + math.random(0, 20))
		rock.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 18, 26 + math.random() * 10, math.sin(a) * 18)
		pcall(function() rock:SetNetworkOwner(nil) end)
		Debris:AddItem(rock, 1.2)
	end
	soundAt(root, SND.boing, 0.8, 1.2)
	soundAt(root, SND.stomp, 1.0, 0.6)
	pcall(function() wEvent:FireAllClients("land", player, L) end)
	for _, m in ipairs(fighters(char)) do
		local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - L).Magnitude <= CFG.BUMP_R then
			if push(mr, unitFlat(mr.Position - L, dir), CFG.BUMP_POWER, CFG.BUMP_LIFT, char) then r.hits = (r.hits or 0) + 1 puff(mr.Position, 6, 8) end
		end
	end
	return true
end
-- ===== Nov 10 2026: the SUPER JUMP (task 97204762) =====
local function ceilingY()
	local arena = Workspace:FindFirstChild("Arena")
	local b = arena and arena:FindFirstChild("ArenaBarrier")
	local c = b and b:FindFirstChild("Ceiling")
	if c and c:IsA("BasePart") then return c.Position.Y - c.Size.Y * 0.5 end
	return CFG.CEIL_Y
end
-- the launch speed from this height: the full jump unless its top would come within CEIL_MARGIN of the ceiling
local function jumpSpeed(fromY)
	local g = math.max(Workspace.Gravity, 1)
	local function apexOf(v) return v * CFG.PUSH_T + v * v / (2 * g) end
	local v = CFG.JUMP_V
	local room = ceilingY() - CFG.CEIL_MARGIN - fromY
	if apexOf(v) > room then
		-- solve v*T + v^2/2g = room for v
		local a, b, c = 1 / (2 * g), CFG.PUSH_T, -math.max(room, 8)
		v = (-b + math.sqrt(b * b - 4 * a * c)) / (2 * a)
	end
	return v, apexOf(v)
end
Web.ceilingY, Web.jumpSpeed = ceilingY, jumpSpeed
local function switchOn(name) local v = RS:FindFirstChild(name) return not (v and v:IsA("BoolValue") and v.Value == false) end
-- the STOMP where he lands (same look and numbers as the Kangaroo Bound landing)
local function stompAt(player, r, L, dir)
	local char = r.char
	local g = L - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(g, 3, 34, 0.45, WEB)
	task.delay(0.07, function() ring(g + Vector3.new(0, 0.1, 0), 2, 20, 0.4, RED) end)
	puff(g + Vector3.new(0, 0.6, 0), 24, 22)
	for i = 1, 6 do
		local a = math.rad(i * 60 + math.random(-12, 12))
		local len = 5 + math.random() * 4
		local mid = g + Vector3.new(math.cos(a), 0, math.sin(a)) * (len * 0.5 + 1) + Vector3.new(0, 0.06, 0)
		local c = anchored("RooCrack", Vector3.new(len, 0.12, 0.45), CFrame.lookAt(mid, mid + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0), BLUE, 0.1, nil, Enum.Material.Slate)
		TweenService:Create(c, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(c, 1.5)
	end
	soundAt(r.root, SND.boing, 0.8, 1.2)
	soundAt(r.root, SND.stomp, 1.0, 0.6)
	pcall(function() wEvent:FireAllClients("land", player, L) end)
	for _, m in ipairs(fighters(char)) do
		local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - L).Magnitude <= CFG.BUMP_R then
			if push(mr, unitFlat(mr.Position - L, dir), CFG.BUMP_POWER, CFG.BUMP_LIFT, char) then r.hits = (r.hits or 0) + 1 puff(mr.Position, 6, 8) end
		end
	end
end
Web.stompAt = stompAt
local function doSuperJump(player, r)
	local root, hum, char = r.root, r.hum, r.char
	local B = root.Position
	local vy, apex = jumpSpeed(B.Y)
	r.vy, r.apex, r.fromY, r.ceilY = vy, apex, B.Y, ceilingY()
	local rp = rayParams(char)
	local okG, hitG = pcall(function() return Workspace:Raycast(B, Vector3.new(0, -(CFG.FEET + 1.6), 0), rp) end)
	r.fromGround = okG and hitG ~= nil
	char:SetAttribute("RooJump", true)
	-- the launch: the spring sound, a dust ring + puff under his feet (only if he jumped off something)
	soundAt(root, SND.boing, 1.0, 0.85)
	pcall(function() wEvent:FireAllClients("crouch", player, B) end)
	if r.fromGround then
		local g0 = B - Vector3.new(0, CFG.FEET - 0.1, 0)
		ring(g0, 2, 16, 0.32, WEB)
		puff(g0 + Vector3.new(0, 0.4, 0), 12, 14)
	end
	-- straight up only (MaxForce on Y): left/right stays his own steering.
	-- Real client R1 (Nov 10): a 0.1 s BodyVelocity made on the SERVER never moved him (his own client owns his body and got the
	-- create + destroy in the same frame). Now HIS client makes the lift itself (0.4 s at vy, KangarooClient "superjump") and says
	-- "jumped"; only when that answer doesn't come within ACK_WAIT does the server push him (same 0.4 s lift) as a fallback.
	r.ack = false
	acks[player] = r
	local okC = pcall(function() wEvent:FireClient(player, "superjump", player, vy, CFG.PUSH_T) end)
	task.delay(okC and CFG.ACK_WAIT or 0, function()
		if r.ack or r.released or not root.Parent then return end
		r.fallback = true
		local bv = Instance.new("BodyVelocity") bv.Name = "RooJumpBV" bv.Velocity = Vector3.new(0, vy, 0) bv.MaxForce = Vector3.new(0, 1e6, 0) bv.P = 1e4 bv.Parent = root
		r.bv = bv
		Debris:AddItem(bv, CFG.PUSH_T)
	end)
	if CombatUtil and pcall(CombatUtil.setMod, hum, "roo_air", { mult = CFG.AIR_MULT }, CFG.MAX_AIR) then r.airMod = true end
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	pcall(function() wEvent:FireAllClients("zip", player, B, B + Vector3.new(0, apex, 0)) end)
	local tStart = now()
	r.topY = B.Y
	while true do
		task.wait(0.05)
		if not still(r) then return false end
		local t = now() - tStart
		if root.Position.Y > r.topY then r.topY = root.Position.Y end
		if t > CFG.MAX_AIR then return false end
		if root.Position.Y < waterLine() + 1 then return false end
		-- landed = falling/still AND (he really went up first, or long enough that the lift clearly never came)
		if t > CFG.MIN_AIR and root.AssemblyLinearVelocity.Y < 4 and (r.topY > r.fromY + CFG.RISE_MIN or t > CFG.ACK_WAIT + CFG.PUSH_T + 0.6) then
			local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -(CFG.FEET + 1.6), 0), rp) end)
			if ok and hit then r.landAt = Vector3.new(root.Position.X, hit.Position.Y + CFG.FEET, root.Position.Z) break end
		end
	end
	r.airTime = now() - tStart
	r.landed = true
	release(r)
	active[player] = nil
	if switchOn("KangarooStomp") then
		stompAt(player, r, r.landAt, unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1)))
	else
		pcall(function() wEvent:FireAllClients("land", player, r.landAt) end)
	end
	return true
end
Web.doSuperJump = doSuperJump
local function pressJump(player, char, root, hum)
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd)
	local r = { player = player, char = char, root = root, hum = hum, fx = {}, jump = true }
	active[player] = r
	local ok, err = pcall(doSuperJump, player, r)
	if not ok then warn("[KangarooServer] super jump: " .. tostring(err)) end
	if active[player] == r then stop(player, "end") end
	release(r)
	Web.last = r
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	if switchOn("KangarooSuperJump") then return pressJump(player, char, root, hum) end -- Nov 10: the plain super jump (above)
	local a = aimOf[player]
	local dir = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local p = plan(char, root.Position, dir)
	if not p then fail(player, "No pillar to jump to!") return end
	dir = unitFlat(p.land - root.Position, dir)
	Web.lastPlan = p
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "BOUND" for the whole cooldown)
	local r = { player = player, char = char, root = root, hum = hum, fx = {} }
	local att = Instance.new("Attachment") att.Name = "RooAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "RooAP" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att ap.RigidityEnabled = true ap.Position = root.Position ap.Parent = root
	local ao = Instance.new("AlignOrientation") ao.Name = "RooAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = root.CFrame - root.Position ao.Parent = root
	r.att, r.ap, r.ao = att, ap, ao
	pcall(function() root:SetNetworkOwner(nil) end)
	hum.AutoRotate = false
	char:SetAttribute("RooBound", true)
	active[player] = r
	local ok, err = pcall(doZip, player, r, dir, p)
	if not ok then warn("[KangarooServer] zip: " .. tostring(err)) readyAt[player] = nil fail(player, "Bound failed, try again!") end -- v572 (Gritz): refund if the bound errors
	if active[player] == r then stop(player, "end") end
	release(r)
	Web.last = r
end
Web.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "KangarooBound", 8, 1) then return end -- (Tab, Oct 31 sweep) same limit as Flash / Swimmer
		task.spawn(press, player)
	end)
end
wEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "jumped" then
		local r = acks[player]
		if r and not r.released then
			r.ack = true r.ackAt = now()
			if r.bv then pcall(function() r.bv:Destroy() end) r.bv = nil r.lateAck = true end -- his own lift came late: drop the fallback so it isn't doubled
		end
		acks[player] = nil
		return
	end
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (Tab, Nov 10 code health) inf/huge aim rejected, same as Builderman/Web Shooter (the client sends the camera LookVector, |x|,|z| <= 1)
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil acks[player] = nil end)
print("[KangarooServer] Ready")
````

## s0188-part-1

Path: `ServerScriptService/KeyboardWarriorServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `b96fbab23becc33c1ff326cb0808baad0b93698dbf4c5799124f75a6f73be561`.

````lua
-- KeyboardWarriorServer (Tab, SOP Test). v(Nov 9 2026, task b298affa) - the owner 8:02 AM: "for keyboard warrior remove the whole caps
-- lock ability, her only ability should be whenever she walks in the air the key caps appear to save her ... players can click it if
-- they are in the air with the key caps and they wanna get rid of it, when they aren't using that the ability should be locked."
-- CAPS LOCK (the giant key shot) is DELETED. Her blessing is the key caps (ServerScriptService.AirWalk, passive). Her button is
-- "DROP KEYS": it works only while she is in the air standing on key caps (AirWalking) and lets them fall away (AirWalk:drop).
-- Any other time the button shows LOCKED: the blessing buttons (KitAbilityUI / SOPActionHUD, untouched) draw a full wipe with a
-- word when UseKitAbility sends (kit, seconds, failMsg, label); LOCKED = a long labelled wipe, open = 0 s. failMsg = true (not a
-- string) means no toast and no cast sound (SOPKitSoundFeel skips any failMsg). A locked press never leaves the button.
-- ROLLBACK: SOP Test v881.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local KIT = "Keyboard Warrior"
local LOCK_SECONDS = 1e4
local LOCK_LABEL = "LOCKED"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local AirWalk = require(SSS:WaitForChild("AirWalk", 10))
local abilityRemote = RS:WaitForChild("UseKitAbility", 30)

local sent = {} -- player -> "locked" | "open" (what her buttons were last told)
local function kitOf(player) local ok, k = pcall(function() return KitManager:getKitName(player) end) return ok and k or nil end
local function want(player)
	if kitOf(player) ~= KIT or player:GetAttribute("InRound") ~= true then return nil end
	if player:GetAttribute("AirWalking") == true and AirWalk:isActive(player) then return "open" end
	return "locked"
end
local function tell(player, state)
	if not abilityRemote then return end
	if state == "locked" then
		pcall(function() abilityRemote:FireClient(player, KIT, LOCK_SECONDS, true, LOCK_LABEL) end)
	else
		pcall(function() abilityRemote:FireClient(player, KIT, 0, true) end) -- open / cleared (0 s = no wipe)
	end
end
local function sync(player, force)
	if not player.Parent then return end
	local w = want(player)
	if w == nil then
		-- not her (or not in a round): clear a lock we left on the buttons, once
		if sent[player] == "locked" then tell(player, "clear") end
		sent[player] = nil
		return
	end
	if force or sent[player] ~= w then
		sent[player] = w
		tell(player, w)
	end
end

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if kitOf(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
		if AirWalk:isActive(player) then AirWalk:drop(player) end -- only in the air on key caps; otherwise nothing
		task.defer(sync, player)
	end)
end

local function hook(player)
	for _, a in ipairs({ "AirWalking", "InRound", "CurrentKit" }) do
		player:GetAttributeChangedSignal(a):Connect(function() task.defer(sync, player) end)
	end
	player.CharacterAdded:Connect(function() task.delay(0.5, sync, player, true) end)
	task.delay(1, sync, player, true)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) sent[player] = nil end)
-- a light re-send every 3 s for a Keyboard Warrior in a round (a button that loaded late still gets the right state)
task.spawn(function()
	while true do
		task.wait(3)
		for _, p in ipairs(Players:GetPlayers()) do
			if sent[p] ~= nil or want(p) ~= nil then pcall(sync, p, want(p) ~= nil) end
		end
	end
end)
print("[KeyboardWarriorServer] Ready (key caps + DROP KEYS button)")
````

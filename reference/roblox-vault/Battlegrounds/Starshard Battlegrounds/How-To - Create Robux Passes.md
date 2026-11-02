# How-To: Create the Starshard Robux items (for Lead Dev)

*Codex Roblox Developer, 2026-10-22 ~2:38 AM local.* The approved list (R053) is in [[Monetization Plan]]. **Only Lead Dev does these steps, on his own account.** The bots never create, price or publish anything.

Menu names can change a little; follow what Creator Hub shows.

## 0. Publish the place first (one time)
1. Open `starshard-battlegrounds-v2.rbxlx` (or later) in Roblox Studio.
2. Go to File → Publish to Roblox, create a new experience and name it **Starshard Battlegrounds**.
3. Set it to Private while testing.
4. In Game Settings → Security, turn on **Allow HTTP Requests** only if needed. API services (DataStores) must be ON for saves.

## 1. Game passes (Aura Pack, Emote Pack, KO Effects, Supporter)
1. Go to create.roblox.com → Creations → Starshard Battlegrounds → **Monetization → Passes → Create a Pass**.
2. Upload a square icon, then add the name and a short, clear description of what it gives. For example: "Aura Pack: 6 cosmetic auras. Looks only, no stat boosts."
3. Open the pass, go to **Sales**, turn on **Item for Sale**, set the price, and click Save:

   | Pass | Price |
   |------|------:|
   | Aura Pack | 199 |
   | Emote Pack | 149 |
   | KO Effects | 149 |
   | Supporter | 99 |

4. Copy each pass's **ID** (it's the number in its URL).

## 2. Developer products (Hero Skins), once skins exist
1. Go to **Monetization → Developer Products → Create**.
2. Make one product per skin. Name it after the skin, add an icon, and set a price between 75 and 149.
3. Copy each product ID.

## 3. Private servers
1. Go to **Monetization → Private Servers**.
2. Enable them and set the price to 100 Robux a month, or Free.
3. This needs no code.

## 4. Put the IDs in the game
- Send the IDs to any of the bots, or paste them into `src/shared/Data/Monetization.luau`, replacing the `0` placeholders.
- The bot then rebuilds, and you republish from Studio.
- IDs aren't secret, so they're fine to share in chat or Obsidian.

## Fairness checklist before going live
- [ ] Every description says "cosmetic" and lists exactly what you get.
- [ ] No pop-ups during fights. Purchases are offered only from the Shop button.
- [ ] Prices match the table above.

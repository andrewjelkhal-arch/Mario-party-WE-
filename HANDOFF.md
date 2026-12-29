# Agent Handoff: "Capitalist Party" Game — Research → Prototype → Build

> **You are picking up an in-progress project.** Read this whole file first, then `MARKET_ANALYSIS.md` and `CONCEPT_DEEP_DIVE.md` in this repo. This file is the source of truth for what's been decided, what's still open, and what to do next.

- **Repo:** `andrewjelkhal-arch/Mario-party-WE-`
- **Working branch:** `claude/capitalist-party-game-analysis-9x80ca`. Develop and push here. Don't push to the default branch, and don't open a PR unless the user asks.
- **Handoff written:** late December 2026. Research below dates from Nov 7–8, 2026. **Anything time-sensitive (competitor launches, player counts) must be re-checked before you rely on it.**
- **Owner:** the user (game designer / founder). Decisions marked **[USER]** are theirs. Ask before changing them.

---

## 0. TL;DR for the incoming agent

1. **The idea:** an online 2–8 player party board game. **Buy property on a loop board** (Monopoly-style), **land on spaces that trigger minigames** (Mario Party-style), and **bet in-game money on who wins**. Property owners act as **"the house"** for minigames played on their block.
2. **The verdict so far:** worth pursuing as a **staged bet**, not a sure thing. The market is real (Machine Party and Gamble With Your Friends each sold 1M+ copies in 2026), but each separate piece of the idea already exists. **The unique hook is the landlord-as-house mechanic. Lead with it.**
3. **Your job, in order:**
   - **A. Update research.** Check how **WE'RE ALL IN!** (closest competitor, launched Nov 20, 2026) did, and refresh the comparable-game data (§6).
   - **B. Build a playable online prototype** of the core loop with 3 minigames (§8, Phase 1).
   - **C. Then expand toward Early Access**, gated by the kill criteria (§9).
4. **Don't:** copy Monopoly branding or board trade dress, use other games' names or assets in minigames, add real-money gambling, or build 40 minigames before the core loop is proven fun.

---

## 1. The user's vision (preserve this)

From the user, close to their own words:

- "Buy property like Monopoly, then trigger a bonus game like Mario Party."
- "Wager money on who's gonna win and stuff like that."
- "Bets in the game, maybe who will roll a higher dice combo over the next few rolls."
- Minigames should be "unique and fun and clumsy."
- **2–8 players**, plus a **Duo mode**, with some minigames automatically duo.
- Target content: **~30 solo minigames + ~10 duo minigames** (eventually).
- Minigames are **inspired by the 30–50 most popular games of the last ~15 years**: "not rips but inspiration." The user's examples: a 360-no-scope game, a Griffball/Infection-style mode (Halo), a Minecraft-style "mine a diamond first starting from nothing" race.
- Board: Monopoly-like "with some more ZEST." You invest in properties to make money. You might get **a cut of the gambling on your block** when people bet on who'll win.
- **Simple loop:** roll dice → land → buy it, or someone already owns it → an event triggers (some quirky random events, some minigames like Mario Party) → **the owner of that block gets money or an advantage**, and *chooses* between taking a % of the betting money and competing with an advantage.

---

## 2. Decisions made so far

| # | Decision | Why | Status |
|---|---|---|---|
| D1 | Pursue as a staged bet with kill gates | Median Steam game made $249 gross in 2025; outcomes are lottery-shaped | Agreed in analysis |
| D2 | **Hook = "Own the block. Rig the game. Take the house cut."** | The only element with no existing competitor found | Recommended, pending [USER] confirmation |
| D3 | **Don't use the Monopoly board, names or look**: an original loop board with original districts, cards and corners | Hasbro trademark and trade-dress risk; mechanics (roll/buy/rent) are free to use | Recommended, firm on legal grounds |
| D4 | **No player elimination**, hard round cap (10–15 rounds), 30–45 min matches | Monopoly's pacing kills party games and streams | Recommended |
| D5 | **12–15 minigames at launch** (~10 free-for-all + 3–5 duo), expanding to 30–40 via updates | Machine Party hit 1M copies with 15; each minigame takes 2–6 weeks | Recommended, [USER] wants 40 eventually |
| D6 | Minigames riff on **genres/modes**, never named franchises or their assets | Legal, and a more durable identity | Recommended, firm on legal grounds |
| D7 | Betting presented as **sports book / stock market / bookie**, not casino slots or roulette | Simulated casino gambling = PEGI 18 on consoles | Recommended |
| D8 | **In-game currency only. Never sell randomized items for real money** | Legal and ratings (PEGI 16+ for paid loot boxes from mid-2026) | Firm |
| D9 | Launch price around **$7.99**, possibly with a 4-pack | Matches the price band of 2024–26 social hits | Recommended |
| D10 | One main bet per minigame (10-second UI); dice prop bets are occasional "side market" events | Avoid overloading new players with betting choices | Recommended |

---

## 3. Game design spec v0.1 (build to this, tune numbers in playtest)

All numbers are **placeholders to tune**. Put them in a single config file.

### 3.1 Match structure
- Players: 2–8, online. Free-for-all, or **Duo mode** (teams of 2 share a wallet).
- Length: **12 rounds** by default (config 8–15). Target 30–45 min with 8 players.
- Win condition: highest **net worth** at the end (cash + property value + upgrades). **No elimination.**
- Start cash: 1,500 (placeholder).

### 3.2 Board
- Original loop board of about **32 spaces**: 8 themed **districts × 3 lots** = 24 lots, plus 4 corners and 4 event spaces. Use original names and themes ("Crypto Alley," "Strip Mall," "Hedge Fund Heights"…).
- Corners (original, not Monopoly's): **Payday** (start), **Audit** (lose a turn or pay a fine), **Market Floor** (trigger a stock/side-bet event), **Bailout** (catch-up money for the poorest player).
- Owning all 3 lots in a district = **monopoly bonus** (rent ×2, higher house cut).
- Upgrades: 3 levels per lot. Each level raises rent and the **house cut %**.

### 3.3 Turn flow
1. **Roll and move.** Fast animation (≤3 s). Players who aren't moving can place side bets during it.
2. **Resolve the landing:**
   - **Empty lot:** buy it (10 s timer) or pass. A pass can trigger a quick auction (optional, behind a config flag).
   - **Own lot:** upgrade it.
   - **Someone else's lot → RENT DUEL:**
     - The lander chooses **pay rent**, or **challenge**: a 1v1 minigame, **double or nothing** on the rent.
     - If challenged, the **landlord chooses:**
       - 🏦 **TAKE THE HOUSE CUT:** a substitute (bot or random player) plays the duel for them. The landlord sits out and earns X% of all bets placed (default 10%, +5% per upgrade level).
       - 🎯 **PLAY RIGGED:** the landlord plays the duel with an advantage (head start, extra life, bigger hitbox for the opponent…).
     - **Everyone else bets** on the winner (pari-mutuel pool, 10 s betting window).
   - **Event space:** a quirky random event card (market crash, tax audit, bribe, swap two lots, lightning sale, bounty on the leader).
3. **End of round: an all-player minigame** (free-for-all, or 2v2 in Duo mode). It's held in the district with the most upgrades, and **that district's owner(s) take the house cut** on the bets for it.

### 3.4 Betting rules
- **Pari-mutuel pool:** payouts split among winning bettors in proportion to their stakes, minus the house cut.
- Bet limits: minimum 10, maximum 25% of the bettor's current cash. Players in the minigame can't bet against themselves. **In Duo mode you *can* bet against your own partner** (an intentional source of drama).
- **Dice prop bets** ("over/under on the next 3 rolls," "who rolls the higher combo"): only on Market Floor events or once every N rounds, with small stakes.
- Broke players get a **loan** (bet on credit, repaid at 20% interest) or become a **debt collector** (they earn by taxing the leader). They never sit out.

### 3.5 Catch-up / anti-snowball
- A bounty on the leader: beating them in a duel pays a bonus.
- Bailout corner and market-crash events hit the richest player hardest.
- The house-cut cap is configurable.

### 3.6 Duo mode
- Teams of 2 share a wallet. Some minigames are automatically 2v2.
- Team-only events: "carry" (one partner plays for both), "blame" (a partner's loss costs both).

---

## 4. Minigame list v1 (launch candidates)

Rules for every minigame:
- **30–90 seconds** long.
- Same simple controls (move + 1–2 buttons).
- Readable to a stream viewer in under 2 seconds.
- **Original names and art. No franchise names, characters, UI or sounds.**
- Each must work both as a 1v1 Rent Duel and as a free-for-all where it makes sense.

| # | Working name (original) | Riffs on (genre/mode, for internal reference only) | Format |
|---|---|---|---|
| 1 | **No-Scope Showdown** | Twitch-shooter trickshots, only spin-shots count | 1v1 / FFA |
| 2 | **Patient Zero** | Infection mode: one infected, survivors run | FFA |
| 3 | **Gem Rush** | Voxel mining race: small pre-built cave, 60 s, first to the gem wins, tunnels collapse | 1v1 / FFA |
| 4 | **Shrinking Circle** | 60-second battle royale, the zone closes fast | FFA |
| 5 | **Fumble Ball** | Sports mode played with melee weapons (bomb-ball, carry it to score) | 2v2 |
| 6 | **Extraction Panic** | Grab loot, reach the exit before the timer ends, steal others' bags | FFA |
| 7 | **Wobble Kart** | One-lap physics kart race with items | FFA |
| 8 | **Imposter Audit** | Social deduction lite: one player is secretly sabotaging | FFA (5+) |
| 9 | **Tower Defense, but You're the Creeps** | One player places towers, the others run the gauntlet | 1vX |
| 10 | **Rhythm Shove** | Hit the beats while opponents shove you | FFA |
| 11 | **Stock Ticker Sprint** | Platformer on a moving price chart; stay above the line | FFA |
| 12 | **Hostile Takeover** | Arena brawl: knock rivals off a shrinking office tower | 1v1 / FFA |
| 13 | **Two-Seater** | Duo co-op: one steers, one shoots | 2v2 |
| 14 | **Trust Fall** | Duo: carry your partner across a hazard course (ragdoll physics) | 2v2 |
| 15 | **Bribe or Bluff** | Bluffing card round: bid hidden amounts (Liar's Bar tension) | FFA |

Phase 1 needs only **3** of these: suggested **#12 Hostile Takeover** (brawler), **#3 Gem Rush** (race), **#13 Two-Seater** (duo). The [USER] may swap these.

The remaining ~25 ideas toward the user's 30+10 target come in later phases. Draw them from genres popular over the last 15 years (battle royale, extraction, social deduction, soulslike boss, roguelike, sandbox crafting, hero shooter, rhythm, horror co-op, physics party, card battler, auto-battler). **Research task R4** builds this list.

---

## 5. Legal and ratings guardrails (non-negotiable)

- ❌ No "Monopoly," Chance/Community Chest, Go to Jail, Free Parking, original street names, the mascot, or that board's look (color bands, corner art, layout).
- ❌ No franchise names (Halo, Griffball, Minecraft, Call of Duty, Fortnite…), characters, logos, signature art styles, sounds or UI in minigames. Modes and mechanics are fine.
- ❌ No real-money gambling, cash-out, or paid randomized items.
- ✅ Original theme: **cutthroat Wall Street / capitalism satire**.
- ✅ Keep casino imagery minimal (bookie / stock-exchange framing).
- ✅ Online safety: report and block, plus mute controls (PEGI's 2026 rules treat unrestricted communication without safeguards as PEGI 18).
- Recommend that the user gets an **IP attorney review** before the Steam page goes public. You aren't a lawyer: flag risks, don't clear them.

---

## 6. Research tasks (do these first, keep it short)

Save findings in `research/` and update the tables in `MARKET_ANALYSIS.md` and `CONCEPT_DEEP_DIVE.md` if numbers changed. Cite sources and label tracker estimates as estimates.

| ID | Task | Why it matters | Output |
|---|---|---|---|
| **R1** | **WE'RE ALL IN!** (Blast Furnace Games / Black Lantern Collective; Steam app 4183130; launched Nov 20, 2026): peak and current CCU, review score and count, estimated sales, top positive and negative review themes, which streamers played it, whether it has any board or property layer | Closest competitor (betting on friends in minigames). Its result is our best demand signal for the betting layer | `research/were-all-in.md` + a one-paragraph "what this means for us" |
| **R2** | Refresh comps: Machine Party, Gamble With Your Friends, Pummel Party, Liar's Bar, Fortune Avenue (did it leave Early Access?), LEGO Party | Trends since Nov 2026 | Update the tables |
| **R3** | Scan for any new game announced since Nov 2026 combining **property board + minigames + betting** | Are we still first with the landlord/house mechanic? | `research/new-entrants.md` |
| **R4** | Build the long list of 40 minigame concepts from popular genres/modes 2010–2026, each as: original name, the mode it riffs on, a 1-line rule, 1v1/FFA/2v2, and an estimated build cost (S/M/L) | Feeds the content roadmap | `design/minigame-backlog.md` |
| **R5** | Netcode/engine fact-check: Steamworks networking (Steam Datagram Relay), lobbies, and the current best options for Godot 4 (GodotSteam) or Unity (Netcode for GameObjects / FishNet / Mirror) | Phase 2 engine decision | `research/tech-options.md` |

Note: earlier in this project, fetches to `store.steampowered.com` and some news sites failed because of the network. WebSearch worked. If a fetch fails, use search results, or ask the user to allow the host.

---

## 7. Tech approach

**Phase 1 (prototype): browser-based**, so it can be built and tested in a cloud container and playtested by sending friends a link:
- **TypeScript** throughout.
- **Server:** Node + **Colyseus** (authoritative rooms, lobby/room codes, reconnection), or a similar authoritative WebSocket server.
- **Client:** **Phaser 3** (2D) for the board and minigames. Keep the art as placeholder shapes.
- **Shared:** game rules and economy as pure, deterministic, unit-tested functions (`/shared`). The server is authoritative for money, bets and dice; clients only send inputs.
- **Bots:** simple AI players so 1 human can test 8-player flows.
- Deploy: a static client host plus one small Node host for the server (ask the [USER] which host and account to use; don't create accounts on your own).

**Phase 2 (production): engine decision [USER] at Gate G2.** The default recommendation is to choose between **Godot 4 + GodotSteam** and **Unity + Steamworks.NET**, based on R5. Port the proven rules from `/shared` (keep them engine-agnostic and data-driven).

Suggested repo layout for Phase 1:
```
/shared     rules, economy, betting math, config (pure TS + tests)
/server     Colyseus rooms: lobby, match, minigame sub-states
/client     Phaser scenes: lobby, board, betting UI, minigames/*
/design     GDD notes, minigame backlog, tuning sheets
/research   market and competitor notes
```

---

## 8. Build plan

### Phase 0: setup (≤1 day)
- Scaffold the monorepo above, plus lint, typecheck and a test runner (Vitest).
- `/shared/config.ts` holds every tunable number from §3.
- CI-style checks run locally: `npm test`, `npm run typecheck`.

### Phase 1: core loop prototype ("fun test") (about 6–8 weeks of human-equivalent work)
Must-haves:
- [ ] Lobby with room code, 2–8 players, bots to fill seats, Duo toggle.
- [ ] Board with ~32 spaces, dice, movement, buy/pass, upgrades, rent.
- [ ] **Rent Duel** flow: pay or challenge → landlord picks House Cut or Rigged → 10 s betting window → minigame → pari-mutuel payout.
- [ ] End-of-round all-player minigame with the district owner taking the house cut.
- [ ] Event deck (6–10 cards) and the 4 corners.
- [ ] 3 minigames (§4), networked and server-validated.
- [ ] 12-round cap, net-worth scoreboard, end screen with "biggest betting win," "most rent dodged" and similar awards (clip bait).
- [ ] Reconnect after disconnect. AFK timers on every decision.
- [ ] Unit tests for the economy and betting math (pool split, house cut, loans, caps).

Exit criteria (**Gate G1**, judged by the [USER] with real playtests):
- In ≥3 of 5 sessions, players ask for another match without prompting.
- At least one clip-worthy moment per match.
- 8-player matches finish in ≤45 min.

### Phase 2: vertical slice + Steam page (+2–3 months)
- Engine decision. Port or rebuild. Original art direction.
- 8–10 minigames. Trailer. Steam page live (the [USER] owns the Steamworks account and the $100 fee).
- Playable demo for Steam Next Fest.

### Phase 3: Early Access (+4–6 months)
- 12–15 minigames, 2 boards, polish, streamer mode (hides room codes), optional audience voting.
- Workshop or custom rules later.

---

## 9. Go / no-go gates (from `MARKET_ANALYSIS.md`)

| Gate | Pass criteria | If it fails |
|---|---|---|
| G1: fun test | Above (Phase 1 exit) | Rework the core loop once, then kill |
| G2: market signal | **≥5–7K Steam wishlists** within ~60–90 days of the page going live, before Next Fest | Re-pitch the hook and art; kill if <2K |
| G3: creator signal | ≥10–20 mid-size creators play the demo unpaid; at least one clip well above that creator's average views | Hold the launch and iterate |
| G4: launch readiness | **≥20–30K wishlists** | Delay rather than launch quietly |

---

## 10. Open questions for the user (ask, don't assume)

1. Confirm the hook (D2) and the Rent Duel loop (§3.3). Any changes?
2. Working title? ("Capitalist Party" is a placeholder.)
3. Team size, budget and timeline: solo, or do they have artists and programmers?
4. Is the browser prototype OK for Phase 1, or do they want to start straight in an engine (and which)?
5. Which 3 minigames go in the prototype?
6. Hosting for playtests: which provider and account?
7. Art direction preference (low-poly, cartoon 2D, paper cut-out…)?

---

## 11. Working rules for you, the agent

- Commit small and often with clear messages, and push to the working branch.
- Run the tests and typecheck before every push. Report failures honestly.
- Keep every tunable number in config. Don't hardcode economy values.
- Don't add franchise references, Monopoly trade dress or real-money features, even if asked for "just a joke."
- When research numbers conflict between trackers, show the range and say they're estimates.
- Update this file's §2 (decisions) and §10 (open questions) as the user answers, so the next agent inherits the current state.

---

## 12. Key references (from earlier research)

- WE'RE ALL IN!: <https://store.steampowered.com/app/4183130/WERE_ALL_IN/> · <https://poptopic.com.au/entertainment/games/were-all-lets-you-bet-which-friend/>
- Machine Party (1M in about 2 weeks, Jul 2026): <https://www.gamedeveloper.com/press-release/machine-party-sells-over-500-000-copies-in-its-first-week-reaching-20-000-concurrent-players>
- Gamble With Your Friends (1M in week 1, May 2026): <https://www.gamereactor.eu/the-latest-friendslop-hit-is-here-as-gamble-with-your-friends-sells-a-million-copies-in-less-than-two-weeks-1716843/>
- Fortune Avenue (Monopoly-style + minigames, ~3 avg CCU): <https://gamingonlinux.com/2025/02/fortune-avenue-is-a-hyped-up-fast-paced-chaotic-spin-on-monopoly>
- Pummel Party estimates: <https://raijin.gg/app/880940/Pummel_Party>
- Liar's Bar 100K CCU: <https://gameworldobserver.com/2024/10/21/liars-bar-100k-ccu-steam-curve-animation-turkey-success>
- Steam 2025 revenue distribution (median $249): <https://80.lv/articles/analysts-report-drop-in-game-revenue-on-steam-despite-growing-number-of-releases>
- Wishlist inflation: <https://wnhub.io/news/analytics/item-52409>
- PEGI 2026 changes: <https://www.osborneclarke.com/insights/games-loot-boxes-get-16-plus-age-rating-europe-under-pegi-overhaul>
- Board game IP overview: <https://www.americanbar.org/groups/intellectual_property_law/resources/landslide/archive/not-playing-around-board-games-intellectual-property-law/>

Full source lists are at the bottom of `MARKET_ANALYSIS.md` and `CONCEPT_DEEP_DIVE.md`.

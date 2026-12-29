# What we learned from WE’RE ALL IN!

Checked 29 December 2026. This is desk research. We have not played a purchased copy or interviewed the developer.

**The opportunity.** Property needs to change what happens on screen. Show a landlord deploying a golden parachute after a clean knockout, immediately followed by the other players' winning and losing predictions. Keep backing a player optional, allow a practice round and make the timer and the specific advantage visible before taking a stake. Spectators should know who knocked whom out and how that affected rent. Test high latency and shared screens before commissioning a bigger slate.

| Signal | Observation | Limits |
|---|---|---|
| Launch | [Steam](https://store.steampowered.com/app/4183130/WERE_ALL_IN/) gives 20 Nov 2026, a US list price of $7.99 and 1–8 players. Chips buy stars across duels, team games and free-for-alls. | No property or landlord system described. |
| Peak | [SteamDB](https://steamdb.info/app/4183130/charts/) shows 2,279 on Dec 5. [PureGameStats](https://www.puregamestats.com/game/4183130/were-all-in) gives 2,259 on the same day. | Range 2,259–2,279. Trackers sample at different times. |
| Live | [Valve Web API](https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=4183130) returned 199 at 09:42 UTC. SteamDB snapshot showed a 24h peak of 1,007. | Holiday snapshot. Do not annualize. |
| Reviews | [Steam store](https://store.steampowered.com/app/4183130/WERE_ALL_IN/) displayed 78% positive of 176 overall and 74% of 104 recent. [SteamDB](https://steamdb.info/app/4183130/charts/) tallied 169 positive and 46 negative, or 78.6% of 215. | Different source populations and caches. Use raw proportions, not the tracker’s weighted score. |
| Scale | [PureGameStats](https://www.puregamestats.com/game/4183130/were-all-in) models about 34k copies sold. [SteamDB](https://steamdb.info/app/4183130/charts/) surfaced roughly 51k–61k **owners** across PlayTracker and Gamalytic snapshots. [Developer's Dec 25 update](https://steamcommunity.com/app/4183130/) reports more than 100k people played. | Sales estimates, owner estimates and unique players are different measures. No verified unit sales figure. |
| Creators | [StreamStats category tracking](https://streamstats.io/games/we-re-all-in) includes TheBurntPeanut on Dec 20, Zentreya on Dec 4, KYR_SP33DY on Dec 8 and Apricot on Dec 4. [Developer update](https://steamcommunity.com/app/4183130/) adds Twitch predictions. | Category tracking can include mixed-game streams. Attribution is not evidence of sales, endorsement or payment. |

## Review themes

The [community hub](https://steamcommunity.com/app/4183130/), [published Steam review excerpts](https://store.steampowered.com/app/4183130/WERE_ALL_IN/?curator_clanid=45121870) and [a smaller early review sample](https://worthit.games/games/4183130-were-all-in) suggest the following. They are qualitative signals from a convenience sample, not a ranked survey.

- Friends enjoyed the variety, the quick reversals, the ability to have a stake while spectating and the humor of sabotaging each other. Groups smaller than eight also reported having fun.
- Players complained about host advantage, delayed collisions, stretches without participating and uneven luck. A demo discussion objected to forced wagers. A community post requested couch play.
- The [Dec 16 developer patch](https://steamcommunity.com/app/4183130/) addressed rotation, high-speed pickup detection, punching synchronization, movement lockups and reconnection. This confirms work in those areas. It does not establish that a particular problem persists today.

**Playtest comparison.** Count consecutive games watched, record the longest time without input, compare local versus remote knockouts, reconnect during a live stake and ask each tester to explain the final transfer without help.

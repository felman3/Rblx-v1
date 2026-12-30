# Multiplayer patterns

## Rounds

Run one round per server unless the design needs otherwise. Model it as an explicit state machine on
the server: `Waiting -> Countdown -> Playing -> Results -> Waiting`. Publish the state and the time it
ends as attributes; clients draw their own countdown from `workspace:GetServerTimeNow()`.

- Give each round its own `Cleaner`. Everything the round creates goes in it, and ending the round is
  one call.
- Decide what late joiners do: spectate, join as reinforcements, or wait with something to do.
- Decide what happens at each state when the player count falls below the minimum.
- Pay rewards at one point only, on entering `Results`, from a snapshot of who took part.

## Lobby and match places

Split a lobby from its matches when matches need a fixed roster or a clean server. It costs a loading
screen each way and more to test. If matches are short and forgiving, keep everyone in one place.

- `TeleportService:TeleportAsync(placeId, players, options)` with `ShouldReserveServer` starts a private
  server. Teleports only work in a published game, so they are UNVERIFIED until tested there.
- Save before teleporting, and let the destination load from the data store. Session locking makes the
  second server wait until the first has let go.
- Data passed with a teleport through the client can be forged. Send ids, then look the facts up in a
  memory store on arrival.
- Handle `TeleportInitFailed`: tell the player, and retry with a delay.

Check whether Roblox's built-in matchmaking already does what is needed before writing your own.

## State shared between servers

| Need | Use | Watch out for |
| --- | --- | --- |
| Tell all servers something now | `MessagingService` | Delivery is not guaranteed. Never send currency this way |
| Queues, live leaderboards, shared counters | `MemoryStoreService` | Everything expires. Quota is 64 KB plus 1.2 KB per player for the whole game, and 1,000 + 120 per player requests a minute |
| Anything permanent | Data stores | Write limits; use `UpdateAsync` so two servers cannot overwrite each other |
| Permanent rankings | `OrderedDataStore` | Whole numbers only; refresh every minute or two, not on each change |

One sorted map or queue lives on one partition, which starts to throttle at about 30,000 requests a
minute. Split a busy one into several keys.

## Many players in one server

Player count multiplies everything: characters, remotes, attributes, effects. Before raising the server
size, test with that many clients. Give nearby players detail and distant players less. Send events only
to those who can see them.

## Leaving and rejoining

Players on phones lose connection often. For anything longer than a minute, decide whether a returning
player gets their place back, and keep what is needed to restore it for a few minutes on the server, or
in a memory store if they may land elsewhere.

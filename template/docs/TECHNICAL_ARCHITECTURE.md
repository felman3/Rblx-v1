# Technical architecture

## Shape

```
client: Main ─ Controls ─ ClientNet ──┐ asks          ┌── attributes, notices ─▶ Hud, BeaconView
                                      ▼               │
server: ServerNet (rate, types) ─▶ BeaconService ─▶ BeaconLogic (pure rules, src/shared/Logic)
                                      │
                                      ▼
                         PlayerData (transact, save) ─▶ ProfileStore ─▶ data store
                                      ▲
                         Receipts ◀── ProcessReceipt
```

## Decisions

| Decision | Why | Revisit when |
| --- | --- | --- |
| Rojo manages code; the place holds the world | Code gets review and tests, art keeps Studio's tools | The team stops using Studio for building |
| One remote contract with validation built in | A handler cannot forget to check types or rate | A message needs over about 20 sends a second |
| Attributes for shared state | Late joiners and streaming are handled by the engine | State becomes large or nested |
| ProfileStore, vendored | Session locking is easy to get wrong | It stops being maintained |
| Rules as pure modules | Tested in milliseconds outside Studio | Never |

Add a row for every decision a later session might question.

## Data

Store `PlayerData`, key `User_<UserId>`. Shape and migrations: `src/server/Data/Schema.luau`.
Studio uses an in-memory store unless `ServerStorage` has the attribute `UseLiveData = true`.
Only set it in a separate test game, because Studio shares the live game's data.

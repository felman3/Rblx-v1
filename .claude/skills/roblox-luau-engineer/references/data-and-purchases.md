# Saved data and purchases reference

Limits below are from Roblox's documentation at the end of 2026. Check them with
`lune run tools/rbxdocs search "data store limits"` when they matter.

## Data stores

- One key per player holding one table: `PlayerData`, `User_<UserId>`. Values may be up to 4 MB as JSON;
  keys, store names and scopes up to 50 characters.
- Whole-game limits per minute grow with players online: 300 + 40 per player for reads, 300 + 20 per
  player for writes. `UpdateAsync` uses both.
- Only strings, numbers, booleans and tables with either whole-number or string keys. No mixed keys, no
  gaps, no `Vector3`, no instances. Store ids, and look the rest up.

### Rules that prevent lost progress

1. **Session locking.** One server owns a player's data. Without it, a quick rejoin loads old data on the
   new server, and the old server then overwrites the new.
2. **Never play on defaults after a failed load.** The next autosave would erase the real save. Remove
   the player with a clear message.
3. **Change data in one step.** Take the payment and give the item in the same `transact`.
4. **Version the data** and migrate in small steps. Refuse data from a newer version: that is an old
   server still running during an update.
5. **Save on leaving, regularly, and when the server closes.** ProfileStore does all three.

Studio play tests use the live data of whichever experience is open. The template uses an in-memory
store in Studio for that reason.

Trades between two players change two saves. No API makes that atomic. Keep both players in one server,
apply both changes in memory together, save both, and log a trade id so that support can repair a failure.

### Being asked to delete data

Roblox forwards requests to erase a player's data. Associate the user id with every key
(`profile:AddUserId`), and list every store that holds personal data in the architecture document.

## Developer products

`MarketplaceService.ProcessReceipt` is the only proof of a purchase. Facts that shape the code:

- It is called again for the same purchase after a rejoin, possibly on two servers, and occasionally after
  `PurchaseGranted`. So granting must be safe to repeat, keyed by `PurchaseId`.
- Returning `PurchaseGranted` before the save finishes means a crash takes the player's money and gives
  nothing.
- Unresolved purchases are only retried when the player buys again or rejoins.
- It may be set once, in one server script.

`Receipts` does this: grant and remember the id in one transaction, wait until the data store confirms it,
then answer. Never grant from `PromptProductPurchaseFinished`: it only says that the
prompt closed, not that anything was bought.

### Game passes

Passes are owned for good and have no receipt. Check them on the server when the player joins and when
`PromptGamePassPurchaseFinished` fires.

Since December 2026 a pass can offer a **free trial** lasting one session. During a trial the purchase event fires
as if it had been bought, and `UserOwnsGamePassAsync` returns `true`. So choose the check by what you give:

| Giving | Check |
| --- | --- |
| A benefit for this session (speed, access, a badge over the head) | `UserOwnsGamePassAsync` |
| Anything saved (currency, items, permanent unlocks) | `GetPassOwnershipAsync`, and only if `Owned` is true |

Using the first check for the second row lets a trial player keep the reward for nothing. Both calls can fail:
wrap them, retry with a delay, and do not treat a failure as "does not own".

## Testing

Real purchases in Studio are simulated and cost nothing, which tests the prompt and the grant. A real
purchase in the live game, by the owner, is still needed before launch. Data store behaviour with API
access on should be tried only in a separate test experience.

# Networking reference

## What clients can do

Assume an attacker can call any remote at any time, with any values, thousands of times a second; read
every replicated script and value; move their character anywhere; and trigger any `ProximityPrompt`,
`ClickDetector` or `Touched` event from any distance. They cannot see `ServerStorage` or
`ServerScriptService`, or change what the server holds.

## Argument traps

| Sent | What goes wrong without a check |
| --- | --- |
| `NaN` | Every comparison is false, so `if price > coins then return` lets it through |
| `math.huge`, negative numbers | "Buy -5" adds currency |
| `1.5` of an item | Fractions spread through the economy |
| A table where a string is expected | Errors deep inside a handler, or as a data store key |
| A very long string | Memory, and data store limits |
| An instance the client chose | It may be anywhere, or nil on the server if only the client has it |

`Validate` in the template covers these. Write a range check as `not (value >= min and value <= max)` so
that `NaN` fails.

## Choosing a remote

- `RemoteEvent`: the default. Ordered and reliable.
- `UnreliableRemoteEvent`: positions, effects, anything replaced by the next message. Dropped if larger
  than 1,000 bytes.
- `RemoteFunction`, client to server: only when the client truly needs an answer to continue. Never
  `InvokeClient`: a client that does not answer holds the server's thread forever.

Clients share a budget of roughly 500 requests a second per kind of remote. Design for far less: a few
per second per player.

## Predicting on the client

To feel instant, show the expected result at once and send the request. When the server refuses, undo it
and say why. Predict only what is cheap to undo: button states, sounds, a counter, a swing. Do not predict
rewards.

## Sending less

- Send changes, not whole tables. Send ids, not names.
- Combine many small updates into one per frame or slower.
- Send effects only to players near enough to notice.
- For heavy traffic, use `buffer` or a generator such as Zap. Measure first with the network view of the
  Developer Console.

## Order and timing

Deferred signals (`Workspace.SignalBehavior = Deferred`) run handlers a little later, not inside the line
that fired them. Do not rely on a handler having finished when the next line runs.

An attribute change and a remote sent together may arrive in either order. If the client needs both,
send both in one message.

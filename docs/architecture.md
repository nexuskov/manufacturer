# Core architecture

The RED4ext plugin discovers manifests in filename order at startup and owns process-local catalogue definitions. The scriptable catalogue system checks all declared record variants on player attach. Definitions and availability are separate. Missing records and unsupported requirements leave products unavailable. Discovery errors affect the manifest being loaded. First valid registration wins an identity or record collision.

Series supply product identity, display metadata, game records, assets, balancing, and upgrades. Core supplies generic enumeration and will own commerce, persistence, delivery, and presentation. The [manifest and read API](registration.md) form the public boundary. Reset, validation and reporting calls in the native bridge are internal session plumbing. Arrays and pointers are transient. Persistent references use series ID, product ID, quality and a purchased record snapshot.

## Save and order contract

The intended save owner is a Core game script system with save-scoped persistent fields. A fresh save starts empty. Before enabling mutation after load, validate the schema and every record, preserve unrecognized data and reconcile interrupted operations. On detach or transition, invalidate queued work from the previous session. Runtime session tokens are transient. Confirm save/load behavior in the supported game before wiring payments.

Each order will have a save-local unique ID and immutable series ID, product ID, purchased TweakDB record, quality, checkout price and creation time. Store state, payment/refund/collection evidence, scheduled game time and recovery details separately under a versioned schema. Migrations must preserve paid snapshots and pause mutations on unknown schemas or ambiguous state. A removed series or changed catalogue price must never destroy the original purchase information.

Expected path is PendingPayment → Paid → Processing → InTransit → ReadyForCollection → Collected. Cancellation and refund transitions depend on whether payment or collection has occurred. Interrupted inventory mutations enter recovery when their outcome cannot be established. Keep mutation on the supported game thread. No external files are part of the player save contract.

Read [development status](development-status.md) for what exists today and [compatibility](compatibility.md) for supported targets.

The schema v1 storage foundation uses a Core ScriptableSystem and private persistent order fields. It upgrades only an empty, uninitialized save to v1. Order IDs are sequential positive Int64 values scoped to a save. Original manifest tokens use bounded byte arrays so the snapshot does not need the catalogue to recover product and record names. Attach validates the schema, all records and their IDs before marking the store ready. Restore and detach clear readiness. The current storage milestone exposes diagnostics and has no production order mutation path.

The Windows build runs native regressions, strict REDscript semantic validation and the SCC 0.5.32 compiler before packaging. The [compiler workflow](compilers.md) covers the pinned baseline, release triggers and ZIP checks.

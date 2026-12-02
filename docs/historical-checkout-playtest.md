# Historical checkout playtest

The retired CET fixture is preserved in [commit 653a8a5](https://github.com/nexuskov/manufacturer/tree/653a8a51b25f9fd3c7e9f7921d6701c1c653f5eb/tests/dev-checkout). It is no longer an active development interface or packaging input.

On 2 December 2026 the tester reported repeatedly buying and collecting parcels until simulated credits ran out. `redscript_rCURRENT.log` lists the Core and historical fixture scripts and reports compilation complete. `kov-2026-12-02-04-22-04.log` shows Core initializing, 1/1 products resolved, and zero orders on each of two attaches. The tester reports the CET log was empty.

At 04:25:00 the KOV log reports `KOV_RECOVERY_REQUIRED uncertain effect for order 3`. That warning records entry into recovery when Core could not confirm an effect. The historical adapter had an explicit unknown-charge option, but the log gives neither the effect kind nor the triggering input. The evidence supports quarantine of order 3. It does not show the order's later state or whether recovery persisted after reload. Simulated checkout and collection are confirmed by the tester. Save isolation, replay after restart, live money and inventory, and SMS remain unverified.

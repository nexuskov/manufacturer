# Development roadmap

| Phase | Deliverable |
| --- | --- |
| 00 | Audit, ownership, integration and persistence contracts |
| 01 | Native and semantic builds, verified game-root ZIP |
| 02 | Declarative registration SDK and versioned schema |
| 03 | Generic catalogue, filtering and session validation |
| 04 | Game-save order storage, validation and migrations |
| 05 | Checkout, payment, refunds and reconciliation |
| 06 | Shared game-time delivery, SMS and collection |
| 07 | Dynamic vanilla NETdir storefront |
| 08 | Diagnostics, compatibility and safe recovery |
| 09 | Independent Alpha/Beta series and unchanged Core hash test |
| 10 | Verified release and developer documentation |

Keep game-specific acceptance evidence in [development status](development-status.md). Build Core once for the independence milestone. With that installation, check the empty storefront, install Alpha and exercise purchase through collection, install Beta and verify their coexistence and generated pages, update Alpha, remove it with a paid order, confirm recovery and Beta continuity, then reinstall Alpha. Restart between changes as required and compare SHA-256 for all original Core files after the sequence.

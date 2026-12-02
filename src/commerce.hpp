#pragma once

#include <cstdint>
#include <optional>
#include <string>

namespace kov {
class Catalogue;

enum class QuoteError { None, InvalidSession, InvalidQuality, Unavailable, Changed, InsufficientFunds };

struct Quote {
    std::uint64_t session{};
    std::string key, record;
    int quality{};
    std::int32_t price{};
    bool iconic{};

    bool operator==(const Quote&) const = default;
};

struct QuoteResult {
    QuoteError error;
    std::optional<Quote> quote;
};

// The caller supplies the current session from Core and reads funds from the game.
QuoteResult MakeQuote(const Catalogue&, std::uint64_t session, const std::string& key, int quality);
// Revalidate the original Core-held quote. UI callbacks must reference it by an opaque ID.
QuoteResult ValidateQuote(const Catalogue&, std::uint64_t currentSession, const Quote& issued,
                          std::int64_t availableFunds);

enum class OrderState {
    PendingPayment, Paid, Processing, InTransit, ReadyForCollection,
    Collected, Cancelled, RefundPending, Refunded, RecoveryRequired
};
enum class EffectState { None, Uncertain, Confirmed };
enum class OrderEvent {
    BeginCharge, ChargeConfirmed, ChargeNotApplied, StartProcessing, Dispatch,
    Ready, BeginCollection, CollectionConfirmed, CollectionNotApplied,
    Cancel, BeginRefund, RefundConfirmed, RefundNotApplied, Recover
};

struct Transaction {
    OrderState state{OrderState::PendingPayment};
    EffectState charge{}, collection{}, refund{};

    bool operator==(const Transaction&) const = default;
};

// Returns false for invalid or repeated events. No game side effects occur here.
bool Advance(Transaction&, OrderEvent);
}

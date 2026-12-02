#pragma once

#include <cstdint>
#include <map>
#include <optional>
#include <string>

namespace kov {
class Catalogue;

enum class QuoteError { None, InvalidSession, InvalidQuality, Unavailable, Changed, InsufficientFunds, UnknownQuote, Capacity };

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

struct IssuedQuote {
    QuoteError error;
    std::uint64_t id{};
    std::optional<Quote> quote;
};

// Core-owned, in-memory quote tracking. Call from the serialized session owner.
class QuoteBook {
public:
    QuoteBook() = default;
    QuoteBook(const QuoteBook&) = delete;
    QuoteBook& operator=(const QuoteBook&) = delete;

    bool Attach(std::uint64_t session);
    void Detach();
    IssuedQuote Issue(const Catalogue&, const std::string& key, int quality);
    QuoteResult Consume(const Catalogue&, std::uint64_t session, std::uint64_t id,
                        std::int64_t availableFunds);
    bool Discard(std::uint64_t session, std::uint64_t id);
    std::int32_t Price(std::uint64_t session, std::uint64_t id) const;

private:
    std::uint64_t session_{}, lastSession_{}, lastId_{};
    std::map<std::uint64_t, Quote> outstanding_;
};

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
    std::uint64_t lastAttempt{};

    bool operator==(const Transaction&) const = default;
};

// Begin events increment lastAttempt. Effect completions must supply that attempt number.
// Returns false for invalid or repeated events. No game side effects occur here.
bool Advance(Transaction&, OrderEvent, std::uint64_t attempt = 0);
// Decimal wire format: attempt * 10000 + state * 1000 + charge * 100 + collection * 10 + refund.
std::int64_t AdvancePacked(std::int64_t packed, int event, std::int64_t attempt);
enum class SmsAction { Skip, Activate, ResetThenActivate };

// The caller records the per-order claim before changing the journal entry.
constexpr SmsAction PlanDeliverySms(bool claimed, bool entryActive) {
    if (claimed) return SmsAction::Skip;
    return entryActive ? SmsAction::ResetThenActivate : SmsAction::Activate;
}

}

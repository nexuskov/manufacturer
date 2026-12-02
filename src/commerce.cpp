#include "commerce.hpp"
#include "catalogue.hpp"

#include <limits>
#include <utility>

namespace kov {
QuoteResult MakeQuote(const Catalogue& catalogue, std::uint64_t session, const std::string& key,
                      int quality) {
    if (session == 0) return {QuoteError::InvalidSession, std::nullopt};
    if (quality < 0 || quality >= 3) return {QuoteError::InvalidQuality, std::nullopt};
    for (int index = 0; index < catalogue.Count(); ++index) {
        const auto& product = *catalogue.At(index);
        if (product.key != key) continue;
        if (product.available && product.price > 0 && !product.records[quality].empty()) {
            return {QuoteError::None,
                    Quote{session, product.key, product.records[quality], quality, product.price, product.iconic}};
        }
        break;
    }
    return {QuoteError::Unavailable, std::nullopt};
}

QuoteResult ValidateQuote(const Catalogue& catalogue, std::uint64_t currentSession,
                          const Quote& issued, std::int64_t availableFunds) {
    if (currentSession == 0 || issued.session != currentSession)
        return {QuoteError::InvalidSession, std::nullopt};
    auto current = MakeQuote(catalogue, currentSession, issued.key, issued.quality);
    if (!current.quote) return current;
    if (*current.quote != issued) return {QuoteError::Changed, std::nullopt};
    if (availableFunds < current.quote->price) return {QuoteError::InsufficientFunds, std::nullopt};
    return current;
}

bool QuoteBook::Attach(std::uint64_t session) {
    if (session <= lastSession_) return false;
    outstanding_.clear();
    session_ = lastSession_ = session;
    return true;
}

void QuoteBook::Detach() {
    outstanding_.clear();
    session_ = 0;
}

IssuedQuote QuoteBook::Issue(const Catalogue& catalogue, const std::string& key, int quality) {
    auto result = MakeQuote(catalogue, session_, key, quality);
    if (!result.quote) return {result.error, 0, std::nullopt};
    constexpr std::size_t maxOutstanding = 256;
    if (outstanding_.size() == maxOutstanding || lastId_ == std::numeric_limits<std::int64_t>::max())
        return {QuoteError::Capacity, 0, std::nullopt};
    const auto id = lastId_ + 1;
    outstanding_.emplace(id, *result.quote);
    lastId_ = id;
    return {QuoteError::None, id, std::move(result.quote)};
}

QuoteResult QuoteBook::Consume(const Catalogue& catalogue, std::uint64_t session,
                               std::uint64_t id, std::int64_t availableFunds) {
    if (session == 0 || session != session_) return {QuoteError::InvalidSession, std::nullopt};
    const auto found = outstanding_.find(id);
    if (found == outstanding_.end()) return {QuoteError::UnknownQuote, std::nullopt};
    auto result = ValidateQuote(catalogue, session_, found->second, availableFunds);
    if (result.error != QuoteError::InsufficientFunds) outstanding_.erase(found);
    return result;
}

bool QuoteBook::Discard(std::uint64_t session, std::uint64_t id) {
    return session != 0 && session == session_ && outstanding_.erase(id) != 0;
}

std::int32_t QuoteBook::Price(std::uint64_t session, std::uint64_t id) const {
    if (session == 0 || session != session_) return 0;
    const auto found = outstanding_.find(id);
    return found == outstanding_.end() ? 0 : found->second.price;
}

namespace {
bool IsConsistent(const Transaction& order) {
    using S = OrderState;
    using E = EffectState;
    if (order.lastAttempt == 0 &&
        (order.charge != E::None || order.collection != E::None || order.refund != E::None))
        return false;
    switch (order.state) {
    case S::PendingPayment:
        return (order.charge == E::None || order.charge == E::Uncertain) &&
               order.collection == E::None && order.refund == E::None;
    case S::Cancelled:
        return order.charge == E::None && order.collection == E::None && order.refund == E::None;
    case S::Paid:
    case S::Processing:
    case S::InTransit:
        return order.charge == E::Confirmed && order.collection == E::None && order.refund == E::None;
    case S::ReadyForCollection:
        return order.charge == E::Confirmed && order.refund == E::None &&
               (order.collection == E::None || order.collection == E::Uncertain);
    case S::Collected:
        return order.charge == E::Confirmed && order.collection == E::Confirmed && order.refund == E::None;
    case S::RefundPending:
        return order.charge == E::Confirmed && order.collection == E::None &&
               (order.refund == E::None || order.refund == E::Uncertain);
    case S::Refunded:
        return order.charge == E::Confirmed && order.collection == E::None && order.refund == E::Confirmed;
    case S::RecoveryRequired:
        return false;
    }
    return false;
}
}

bool Advance(Transaction& order, OrderEvent event, std::uint64_t attempt) {
    if (!IsConsistent(order)) return false;
    using S = OrderState;
    using E = EffectState;
    const auto state = order.state;
    const bool effectPending = order.charge == E::Uncertain || order.collection == E::Uncertain ||
                               order.refund == E::Uncertain;
    const bool matchingAttempt = attempt != 0 && attempt == order.lastAttempt;
    const bool canBegin = attempt == 0 && order.lastAttempt != std::numeric_limits<std::uint64_t>::max();
    switch (event) {
    case OrderEvent::BeginCharge:
        if (!canBegin || state != S::PendingPayment || effectPending || order.charge != E::None) return false;
        ++order.lastAttempt;
        order.charge = E::Uncertain;
        return true;
    case OrderEvent::ChargeConfirmed:
    case OrderEvent::ChargeNotApplied:
        if (!matchingAttempt || state != S::PendingPayment || order.charge != E::Uncertain) return false;
        order.charge = event == OrderEvent::ChargeConfirmed ? E::Confirmed : E::None;
        if (order.charge == E::Confirmed) order.state = S::Paid;
        return true;
    case OrderEvent::StartProcessing:
        if (state != S::Paid || effectPending || order.charge != E::Confirmed) return false;
        order.state = S::Processing;
        return true;
    case OrderEvent::Dispatch:
        if (state != S::Processing || effectPending) return false;
        order.state = S::InTransit;
        return true;
    case OrderEvent::Ready:
        if (state != S::InTransit || effectPending) return false;
        order.state = S::ReadyForCollection;
        return true;
    case OrderEvent::BeginCollection:
        if (!canBegin || state != S::ReadyForCollection || effectPending || order.collection != E::None)
            return false;
        ++order.lastAttempt;
        order.collection = E::Uncertain;
        return true;
    case OrderEvent::CollectionConfirmed:
    case OrderEvent::CollectionNotApplied:
        if (!matchingAttempt || state != S::ReadyForCollection || order.collection != E::Uncertain) return false;
        order.collection = event == OrderEvent::CollectionConfirmed ? E::Confirmed : E::None;
        if (order.collection == E::Confirmed) order.state = S::Collected;
        return true;
    case OrderEvent::Cancel:
        if (state != S::PendingPayment || effectPending || order.charge != E::None) return false;
        order.state = S::Cancelled;
        return true;
    case OrderEvent::BeginRefund:
        if (!canBegin || effectPending || order.charge != E::Confirmed || order.collection != E::None ||
            order.refund != E::None) return false;
        if (state != S::Paid && state != S::Processing && state != S::InTransit &&
            state != S::ReadyForCollection && state != S::RefundPending) return false;
        ++order.lastAttempt;
        order.state = S::RefundPending;
        order.refund = E::Uncertain;
        return true;
    case OrderEvent::RefundConfirmed:
    case OrderEvent::RefundNotApplied:
        if (!matchingAttempt || state != S::RefundPending || order.refund != E::Uncertain) return false;
        order.refund = event == OrderEvent::RefundConfirmed ? E::Confirmed : E::None;
        if (order.refund == E::Confirmed) order.state = S::Refunded;
        return true;
    case OrderEvent::Recover:
        if (!effectPending) return false;
        if (state != S::PendingPayment && state != S::ReadyForCollection && state != S::RefundPending)
            return false;
        order.state = S::RecoveryRequired;
        return true;
    }
    return false;
}
std::int64_t AdvancePacked(std::int64_t packed, int event, std::int64_t attempt) {
    constexpr auto maxAttempt = (std::numeric_limits<std::int64_t>::max() - 9999) / 10000;
    if (packed < 0 || attempt < 0 || event < 0 || event > static_cast<int>(OrderEvent::Recover))
        return -1;
    Transaction order{
        static_cast<OrderState>(packed / 1000 % 10),
        static_cast<EffectState>(packed / 100 % 10),
        static_cast<EffectState>(packed / 10 % 10),
        static_cast<EffectState>(packed % 10),
        static_cast<std::uint64_t>(packed / 10000)
    };
    if (!Advance(order, static_cast<OrderEvent>(event), attempt) || order.lastAttempt > maxAttempt)
        return -1;
    return static_cast<std::int64_t>(order.lastAttempt) * 10000 + static_cast<int>(order.state) * 1000 +
           static_cast<int>(order.charge) * 100 + static_cast<int>(order.collection) * 10 +
           static_cast<int>(order.refund);
}

}

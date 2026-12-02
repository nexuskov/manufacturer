#include "commerce.hpp"
#include "catalogue.hpp"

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

namespace {
bool IsConsistent(const Transaction& order) {
    using S = OrderState;
    using E = EffectState;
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

bool Advance(Transaction& order, OrderEvent event) {
    if (!IsConsistent(order)) return false;
    using S = OrderState;
    using E = EffectState;
    const auto state = order.state;
    const bool effectPending = order.charge == E::Uncertain || order.collection == E::Uncertain ||
                               order.refund == E::Uncertain;
    switch (event) {
    case OrderEvent::BeginCharge:
        if (state != S::PendingPayment || effectPending || order.charge != E::None) return false;
        order.charge = E::Uncertain;
        return true;
    case OrderEvent::ChargeConfirmed:
    case OrderEvent::ChargeNotApplied:
        if (state != S::PendingPayment || order.charge != E::Uncertain) return false;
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
        if (state != S::ReadyForCollection || effectPending || order.collection != E::None)
            return false;
        order.collection = E::Uncertain;
        return true;
    case OrderEvent::CollectionConfirmed:
    case OrderEvent::CollectionNotApplied:
        if (state != S::ReadyForCollection || order.collection != E::Uncertain) return false;
        order.collection = event == OrderEvent::CollectionConfirmed ? E::Confirmed : E::None;
        if (order.collection == E::Confirmed) order.state = S::Collected;
        return true;
    case OrderEvent::Cancel:
        if (state != S::PendingPayment || effectPending || order.charge != E::None) return false;
        order.state = S::Cancelled;
        return true;
    case OrderEvent::BeginRefund:
        if (effectPending || order.charge != E::Confirmed || order.collection != E::None ||
            order.refund != E::None) return false;
        if (state != S::Paid && state != S::Processing && state != S::InTransit &&
            state != S::ReadyForCollection && state != S::RefundPending) return false;
        order.state = S::RefundPending;
        order.refund = E::Uncertain;
        return true;
    case OrderEvent::RefundConfirmed:
    case OrderEvent::RefundNotApplied:
        if (state != S::RefundPending || order.refund != E::Uncertain) return false;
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
}

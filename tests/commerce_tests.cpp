#include "catalogue.hpp"
#include "commerce.hpp"

#include <iostream>
#include <stdexcept>

#define CHECK(condition) do { \
    if (!(condition)) { std::cerr << "Failed: " << #condition << " at " << __LINE__ << '\n'; return false; } \
} while (false)

namespace {
using namespace kov;

Catalogue TestCatalogue(int price, const char* tierPlus, bool restricted = false) {
    auto manifest = nlohmann::json::parse(R"({
        "id":"kov.independent","name":"Independent","version":"1.0.0","apiVersion":1,
        "minimumCoreVersion":"0.1.0","products":[{
            "id":"prototype","category":"NewSlot","price":150,"iconic":true,
            "records":{"5":"Items.First","5+":"Items.Second","5++":"Items.Third"}
        }]
    })");
    auto& product = manifest["products"][0];
    product["price"] = price;
    product["records"]["5+"] = tierPlus;
    if (restricted) product["requiredCapabilities"] = {"unrecognized"};
    Catalogue result;
    std::string error;
    if (!result.Register(manifest, error) || !result.Validate(0, true))
        throw std::runtime_error(error);
    manifest["id"] = "kov.another";
    product["price"] = 40;
    product["iconic"] = false;
    product["records"] = {{"5", "Items.Another"}, {"5+", "Items.Another"}, {"5++", "Items.Another"}};
    product.erase("requiredCapabilities");
    if (!result.Register(manifest, error) || !result.Validate(1, true))
        throw std::runtime_error(error);
    return result;
}

bool Quotes() {
    auto catalogue = TestCatalogue(150, "Items.Second");
    const std::string key = "kov.independent/prototype";
    CHECK(MakeQuote(catalogue, 0, key, 1).error == QuoteError::InvalidSession);
    CHECK(MakeQuote(catalogue, 9, key, -1).error == QuoteError::InvalidQuality);
    CHECK(MakeQuote(catalogue, 9, key, 3).error == QuoteError::InvalidQuality);
    CHECK(MakeQuote(catalogue, 9, "kov.missing/prototype", 1).error == QuoteError::Unavailable);
    const auto quote = MakeQuote(catalogue, 9, key, 1);
    CHECK(quote.error == QuoteError::None && quote.quote);
    const auto& issued = *quote.quote;
    CHECK(issued.price == 150 && issued.record == "Items.Second" && issued.iconic);
    CHECK(ValidateQuote(catalogue, 9, issued, 150).quote == quote.quote);
    CHECK(ValidateQuote(catalogue, 9, issued, 149).error == QuoteError::InsufficientFunds);
    CHECK(ValidateQuote(catalogue, 10, issued, 200).error == QuoteError::InvalidSession);
    CHECK(ValidateQuote(TestCatalogue(151, "Items.Second"), 9, issued, 200).error == QuoteError::Changed);
    CHECK(ValidateQuote(TestCatalogue(150, "Items.New"), 9, issued, 200).error == QuoteError::Changed);
    auto forged = issued;
    forged.price = 1;
    CHECK(ValidateQuote(catalogue, 9, forged, 200).error == QuoteError::Changed);
    CHECK(MakeQuote(TestCatalogue(150, "Items.Second", true), 9, key, 1).error == QuoteError::Unavailable);
    catalogue.ResetAvailability();
    CHECK(ValidateQuote(catalogue, 9, issued, 200).error == QuoteError::Unavailable);
    return true;
}

bool QuoteLifecycle() {
    const auto catalogue = TestCatalogue(150, "Items.Second");
    const auto changed = TestCatalogue(151, "Items.Second");
    const std::string key = "kov.independent/prototype";
    QuoteBook book;
    CHECK(!book.Attach(0));
    CHECK(book.Issue(catalogue, key, 0).error == QuoteError::InvalidSession);
    CHECK(book.Attach(11));
    auto issued = book.Issue(catalogue, key, 0);
    CHECK(issued.quote && issued.id != 0);
    issued.quote->price = 1;
    CHECK(book.Price(11, issued.id) == 150 && book.Price(10, issued.id) == 0);
    CHECK(book.Consume(catalogue, 11, issued.id, 1).error == QuoteError::InsufficientFunds);
    CHECK(book.Consume(catalogue, 10, issued.id, 150).error == QuoteError::InvalidSession);
    CHECK(!book.Discard(10, issued.id));
    CHECK(!book.Attach(11));
    const auto accepted = book.Consume(catalogue, 11, issued.id, 150);
    CHECK(accepted.quote && accepted.quote->price == 150);
    CHECK(book.Price(11, issued.id) == 0);
    CHECK(book.Consume(catalogue, 11, issued.id, 150).error == QuoteError::UnknownQuote);

    issued = book.Issue(catalogue, key, 2);
    CHECK(book.Consume(changed, 11, issued.id, 151).error == QuoteError::Changed);
    CHECK(book.Consume(catalogue, 11, issued.id, 150).error == QuoteError::UnknownQuote);
    issued = book.Issue(catalogue, key, 1);
    book.Detach();
    CHECK(book.Consume(catalogue, 11, issued.id, 150).error == QuoteError::InvalidSession);
    CHECK(!book.Attach(11));
    CHECK(book.Attach(12));
    auto newer = book.Issue(catalogue, key, 1);
    CHECK(newer.id > issued.id);
    CHECK(book.Consume(catalogue, 12, issued.id, 150).error == QuoteError::UnknownQuote);
    CHECK(book.Discard(12, newer.id));
    CHECK(book.Consume(catalogue, 12, newer.id, 150).error == QuoteError::UnknownQuote);

    for (int i = 0; i < 256; ++i) CHECK(book.Issue(catalogue, key, 1).quote);
    CHECK(book.Issue(catalogue, key, 1).error == QuoteError::Capacity);
    CHECK(book.Attach(13));
    const auto firstSeries = book.Issue(catalogue, key, 1);
    const auto secondSeries = book.Issue(catalogue, "kov.another/prototype", 1);
    CHECK(firstSeries.quote && secondSeries.quote && firstSeries.id != secondSeries.id);
    CHECK(secondSeries.quote->record == "Items.Another" && secondSeries.quote->price == 40);
    CHECK(book.Consume(catalogue, 13, secondSeries.id, 40).quote == secondSeries.quote);
    CHECK(book.Consume(catalogue, 13, firstSeries.id, 150).quote == firstSeries.quote);
    return true;
}

bool ScriptBridge() {
    using A = OrderEvent;
    const auto apply = [](std::int64_t snapshot, A event, std::int64_t attempt = 0) {
        return AdvancePacked(snapshot, static_cast<int>(event), attempt);
    };
    const auto charging = apply(0, A::BeginCharge);
    CHECK(charging == 10100);
    CHECK(apply(charging, A::BeginCharge) == -1);
    CHECK(apply(charging, A::Recover) == 19100);
    CHECK(apply(19100, A::ChargeConfirmed, 1) == -1);
    auto order = apply(charging, A::ChargeConfirmed, 1);
    CHECK(order == 11200);
    order = apply(order, A::StartProcessing);
    order = apply(order, A::Dispatch);
    CHECK(order == 13200);
    CHECK(apply(order, A::BeginCollection) == -1);
    order = apply(order, A::Ready);
    order = apply(order, A::BeginCollection);
    CHECK(order == 24210);
    CHECK(apply(order, A::CollectionConfirmed, 1) == -1);
    order = apply(order, A::CollectionConfirmed, 2);
    CHECK(order == 25220);
    CHECK(apply(order, A::BeginCollection) == -1);
    CHECK(AdvancePacked(-1, 0, 0) == -1);
    CHECK(AdvancePacked(0, 100, 0) == -1);
    return true;
}

bool Transitions() {
    using A = OrderEvent;
    using E = EffectState;
    using S = OrderState;
    Transaction order;
    CHECK(!Advance(order, A::ChargeConfirmed, order.lastAttempt));
    CHECK(Advance(order, A::BeginCharge));
    const auto charging = order;
    CHECK(!Advance(order, A::BeginCharge) && !Advance(order, A::Cancel) && order == charging);
    CHECK(Advance(order, A::ChargeNotApplied, order.lastAttempt));
    CHECK(Advance(order, A::BeginCharge));
    CHECK(order.lastAttempt > charging.lastAttempt);
    CHECK(!Advance(order, A::ChargeConfirmed, charging.lastAttempt));
    CHECK(!Advance(order, A::ChargeConfirmed));
    CHECK(Advance(order, A::ChargeConfirmed, order.lastAttempt) && order.state == S::Paid);
    CHECK(!Advance(order, A::ChargeConfirmed, order.lastAttempt) && !Advance(order, A::Cancel));
    auto refund = order;
    CHECK(Advance(refund, A::BeginRefund));
    CHECK(!Advance(refund, A::BeginRefund));
    const auto firstRefund = refund.lastAttempt;
    CHECK(Advance(refund, A::RefundNotApplied, firstRefund));
    CHECK(Advance(refund, A::BeginRefund));
    CHECK(!Advance(refund, A::RefundConfirmed, firstRefund));
    const auto refunding = refund;
    CHECK(Advance(refund, A::RefundConfirmed, refund.lastAttempt) && refund.state == S::Refunded);
    CHECK(!Advance(refund, A::BeginRefund) && !Advance(refund, A::RefundConfirmed, refund.lastAttempt));

    CHECK(Advance(order, A::StartProcessing) && Advance(order, A::Dispatch) && Advance(order, A::Ready));
    CHECK(Advance(order, A::BeginCollection));
    const auto collecting = order;
    CHECK(!Advance(order, A::BeginRefund) && !Advance(order, A::BeginCollection));
    CHECK(Advance(order, A::CollectionNotApplied, order.lastAttempt));
    CHECK(Advance(order, A::BeginCollection));
    CHECK(!Advance(order, A::CollectionConfirmed, collecting.lastAttempt));
    CHECK(Advance(order, A::CollectionConfirmed, order.lastAttempt) && order.state == S::Collected);
    CHECK(!Advance(order, A::CollectionConfirmed, order.lastAttempt) && !Advance(order, A::BeginRefund));

    for (auto interrupted : {charging, refunding, collecting}) {
        CHECK(Advance(interrupted, A::Recover) && interrupted.state == S::RecoveryRequired);
        CHECK(interrupted.charge == E::Uncertain || interrupted.refund == E::Uncertain ||
              interrupted.collection == E::Uncertain);
        const auto snapshot = interrupted;
        for (int event = 0; event <= static_cast<int>(A::Recover); ++event)
            CHECK(!Advance(interrupted, static_cast<A>(event)) && interrupted == snapshot);
    }

    Transaction cancelled;
    CHECK(Advance(cancelled, A::Cancel) && cancelled.state == S::Cancelled);
    CHECK(!Advance(cancelled, A::BeginCharge) && !Advance(cancelled, A::Cancel));
    Transaction corrupt{S::InTransit};
    CHECK(!Advance(corrupt, A::Ready) && corrupt.state == S::InTransit);
    return true;
}
bool ReusableDeliverySms() {
    // Emulate the journal API with a single entry across multiple orders.
    bool entryActive = false;
    int resets = 0, activations = 0;
    for (int order = 0; order < 3; ++order) {
        bool claimed = false;
        const auto action = PlanDeliverySms(claimed, entryActive);
        CHECK(action == (order == 0 ? SmsAction::Activate : SmsAction::ResetThenActivate));
        claimed = true;
        if (action == SmsAction::ResetThenActivate) {
            entryActive = false;
            ++resets;
        }
        CHECK(!entryActive);
        entryActive = true;
        ++activations;
        CHECK(PlanDeliverySms(claimed, entryActive) == SmsAction::Skip);
        CHECK(PlanDeliverySms(claimed, false) == SmsAction::Skip);
    }
    CHECK(activations == 3 && resets == 2);
    return true;
}

bool IndependentFixtures(const std::filesystem::path& directory) {
    Catalogue catalogue;
    CHECK(catalogue.Discover(directory).empty());
    CHECK(catalogue.Count() == 2);
    CHECK(catalogue.GetSeries("kov.dev-vitality") != nullptr);
    CHECK(catalogue.GetSeries("kov.dev-recovery") != nullptr);
    CHECK(catalogue.Validate(0, true) && catalogue.Validate(1, true));

    QuoteBook book;
    CHECK(book.Attach(1));
    auto vitality = book.Issue(catalogue, "kov.dev-vitality/sample", 0);
    auto recovery = book.Issue(catalogue, "kov.dev-recovery/sample", 2);
    CHECK(vitality.quote && recovery.quote && vitality.id != recovery.id);
    CHECK(vitality.quote->record == "Items.HealthBooster" && vitality.quote->price == 120);
    CHECK(recovery.quote->record == "Items.FirstAidWhiffV0" && recovery.quote->price == 90);
    CHECK(book.Consume(catalogue, 1, recovery.id, 89).error == QuoteError::InsufficientFunds);
    CHECK(book.Consume(catalogue, 1, recovery.id, 90).quote == recovery.quote);
    CHECK(book.Consume(catalogue, 1, recovery.id, 90).error == QuoteError::UnknownQuote);
    CHECK(book.Consume(catalogue, 1, vitality.id, 120).quote == vitality.quote);
    return true;
}
}

int main(int argc, char** argv) {
    if (argc > 1) return IndependentFixtures(argv[1]) ? 0 : 1;
    return Quotes() && QuoteLifecycle() && ScriptBridge() && ReusableDeliverySms() && Transitions() ? 0 : 1;
}

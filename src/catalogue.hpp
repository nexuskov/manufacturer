#pragma once
#include <array>
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>
#include <nlohmann/json.hpp>

namespace kov {
inline constexpr char Version[] = "0.1.0";
inline constexpr int ApiVersion = 1;
struct Presentation {
    std::string name, description, nameLocKey, descriptionLocKey, artwork;
    std::int32_t displayOrder{};
};
struct Series {
    std::string id, version, minimumCoreVersion, branding, brandingLocKey;
    Presentation presentation;
    std::int32_t accentColor{-1}; // Packed RGB; -1 selects the storefront default.
};
struct Product {
    std::string key, series, seriesName, code, category;
    Presentation presentation;
    std::string unavailableReason;
    std::array<std::string, 3> records; // Tier 5, 5+, 5++
    std::int32_t price{};
    bool iconic{}, flagship{}, available{};
};
class Catalogue {
public:
    // Process-local immutable definitions; availability is reset per player attach.
    bool Register(const nlohmann::json& manifest, std::string& error);
    std::vector<std::string> Discover(const std::filesystem::path& directory);
    const Product* At(int index) const;
    std::string Find(const std::string& record) const;
    const Series* SeriesAt(int position) const;
    int SeriesCount() const;
    int ProductIndex(int position) const;
    const Series* GetSeries(const std::string& id) const;
    std::vector<std::string> List(const std::string& series, const std::string& category) const;
    int Count() const;
    int AvailableCount() const;
    bool Validate(int index, bool available);
    void ResetAvailability();
private:
    std::vector<Product> products_;
    std::vector<int> productOrder_;
    std::vector<Series> series_;
};
}

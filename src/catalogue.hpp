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
struct Product {
    std::string key, series, seriesName, code, category;
    std::array<std::string, 3> records; // Tier 5, 5+, 5++
    std::int32_t price{};
    bool iconic{}, available{};
};
class Catalogue {
public:
    // Process-local immutable definitions; availability is reset per player attach.
    bool Register(const nlohmann::json& manifest, std::string& error);
    std::vector<std::string> Discover(const std::filesystem::path& directory);
    const Product* At(int index) const;
    std::string Find(const std::string& record) const;
    int Count() const;
    int AvailableCount() const;
    bool Validate(int index, bool available);
    void ResetAvailability();
private:
    std::vector<Product> products_;
    std::vector<std::string> series_;
};
}

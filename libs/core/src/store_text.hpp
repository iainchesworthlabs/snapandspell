// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <charconv>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <string>
#include <string_view>
#include <system_error>

// The small readers of the program's kept files (store_format.cpp,
// goal_store.cpp).

namespace sns::detail {

template <typename Integer>
[[nodiscard]] std::optional<Integer> to_integer(std::string_view text) noexcept {
    Integer value{};
    const auto [end, error] = std::from_chars(text.data(), text.data() + text.size(), value);
    if (error != std::errc{} || end != text.data() + text.size()) {
        return std::nullopt;
    }
    return value;
}

// FNV-1a, 64 bit: not a defence against anyone, a way to tell a file that was
// written whole from one that was cut, damaged or edited by hand.
[[nodiscard]] inline std::uint64_t checksum(std::string_view text) noexcept {
    std::uint64_t hash = 14695981039346656037ULL;
    for (const char c : text) {
        hash ^= static_cast<unsigned char>(c);
        hash *= 1099511628211ULL;
    }
    return hash;
}

[[nodiscard]] inline std::string hex16(std::uint64_t value) {
    constexpr std::string_view digits = "0123456789abcdef";
    std::string text(16, '0');
    for (std::size_t i = 0; i < 16; ++i) {
        text[15 - i] = digits[value & 0xF];
        value >>= 4;
    }
    return text;
}

}  // namespace sns::detail

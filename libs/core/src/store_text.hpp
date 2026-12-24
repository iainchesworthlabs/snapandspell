// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <algorithm>
#include <charconv>
#include <cstddef>
#include <cstdint>
#include <expected>
#include <optional>
#include <string>
#include <string_view>
#include <system_error>
#include <vector>

#include "sns/store.hpp"

// The small readers of the program's kept files (store_format.cpp,
// goal_store.cpp, play_store.cpp).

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

// The word as a file keeps it, lower case, or nullopt for one it cannot hold.
[[nodiscard]] inline std::optional<std::string> kept_word(std::string_view word) {
    if (word.size() < store_min_word_letters || word.size() > store_max_word_letters) {
        return std::nullopt;
    }
    std::string lower;
    lower.reserve(word.size());
    for (const char c : word) {
        if (c >= 'A' && c <= 'Z') {
            lower += static_cast<char>(c - 'A' + 'a');
        } else if (c >= 'a' && c <= 'z') {
            lower += c;
        } else {
            return std::nullopt;
        }
    }
    return lower;
}

// A tile of a board as a file keeps it: one to three letters.
[[nodiscard]] inline bool kept_tile(std::string_view tile) {
    return !tile.empty() && tile.size() <= 3 && std::ranges::all_of(tile, [](char c) {
        return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
    });
}

[[nodiscard]] inline std::vector<std::string_view> split_at(std::string_view text, char mark) {
    std::vector<std::string_view> parts;
    std::size_t start = 0;
    for (;;) {
        const std::size_t end = text.find(mark, start);
        if (end == std::string_view::npos) {
            parts.push_back(text.substr(start));
            return parts;
        }
        parts.push_back(text.substr(start, end - start));
        start = end + 1;
    }
}

[[nodiscard]] inline std::vector<std::string> comma_parts(std::string_view text) {
    const std::vector<std::string_view> parts = split_at(text, ',');
    return {parts.begin(), parts.end()};
}

[[nodiscard]] inline std::string joined(const std::vector<std::string>& parts) {
    std::string text;
    for (const std::string& part : parts) {
        if (!text.empty()) {
            text += ',';
        }
        text += part;
    }
    return text;
}

// Ends a file's text with the checksum of what is in it.
inline void seal(std::string& text) {
    const std::string sum = hex16(checksum(text));
    text += "end " + sum + '\n';
}

// A file headed "<tag> <version>" and ended by its checksum, both checked: the
// lines between them, each split into its words. The views are into the text.
struct Unsealed {
    int version = 0;
    std::vector<std::vector<std::string_view>> lines;
};

[[nodiscard]] inline std::expected<Unsealed, StoreError> unseal(std::string_view text,
                                                                std::string_view tag,
                                                                int latest_version) {
    // The lines, with a CR before the LF taken off: the checksum is over the
    // lines, not over the bytes of the line endings.
    std::vector<std::string_view> lines;
    for (std::size_t start = 0; start < text.size();) {
        const std::size_t end = std::min(text.find('\n', start), text.size());
        std::string_view line = text.substr(start, end - start);
        if (line.ends_with('\r')) {
            line.remove_suffix(1);
        }
        lines.push_back(line);
        start = end + 1;
    }
    while (!lines.empty() && lines.back().empty()) {
        lines.pop_back();
    }
    if (lines.size() < 2) {
        return std::unexpected(StoreError::corrupt);
    }

    const auto header = split_at(lines.front(), ' ');
    const auto version =
        header.size() == 2 && header[0] == tag ? to_integer<int>(header[1]) : std::nullopt;
    if (!version || *version < 1) {
        return std::unexpected(StoreError::corrupt);
    }
    if (*version > latest_version) {
        return std::unexpected(StoreError::newer_version);
    }

    std::string body;
    for (std::size_t i = 0; i + 1 < lines.size(); ++i) {
        body += lines[i];
        body += '\n';
    }
    const auto last = split_at(lines.back(), ' ');
    if (last.size() != 2 || last[0] != "end" || last[1] != hex16(checksum(body))) {
        return std::unexpected(StoreError::corrupt);
    }

    Unsealed unsealed{.version = *version, .lines = {}};
    for (std::size_t i = 1; i + 1 < lines.size(); ++i) {
        unsealed.lines.push_back(split_at(lines[i], ' '));
    }
    return unsealed;
}

}  // namespace sns::detail

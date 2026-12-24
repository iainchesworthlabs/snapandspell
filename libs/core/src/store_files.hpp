// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <cstdint>
#include <expected>
#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <system_error>
#include <utility>

#include "sns/store.hpp"

// The file handling the program's kept files share (the store, and the goal-word
// progress and the board in play beside it). The part that touches the disk is defined in
// store.cpp, which stays the one source that writes to the disk
// (tests/privacy/check_sources.cmake).

namespace sns::detail {

// A name beside `file` that nothing has, made from `file`'s name and a suffix:
// store.sns.unreadable, then store.sns.unreadable.1, and so on. Empty if the
// first hundred are taken, in which case the caller leaves the file where it is.
[[nodiscard]] std::filesystem::path unused_sibling(const std::filesystem::path& file,
                                                   const std::string& suffix);

[[nodiscard]] std::optional<std::string> read_file(const std::filesystem::path& file);

// Renames a damaged file to `to`. False if it could not be.
[[nodiscard]] bool set_aside(const std::filesystem::path& file, const std::filesystem::path& to);

// Writes `text` as the whole of `file`: a temporary file beside it, then a
// rename, so that a program stopped half way leaves the old file or the new one.
// A missing directory is made.
[[nodiscard]] std::expected<void, SaveError> write_whole(const std::filesystem::path& file,
                                                         std::string_view text);

// A file as it was opened: what was in it, or an empty Data and why.
template <typename Data>
struct OpenedFile {
    Data data{};
    LoadStatus status = LoadStatus::created;
    bool persistent = false;     // the caller may write the file
    std::filesystem::path kept;  // the damaged file's new name when unreadable
};

// Reads `file` with `parse` (text -> std::expected<Data, StoreError>), by the
// store's rules: a file of a later version, or one that cannot be read, is left
// alone and not written; a damaged one is set aside under another name.
template <typename Data, typename Parse>
[[nodiscard]] OpenedFile<Data> open_whole(const std::filesystem::path& file, std::size_t max_bytes,
                                          const Parse& parse) {
    OpenedFile<Data> opened;
    std::error_code error;
    const bool exists = std::filesystem::exists(file, error);
    if (error) {
        opened.status = LoadStatus::cannot_read;
        return opened;
    }
    if (!exists) {
        opened.persistent = true;
        return opened;
    }
    const std::uintmax_t size = std::filesystem::file_size(file, error);
    std::optional<std::string> text;
    if (!error && size <= max_bytes) {
        text = read_file(file);
    }
    if (error || (size <= max_bytes && !text)) {
        opened.status = LoadStatus::cannot_read;
        return opened;
    }

    std::expected<Data, StoreError> parsed = std::unexpected(StoreError::too_large);
    if (text) {
        parsed = parse(*text);
    }
    if (parsed) {
        opened.data = *std::move(parsed);
        opened.persistent = true;
        opened.status = LoadStatus::loaded;
        return opened;
    }
    if (parsed.error() == StoreError::newer_version) {
        opened.status = LoadStatus::newer_version;
        return opened;
    }
    // Damaged: set aside under another name, and a new one begun. If it cannot
    // be moved, it is left where it is and nothing is saved over it.
    opened.status = LoadStatus::unreadable;
    std::filesystem::path aside = unused_sibling(file, ".unreadable");
    if (!aside.empty() && set_aside(file, aside)) {
        opened.kept = std::move(aside);
        opened.persistent = true;
    }
    return opened;
}

}  // namespace sns::detail

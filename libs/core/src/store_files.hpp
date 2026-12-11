// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <expected>
#include <filesystem>
#include <optional>
#include <string>
#include <string_view>

#include "sns/store.hpp"

// The file handling the program's two kept files share (the store, and the
// goal-word progress beside it). It is defined in store.cpp, which stays the one
// source that writes to the disk (tests/privacy/check_sources.cmake).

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

}  // namespace sns::detail

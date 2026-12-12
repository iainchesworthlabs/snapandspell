// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QByteArray>
#include <QString>
#include <QStringList>
#include <cstddef>
#include <optional>
#include <string>
#include <utility>

#include "sns/board.hpp"

namespace sns::app {

// A board a grown-up confirmed, as it arrives from QML: plain values. Nothing
// for a grid that is not rows * columns tiles the library can read.
[[nodiscard]] inline std::optional<sns::Board> board_from_tiles(int rows, int columns,
                                                                const QStringList& letters) {
    if (rows <= 0 || columns <= 0) {
        return std::nullopt;
    }
    // A grid no larger than the library's boards: the product below cannot wrap.
    if (rows > static_cast<int>(sns::Board::max_dimension) ||
        columns > static_cast<int>(sns::Board::max_dimension)) {
        return std::nullopt;
    }
    const auto height = static_cast<std::size_t>(rows);
    const auto width = static_cast<std::size_t>(columns);
    if (letters.size() != static_cast<qsizetype>(height * width)) {
        return std::nullopt;
    }
    // As Board::parse reads it: spaces between tiles, '/' between rows.
    std::string text;
    for (std::size_t row = 0; row < height; ++row) {
        if (row > 0) {
            text.push_back('/');
        }
        for (std::size_t column = 0; column < width; ++column) {
            const QString& tile = letters.at(static_cast<qsizetype>(row * width + column));
            // Board::parse reads a space as the next tile and a slash as the next
            // row, so a tile holding either would make a different grid.
            if (tile.isEmpty() || tile.contains(u' ') || tile.contains(u'/')) {
                return std::nullopt;
            }
            if (column > 0) {
                text.push_back(' ');
            }
            const QByteArray bytes = tile.toUtf8();
            text.append(bytes.constData(), static_cast<std::size_t>(bytes.size()));
        }
    }
    auto board = sns::Board::parse(text);
    // The grid that was asked for, and no other.
    if (!board || board->rows() != height || board->columns() != width) {
        return std::nullopt;
    }
    return std::move(*board);
}

}  // namespace sns::app

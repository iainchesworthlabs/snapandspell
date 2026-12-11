// SPDX-License-Identifier: GPL-3.0-or-later
#include "bench.hpp"

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <fstream>
#include <functional>
#include <iomanip>
#include <map>
#include <numbers>
#include <sstream>
#include <thread>

#include "png.hpp"
#include "sns/board.hpp"

namespace sns::scan::synth {

namespace {

void fill_cells(BoardResult& board, const std::vector<std::string>& grid,
                const BoardReading& reading) {
    for (std::size_t i = 0; i < grid.size(); ++i) {
        const TileReading& tile = reading.tiles[i];
        CellResult cell;
        cell.truth = grid[i];
        cell.read = tile.letters;
        cell.confidence = tile.confidence;
        cell.score = tile.score;
        cell.margin = tile.margin;
        cell.doubtful = tile.doubtful;
        cell.offered = cell.correct() || tile.alternatives[0].letters == grid[i] ||
                       tile.alternatives[1].letters == grid[i];
        board.cells.push_back(std::move(cell));
    }
}

std::vector<std::string> turned_once(const std::vector<std::string>& grid, std::size_t size) {
    std::vector<std::string> next(grid.size());
    for (std::size_t i = 0; i < size; ++i) {
        for (std::size_t j = 0; j < size; ++j) {
            next[i * size + j] = grid[(size - 1 - j) * size + i];
        }
    }
    return next;
}

std::size_t matches(const std::vector<std::string>& grid, const BoardReading& reading) {
    std::size_t count = 0;
    for (std::size_t i = 0; i < grid.size() && i < reading.tiles.size(); ++i) {
        count += reading.tiles[i].letters == grid[i] ? 1U : 0U;
    }
    return count;
}

// Whether the board's sides run within a few degrees of the picture's diagonals.
bool near_diagonal(const Quad& corners) {
    const Point edge = corners[1] - corners[0];
    const double degrees = std::atan2(edge.y, edge.x) * 180.0 / std::numbers::pi;
    return std::abs(std::remainder(degrees - 45.0, 90.0)) < 8.0;
}

std::string describe_failure(const std::expected<BoardReading, ReadError>& reading) {
    if (!reading) {
        return std::string(to_string(reading.error()));
    }
    return "read as " + std::to_string(reading->rows) + "x" + std::to_string(reading->columns);
}

bool right_size(const std::expected<BoardReading, ReadError>& reading, std::size_t size) {
    return reading && reading->rows == size && reading->columns == size &&
           reading->tiles.size() == size * size;
}

std::string percent(std::size_t part, std::size_t whole) {
    if (whole == 0) {
        return "    -";
    }
    std::ostringstream out;
    out << std::fixed << std::setprecision(1) << std::setw(5)
        << 100.0 * static_cast<double>(part) / static_cast<double>(whole);
    return out.str();
}

void print_row(std::ostream& out, const std::string& label, const BenchStats& s) {
    out << std::left << std::setw(16) << label << std::right << std::setw(7) << s.boards << "  "
        << percent(s.found, s.boards) << "  " << percent(s.correct, s.cells) << "  "
        << percent(s.correct, s.all_cells) << "  " << percent(s.exact, s.boards) << "  "
        << percent(s.flagged, s.cells) << "  " << percent(s.silent, s.cells) << "  "
        << percent(s.sure_wrong, s.cells) << "  " << percent(s.safe, s.boards) << "  "
        << std::setw(4) << s.turned_wrong << '\n';
}

void print_header(std::ostream& out, const std::string& label) {
    out << '\n'
        << std::left << std::setw(16) << label << std::right
        << " boards  found%  cell%   all%  board% flag% silent%  sure%  safe%  turn\n";
}

void print_group(std::ostream& out, const std::string& label,
                 const std::vector<BoardResult>& results,
                 const std::function<std::string(const BoardResult&)>& key) {
    std::map<std::string, BenchStats> groups;
    std::vector<std::string> order;
    for (const BoardResult& board : results) {
        const std::string k = key(board);
        if (!groups.contains(k)) {
            order.push_back(k);
        }
        groups[k].add(board);
    }
    print_header(out, label);
    for (const std::string& k : order) {
        print_row(out, k, groups[k]);
    }
}

}  // namespace

void BenchStats::add(const BoardResult& board) {
    ++boards;
    all_cells += board.size * board.size;
    if (!board.found) {
        return;
    }
    ++found;
    std::size_t wrong = 0;
    std::size_t unseen = 0;
    for (const CellResult& cell : board.cells) {
        ++cells;
        correct += cell.correct() ? 1U : 0U;
        flagged += cell.doubtful ? 1U : 0U;
        offered += cell.offered ? 1U : 0U;
        if (!cell.correct()) {
            ++wrong;
            if (!cell.doubtful) {
                ++silent;
                ++unseen;
            }
            if (cell.confidence >= kSureConfidence) {
                ++sure_wrong;
            }
        }
    }
    exact += wrong == 0 ? 1U : 0U;
    safe += unseen == 0 ? 1U : 0U;
    turned_wrong += board.turned_wrong ? 1U : 0U;
}

BoardResult bench_reading(const Rendered& frame,
                          const std::expected<BoardReading, ReadError>& reading) {
    BoardResult board;
    board.size = frame.size;
    if (!right_size(reading, frame.size)) {
        board.failure = describe_failure(reading);
        return board;
    }
    board.found = true;
    std::vector<std::string> grid = frame.letters;
    const std::size_t quarters = expected_quarters(frame.corners);
    for (std::size_t q = 0; q < quarters; ++q) {
        grid = turned_once(grid, frame.size);
    }
    if (near_diagonal(frame.corners)) {
        // Lying at about 45 degrees, the board has no corner that is plainly the
        // first: either of the two turns beside the diagonal is a right reading.
        const std::vector<std::string> next = turned_once(grid, frame.size);
        const std::vector<std::string> last =
            turned_once(turned_once(next, frame.size), frame.size);
        for (const std::vector<std::string>* other : {&next, &last}) {
            if (matches(*other, *reading) > matches(grid, *reading)) {
                grid = *other;
            }
        }
    }
    fill_cells(board, grid, *reading);
    // Whether another turn would have matched better than the one it should be.
    std::vector<std::string> rotated = grid;
    for (int q = 0; q < 3; ++q) {
        rotated = turned_once(rotated, frame.size);
        board.turned_wrong =
            board.turned_wrong || matches(rotated, *reading) > matches(grid, *reading);
    }
    return board;
}

std::vector<BoardResult> run_trays(const std::vector<TraySpec>& specs, const ReadOptions& options,
                                   unsigned jobs) {
    std::vector<BoardResult> results(specs.size());
    std::atomic<std::size_t> next{0};
    const auto work = [&] {
        for (std::size_t i = next++; i < specs.size(); i = next++) {
            const TraySpec& spec = specs[i];
            const Rendered frame = render_tray(spec);
            BoardResult board = bench_reading(frame, read_board(frame.image.view(), options));
            board.condition = name(spec.condition);
            board.face = spec.face.outlines->name;
            board.known_face = spec.face.known_to_reader;
            board.name = board.condition + "_" + std::to_string(spec.size) + "x" +
                         std::to_string(spec.size) + "_" + std::to_string(spec.index);
            results[i] = std::move(board);
        }
    };
    std::vector<std::thread> threads;
    for (unsigned t = 1; t < std::max(1U, jobs); ++t) {
        threads.emplace_back(work);
    }
    work();
    for (std::thread& thread : threads) {
        thread.join();
    }
    return results;
}

std::vector<BoardResult> run_photos(const std::filesystem::path& directory,
                                    const ReadOptions& options, std::ostream& log) {
    std::vector<std::filesystem::path> pictures;
    std::error_code error;
    for (const auto& entry : std::filesystem::recursive_directory_iterator(directory, error)) {
        if (entry.path().extension() == ".pgm") {
            pictures.push_back(entry.path());
        }
    }
    std::ranges::sort(pictures);
    std::vector<BoardResult> results;
    for (const std::filesystem::path& picture : pictures) {
        const std::string stem = picture.stem().string();
        std::ifstream sidecar(std::filesystem::path(picture).replace_extension(".txt"));
        std::string text;
        std::string condition = "photo";
        std::string line;
        while (std::getline(sidecar, line)) {
            if (!line.empty() && line.back() == '\r') {
                line.pop_back();
            }
            if (line.starts_with("#")) {
                constexpr std::string_view key = "# condition:";
                if (line.starts_with(key)) {
                    std::istringstream words(line.substr(key.size()));
                    words >> condition;
                }
                continue;
            }
            if (line.find_first_not_of(" \t") == std::string::npos) {
                continue;
            }
            text += text.empty() ? line : "/" + line;
        }
        const GrayImage image = read_pgm(picture);
        const auto truth = sns::Board::parse(text);
        if (image.empty() || !truth || truth->rows() != truth->columns()) {
            log << "skipped " << stem << ": no picture, or no square board in " << stem << ".txt\n";
            continue;
        }
        std::vector<std::string> grid;
        for (std::size_t row = 0; row < truth->rows(); ++row) {
            for (std::size_t column = 0; column < truth->columns(); ++column) {
                grid.push_back(truth->tile({row, column}));
            }
        }
        const auto reading = read_board(image.view(), options);
        BoardResult board;
        board.name = stem;
        board.condition = condition;
        board.face = "photo";
        board.size = truth->rows();
        if (!right_size(reading, board.size)) {
            board.failure = describe_failure(reading);
        } else {
            board.found = true;
            std::vector<std::string> best = grid;
            std::size_t most = 0;
            for (int q = 0; q < 4; ++q) {
                std::size_t matches = 0;
                for (std::size_t i = 0; i < grid.size(); ++i) {
                    matches += reading->tiles[i].letters == grid[i] ? 1U : 0U;
                }
                if (matches > most || q == 0) {
                    most = matches;
                    best = grid;
                }
                grid = turned_once(grid, board.size);
            }
            fill_cells(board, best, *reading);
        }
        results.push_back(std::move(board));
    }
    return results;
}

BenchStats stats_of(const std::vector<BoardResult>& results) {
    BenchStats stats;
    for (const BoardResult& board : results) {
        stats.add(board);
    }
    return stats;
}

void print_report(const std::vector<BoardResult>& results, std::ostream& out) {
    out << "found%  boards read at the right size\n"
           "cell%   tiles right, of the boards found; all% counts a board not found as all wrong\n"
           "board%  boards with every tile right\n"
           "flag%   tiles ringed for the grown-up; silent% tiles wrong and not ringed\n"
           "sure%   tiles wrong with a confidence of 0.8 or more\n"
           "safe%   boards found with no silent error; turn: boards numbered from another corner\n";
    print_header(out, "");
    print_row(out, "all", stats_of(results));
    print_group(out, "condition", results, [](const BoardResult& b) { return b.condition; });
    print_group(out, "size", results, [](const BoardResult& b) {
        return std::to_string(b.size) + "x" + std::to_string(b.size);
    });
    // A photograph's typeface is whatever its dice have: nothing to group by.
    if (std::ranges::any_of(results, [](const BoardResult& b) { return b.face != "photo"; })) {
        print_group(out, "typeface", results, [](const BoardResult& b) { return b.face; });
        print_group(out, "templates", results, [](const BoardResult& b) {
            return std::string(b.known_face ? "has this face" : "has not");
        });
    }

    std::map<std::string, std::size_t> confusions;
    std::map<std::string, std::size_t> sure;
    std::map<std::string, std::size_t> failures;
    struct Bin {
        double low;
        std::size_t cells = 0;
        std::size_t correct = 0;
    };
    std::array<Bin, 7> bins{{{0.0}, {0.25}, {0.5}, {0.6}, {0.7}, {0.8}, {0.9}}};
    for (const BoardResult& board : results) {
        if (!board.found) {
            ++failures[board.condition + ": " + board.failure];
            continue;
        }
        for (const CellResult& cell : board.cells) {
            for (std::size_t b = bins.size(); b-- > 0;) {
                if (cell.confidence >= bins[b].low) {
                    ++bins[b].cells;
                    bins[b].correct += cell.correct() ? 1U : 0U;
                    break;
                }
            }
            if (!cell.correct()) {
                const std::string pair =
                    cell.truth + "->" + (cell.read.empty() ? "(none)" : cell.read);
                ++confusions[pair];
                if (!cell.doubtful) {
                    ++sure[pair];
                }
            }
        }
    }

    out << "\nconfidence   tiles   right%\n";
    for (std::size_t b = 0; b < bins.size(); ++b) {
        const double high = b + 1 < bins.size() ? bins[b + 1].low : 1.0;
        out << std::fixed << std::setprecision(2) << bins[b].low << "-" << high << std::setw(8)
            << bins[b].cells << "   " << percent(bins[b].correct, bins[b].cells) << '\n';
    }

    const auto print_ranked = [&](const char* title, const std::map<std::string, std::size_t>& map,
                                  std::size_t limit) {
        std::vector<std::pair<std::size_t, std::string>> ranked;
        for (const auto& [what, count] : map) {
            ranked.emplace_back(count, what);
        }
        std::ranges::sort(ranked, [](const auto& a, const auto& b) {
            return a.first != b.first ? a.first > b.first : a.second < b.second;
        });
        out << '\n' << title << '\n';
        for (std::size_t i = 0; i < std::min(limit, ranked.size()); ++i) {
            out << "  " << std::setw(4) << ranked[i].first << "  " << ranked[i].second << '\n';
        }
    };
    print_ranked("confusions (true->read)", confusions, 25);
    print_ranked("silent confusions (wrong and not ringed)", sure, 15);
    print_ranked("boards not read", failures, 20);
}

}  // namespace sns::scan::synth

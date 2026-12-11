// SPDX-License-Identifier: GPL-3.0-or-later
// Measures how well the scanner reads: draws trays of dice and reads them, or
// reads photographs that have their truth beside them, and prints what came out.
//
//   sns_scan_bench [--split tuning|check] [--per <n>] [--jobs <n>]
//                  [--condition <name>] [--size <3..6>] [--face <file.face>]
//                  [--dump <directory>] [--list]
//   sns_scan_bench --photos <directory of .pgm and .txt>
//
// --per is the boards of each condition at each size (default 10: 360 boards).
// --face draws every tray in a typeface made by tools/scan/make_faces.py --text.
// --dump writes a PNG and the truth of each board not read exactly; --list names
// them. For photographs use tools/scan/photos.py, which converts JPEG and PNG.
// docs/design/scanner.md, "The benchmark".

#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <string>
#include <string_view>
#include <thread>

#include "bench.hpp"
#include "png.hpp"

namespace {

using namespace sns::scan;
using namespace sns::scan::synth;

int usage() {
    std::cerr << "usage: sns_scan_bench [--split tuning|check] [--per <n>] [--jobs <n>]\n"
                 "                      [--condition <name>] [--size <3..6>] [--face <file>]\n"
                 "                      [--dump <directory>] [--list]\n"
                 "       sns_scan_bench --photos <directory>\n";
    return 2;
}

std::string board_text(const std::vector<std::string>& letters, std::size_t size) {
    std::string text;
    for (std::size_t i = 0; i < letters.size(); ++i) {
        if (i > 0) {
            text += (i % size == 0) ? "\n" : " ";
        }
        text += letters[i];
    }
    return text + "\n";
}

}  // namespace

int main(int argc, char** argv) {
    TraySplit split = TraySplit::tuning;
    unsigned per = 10;
    unsigned jobs = std::min(6U, std::max(1U, std::thread::hardware_concurrency()));
    std::string condition;
    std::size_t size = 0;
    std::filesystem::path photos;
    std::filesystem::path dump;
    std::filesystem::path face_file;
    bool list = false;
    for (int i = 1; i < argc; ++i) {
        const std::string_view arg = argv[i];
        const bool has_value = i + 1 < argc;
        if (arg == "--split" && has_value) {
            split = std::string_view(argv[++i]) == "check" ? TraySplit::check : TraySplit::tuning;
        } else if (arg == "--per" && has_value) {
            per = static_cast<unsigned>(std::atoi(argv[++i]));
        } else if (arg == "--jobs" && has_value) {
            jobs = static_cast<unsigned>(std::atoi(argv[++i]));
        } else if (arg == "--condition" && has_value) {
            condition = argv[++i];
        } else if (arg == "--size" && has_value) {
            size = static_cast<std::size_t>(std::atoi(argv[++i]));
        } else if (arg == "--photos" && has_value) {
            photos = argv[++i];
        } else if (arg == "--dump" && has_value) {
            dump = argv[++i];
        } else if (arg == "--face" && has_value) {
            face_file = argv[++i];
        } else if (arg == "--list") {
            list = true;
        } else {
            return usage();
        }
    }

    if (!photos.empty()) {
        const std::vector<BoardResult> results = run_photos(photos, ReadOptions{}, std::cout);
        if (results.empty()) {
            std::cerr << "no <name>.pgm with a <name>.txt under " << photos.string() << "\n";
            return 1;
        }
        for (const BoardResult& board : results) {
            const BenchStats one = stats_of({board});
            std::cout << board.name << ": ";
            if (!board.found) {
                std::cout << "not read (" << board.failure << ")\n";
                continue;
            }
            std::cout << one.correct << " of " << one.cells << " right, " << one.flagged
                      << " ringed, " << one.silent << " wrong and not ringed\n";
            for (std::size_t i = 0; i < board.cells.size(); ++i) {
                const CellResult& cell = board.cells[i];
                if (!cell.correct()) {
                    std::cout << "    row " << i / board.size + 1 << " column "
                              << i % board.size + 1 << ": " << cell.truth << " read as "
                              << (cell.read.empty() ? "(none)" : cell.read)
                              << (cell.doubtful ? " (ringed)" : " (NOT ringed)") << '\n';
                }
            }
        }
        print_report(results, std::cout);
        return 0;
    }

    std::vector<TrayFace> faces = tray_faces();
    std::unique_ptr<LoadedFace> loaded;
    if (!face_file.empty()) {
        loaded = load_face(face_file);
        if (!loaded) {
            std::cerr << "not a face file: " << face_file.string() << "\n";
            return 1;
        }
        faces = {{&loaded->outlines, false}};
    }
    std::vector<TraySpec> specs;
    for (const TraySpec& spec : tray_corpus(split, per, faces)) {
        if ((condition.empty() || condition == name(spec.condition)) &&
            (size == 0 || size == spec.size)) {
            specs.push_back(spec);
        }
    }
    if (specs.empty()) {
        return usage();
    }

    const auto start = std::chrono::steady_clock::now();
    const std::vector<BoardResult> results = run_trays(specs, ReadOptions{}, jobs);
    const double seconds =
        std::chrono::duration<double>(std::chrono::steady_clock::now() - start).count();
    print_report(results, std::cout);
    std::cout << "\n"
              << results.size() << " boards drawn and read in " << std::fixed
              << std::setprecision(1) << seconds << " s on " << jobs << " threads\n";

    // What a read alone costs, one thread, a few boards of each size.
    std::cout << "\nread time, one thread (ms): ";
    for (std::size_t n = 3; n <= 6; ++n) {
        double total = 0.0;
        int reads = 0;
        for (unsigned index = 0; index < 4; ++index) {
            const Rendered frame =
                render_tray({TrayCondition::clean, split, n, index, faces[index % faces.size()]});
            (void)read_board(frame.image.view());  // warm the scratch buffers
            const auto before = std::chrono::steady_clock::now();
            for (int r = 0; r < 3; ++r) {
                (void)read_board(frame.image.view());
                ++reads;
            }
            total +=
                std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - before)
                    .count();
        }
        std::cout << n << "x" << n << " " << std::setprecision(0) << total / reads << "  ";
    }
    std::cout << "\n";

    if (!dump.empty() || list) {
        if (!dump.empty()) {
            std::filesystem::create_directories(dump);
        }
        for (std::size_t i = 0; i < results.size(); ++i) {
            const BoardResult& board = results[i];
            const BenchStats one = stats_of({board});
            if (board.found && one.correct == one.cells) {
                continue;
            }
            std::ostringstream what;
            what << board.name << " [" << board.face << "] ";
            if (!board.found) {
                what << "not read: " << board.failure;
            } else {
                for (const CellResult& cell : board.cells) {
                    if (!cell.correct()) {
                        what << cell.truth << "->" << (cell.read.empty() ? "?" : cell.read)
                             << (cell.doubtful ? "(ringed) " : "(SILENT) ");
                    }
                }
            }
            if (list) {
                std::cout << what.str() << '\n';
            }
            if (!dump.empty()) {
                const Rendered frame = render_tray(specs[i]);
                if (!write_png(dump / (board.name + ".png"), frame.image)) {
                    std::cerr << "could not write into " << dump.string() << "\n";
                    return 1;
                }
                std::ofstream(dump / (board.name + ".txt"))
                    << "# " << what.str() << '\n'
                    << board_text(frame.letters, frame.size);
            }
        }
    }
    return 0;
}

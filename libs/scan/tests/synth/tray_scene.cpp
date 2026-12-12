// SPDX-License-Identifier: GPL-3.0-or-later
#include "tray_scene.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <fstream>
#include <map>
#include <numbers>
#include <sstream>
#include <stdexcept>

#include "rng.hpp"

namespace sns::scan::synth {

namespace {

constexpr double kDegrees = std::numbers::pi / 180.0;
// A glyph's raster: square, with the cap height this many of its pixels.
constexpr int kMaskSide = 192;
constexpr double kMaskCap = 112.0;

struct Vec3 {
    double x;
    double y;
    double z;
};

struct Mat3 {
    std::array<double, 9> m{1, 0, 0, 0, 1, 0, 0, 0, 1};
};

Mat3 operator*(const Mat3& a, const Mat3& b) {
    Mat3 out;
    for (std::size_t r = 0; r < 3; ++r) {
        for (std::size_t c = 0; c < 3; ++c) {
            double sum = 0.0;
            for (std::size_t k = 0; k < 3; ++k) {
                sum += a.m[r * 3 + k] * b.m[k * 3 + c];
            }
            out.m[r * 3 + c] = sum;
        }
    }
    return out;
}

Mat3 rot_x(double a) {
    return {{1, 0, 0, 0, std::cos(a), -std::sin(a), 0, std::sin(a), std::cos(a)}};
}
Mat3 rot_y(double a) {
    return {{std::cos(a), 0, std::sin(a), 0, 1, 0, -std::sin(a), 0, std::cos(a)}};
}
Mat3 rot_z(double a) {
    return {{std::cos(a), -std::sin(a), 0, std::sin(a), std::cos(a), 0, 0, 0, 1}};
}

double smoothstep(double edge0, double edge1, double x) {
    const double t = std::clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

double rounded_square(double x, double y, double half, double radius) {
    const double qx = std::abs(x) - (half - radius);
    const double qy = std::abs(y) - (half - radius);
    return std::hypot(std::max(qx, 0.0), std::max(qy, 0.0)) + std::min(std::max(qx, qy), 0.0) -
           radius;
}

// The project's dice of a size, each a list of faces (data/dice).
std::vector<std::vector<std::string>> dice_of(std::size_t size) {
    const std::string path = std::string(SNS_DICE_DIR) + "/" + std::to_string(size) + "x" +
                             std::to_string(size) + ".txt";
    std::ifstream file(path);
    std::vector<std::vector<std::string>> dice;
    std::string line;
    while (std::getline(file, line)) {
        if (line.empty() || line[0] == '#') {
            continue;
        }
        std::istringstream words(line);
        std::vector<std::string> faces;
        std::string face;
        while (words >> face) {
            faces.push_back(face);
        }
        if (!faces.empty()) {
            dice.push_back(std::move(faces));
        }
    }
    if (dice.size() < size * size) {
        throw std::runtime_error("no dice for this size in " + path);
    }
    return dice;
}

struct Die {
    std::string letters;
    std::size_t glyph = 0;
    bool underline = false;
    double brightness = 215.0;
    double offset_x = 0.0;
    double offset_y = 0.0;
    double body_turn = 0.0;  // radians
    double letter_turn = 0.0;
    double letter_x = 0.0;
    double letter_y = 0.0;
};

// What a condition varies.
struct Look {
    double tilt_low = 0.0;
    double tilt_high = 8.0;
    double fill_low = 0.62;  // the tray's share of the frame's height
    double fill_high = 0.88;
    double light = 0.10;
    double shadow_chance = 0.0;
    int glare_max = 0;
    double blur_low = 0.4;
    double blur_high = 0.9;
    double motion_chance = 0.0;
    double noise_low = 0.8;
    double noise_high = 2.5;
    double exposure_low = 0.88;
    double exposure_high = 1.06;
    bool busy = false;
};

Look look_for(TrayCondition condition) {
    Look look;
    switch (condition) {
        case TrayCondition::clean:
            break;
        case TrayCondition::angled:
            look.tilt_low = 15.0;
            look.tilt_high = 35.0;
            break;
        case TrayCondition::shadow:
            look.tilt_high = 18.0;
            look.light = 0.30;
            look.shadow_chance = 1.0;
            break;
        case TrayCondition::glare:
            look.tilt_high = 25.0;
            look.glare_max = 2;
            break;
        case TrayCondition::blur:
            look.tilt_high = 18.0;
            look.blur_low = 1.2;
            look.blur_high = 2.0;
            look.motion_chance = 0.4;
            break;
        case TrayCondition::dim:
            look.tilt_high = 18.0;
            look.exposure_low = 0.38;
            look.exposure_high = 0.55;
            look.noise_low = 3.0;
            look.noise_high = 6.5;
            break;
        case TrayCondition::busy:
            look.tilt_high = 18.0;
            look.fill_low = 0.52;
            look.fill_high = 0.72;
            look.busy = true;
            break;
        case TrayCondition::far:
            look.tilt_high = 18.0;
            look.fill_low = 0.36;
            look.fill_high = 0.48;
            break;
        case TrayCondition::mixed:
            look.tilt_high = 28.0;
            look.fill_low = 0.52;
            look.fill_high = 0.82;
            look.light = 0.22;
            look.shadow_chance = 0.5;
            look.glare_max = 1;
            look.blur_low = 0.6;
            look.blur_high = 1.4;
            look.noise_low = 1.5;
            look.noise_high = 4.5;
            look.exposure_low = 0.65;
            look.exposure_high = 1.05;
            break;
    }
    return look;
}

void gaussian_blur(std::vector<float>& image, int width, int height, double sigma) {
    if (sigma < 0.05) {
        return;
    }
    const int radius = static_cast<int>(std::ceil(3.0 * sigma));
    std::vector<float> kernel(static_cast<std::size_t>(2 * radius + 1));
    float total = 0.0F;
    for (int k = -radius; k <= radius; ++k) {
        const auto w = static_cast<float>(std::exp(-0.5 * k * k / (sigma * sigma)));
        kernel[static_cast<std::size_t>(k + radius)] = w;
        total += w;
    }
    for (float& w : kernel) {
        w /= total;
    }
    std::vector<float> across(image.size());
    for (int y = 0; y < height; ++y) {
        const float* row =
            image.data() + static_cast<std::size_t>(y) * static_cast<std::size_t>(width);
        float* out = across.data() + static_cast<std::size_t>(y) * static_cast<std::size_t>(width);
        for (int x = 0; x < width; ++x) {
            float sum = 0.0F;
            for (int k = -radius; k <= radius; ++k) {
                sum += kernel[static_cast<std::size_t>(k + radius)] *
                       row[std::clamp(x + k, 0, width - 1)];
            }
            out[x] = sum;
        }
    }
    for (int y = 0; y < height; ++y) {
        float* out = image.data() + static_cast<std::size_t>(y) * static_cast<std::size_t>(width);
        std::fill(out, out + width, 0.0F);
        for (int k = -radius; k <= radius; ++k) {
            const float w = kernel[static_cast<std::size_t>(k + radius)];
            const float* row =
                across.data() + static_cast<std::size_t>(std::clamp(y + k, 0, height - 1)) *
                                    static_cast<std::size_t>(width);
            for (int x = 0; x < width; ++x) {
                out[x] += w * row[x];
            }
        }
    }
}

// The mean along a short straight movement.
void motion_blur(std::vector<float>& image, int width, int height, double length, double angle) {
    const int steps = std::max(2, static_cast<int>(length));
    const std::vector<float> in = image;
    const double dx = std::cos(angle) * length / (steps - 1);
    const double dy = std::sin(angle) * length / (steps - 1);
    for (int y = 0; y < height; ++y) {
        for (int x = 0; x < width; ++x) {
            float sum = 0.0F;
            for (int s = 0; s < steps; ++s) {
                const double t = s - (steps - 1) / 2.0;
                const int sx = std::clamp(static_cast<int>(std::lround(x + t * dx)), 0, width - 1);
                const int sy = std::clamp(static_cast<int>(std::lround(y + t * dy)), 0, height - 1);
                sum += in[static_cast<std::size_t>(sy) * static_cast<std::size_t>(width) +
                          static_cast<std::size_t>(sx)];
            }
            image[static_cast<std::size_t>(y) * static_cast<std::size_t>(width) +
                  static_cast<std::size_t>(x)] = sum / static_cast<float>(steps);
        }
    }
}

struct Patch {
    Point centre;
    double half_w;
    double half_h;
    double cos_a;
    double sin_a;
    double value;
};

}  // namespace

const char* name(TrayCondition condition) noexcept {
    switch (condition) {
        case TrayCondition::clean:
            return "clean";
        case TrayCondition::angled:
            return "angled";
        case TrayCondition::shadow:
            return "shadow";
        case TrayCondition::glare:
            return "glare";
        case TrayCondition::blur:
            return "blur";
        case TrayCondition::dim:
            return "dim";
        case TrayCondition::busy:
            return "busy";
        case TrayCondition::far:
            return "far";
        case TrayCondition::mixed:
            return "mixed";
    }
    return "?";
}

std::vector<TrayFace> tray_faces() {
    return {{&face_grotesque(), true},
            {&face_rounded(), true},
            {&face_humanist(), true},
            {&face_unseen_lato(), false},
            {&face_unseen_andika(), false}};
}

std::vector<TraySpec> tray_corpus(TraySplit split, unsigned per_cell,
                                  const std::vector<TrayFace>& faces) {
    std::vector<TraySpec> specs;
    std::size_t next = 0;
    for (std::size_t c = 0; c < kTrayConditionCount; ++c) {
        for (std::size_t size = 3; size <= 6; ++size) {
            for (unsigned k = 0; k < per_cell; ++k) {
                TraySpec spec;
                spec.condition = static_cast<TrayCondition>(c);
                spec.split = split;
                spec.size = size;
                spec.index = k;
                spec.face = faces[next++ % faces.size()];
                specs.push_back(spec);
            }
        }
    }
    return specs;
}

Rendered render_tray(const TraySpec& spec) {
    const unsigned seed = (spec.split == TraySplit::tuning ? 11'000'000U : 12'000'000U) +
                          static_cast<unsigned>(spec.condition) * 100'000U +
                          static_cast<unsigned>(spec.size) * 1'000U + spec.index * 7U + 13U;
    Rng rng(seed);
    const Look look = look_for(spec.condition);
    const std::size_t size = spec.size;
    const OutlineFace& face = *spec.face.outlines;

    Rendered out;
    out.size = size;
    out.seed = seed;

    // --- the set: what every die of it shares ---------------------------------
    const double gap = rng.range(0.08, 0.20);
    const double corner = rng.range(0.10, 0.22);
    const double cap = rng.range(0.46, 0.60);  // the cap height, in die sides
    const double ink_value = rng.range(18.0, 75.0);
    const double die_value = rng.range(190.0, 232.0);
    const bool underlined = rng.chance(0.5);
    const bool dished = rng.chance(0.5);
    const double dish = dished ? rng.range(6.0, 16.0) : 0.0;
    const double tray_value = rng.chance(0.65) ? rng.range(28.0, 70.0) : rng.range(80.0, 135.0);
    out.gap = gap;
    out.glyph_height = cap;

    const double length = static_cast<double>(size) + static_cast<double>(size - 1) * gap;
    const double half = length / 2.0;
    const double margin = rng.range(0.22, 0.55);
    const double tray_half = half + margin;
    const double pitch = 1.0 + gap;

    // --- the shake -------------------------------------------------------------
    std::vector<std::vector<std::string>> set = dice_of(size);
    std::vector<Die> dice(size * size);
    for (std::size_t i = 0; i < dice.size(); ++i) {
        const std::size_t pick = i + rng.below(static_cast<std::uint32_t>(set.size() - i));
        std::swap(set[i], set[pick]);
        Die& die = dice[i];
        die.letters = set[i][rng.below(static_cast<std::uint32_t>(set[i].size()))];
        const auto glyph = glyph_index(die.letters);
        if (!glyph) {
            throw std::runtime_error("a die face that is not a glyph: " + die.letters);
        }
        die.glyph = *glyph;
        die.underline = underlined && (die.letters == "M" || die.letters == "W" ||
                                       die.letters == "N" || die.letters == "Z");
        die.brightness = die_value + rng.range(-10.0, 10.0);
        die.offset_x = rng.range(-0.035, 0.035);
        die.offset_y = rng.range(-0.035, 0.035);
        die.body_turn = rng.range(-4.0, 4.0) * kDegrees;
        const double quarter = 90.0 * rng.below(4);
        const double turn = quarter + rng.range(-3.0, 3.0);
        die.letter_turn = turn * kDegrees + die.body_turn;
        die.letter_x = rng.range(-0.025, 0.025);
        die.letter_y = rng.range(-0.025, 0.025);
        out.letters.push_back(die.letters);
        out.turns.push_back(std::fmod(die.letter_turn / kDegrees + 720.0, 360.0));
    }

    // One raster of each glyph the board shows.
    std::map<std::pair<std::size_t, bool>, std::vector<float>> masks;
    for (const Die& die : dice) {
        std::vector<float>& mask = masks[{die.glyph, die.underline}];
        if (mask.empty()) {
            mask.resize(static_cast<std::size_t>(kMaskSide) * kMaskSide);
            fill_glyph(face, die.glyph, {kMaskSide / 2.0, kMaskSide / 2.0, kMaskCap}, die.underline,
                       kMaskSide, kMaskSide, mask);
        }
    }

    // --- the view ---------------------------------------------------------------
    const double spin = rng.range(0.0, 360.0);
    const double tilt_direction = rng.range(0.0, 360.0) * kDegrees;
    const double tilt = rng.range(look.tilt_low, look.tilt_high) * kDegrees;
    const Mat3 rotation = rot_x(tilt * std::cos(tilt_direction)) *
                          rot_y(tilt * std::sin(tilt_direction)) * rot_z(spin * kDegrees);
    constexpr double kFocal = 900.0;
    const auto make = [&](double distance, double dx, double dy) {
        const double cx = kFrameWidth / 2.0 + dx;
        const double cy = kFrameHeight / 2.0 + dy;
        const auto& r = rotation.m;
        Homography h;
        h.m = {kFocal * r[0] + cx * r[6],
               kFocal * r[1] + cx * r[7],
               cx * distance,
               kFocal * r[3] + cy * r[6],
               kFocal * r[4] + cy * r[7],
               cy * distance,
               r[6],
               r[7],
               distance};
        return h;
    };
    double min_x = 0.0;
    double max_x = 0.0;
    double min_y = 0.0;
    double max_y = 0.0;
    const auto bounds = [&](const Homography& h) {
        min_x = min_y = 1e300;
        max_x = max_y = -1e300;
        for (const Point corner_at : {Point{-tray_half, -tray_half}, Point{tray_half, -tray_half},
                                      Point{tray_half, tray_half}, Point{-tray_half, tray_half}}) {
            const Point p = h.apply(corner_at);
            min_x = std::min(min_x, p.x);
            max_x = std::max(max_x, p.x);
            min_y = std::min(min_y, p.y);
            max_y = std::max(max_y, p.y);
        }
    };
    double distance =
        kFocal * (2.0 * tray_half) / (rng.range(look.fill_low, look.fill_high) * kFrameHeight);
    for (int attempt = 0; attempt < 30; ++attempt) {
        bounds(make(distance, 0.0, 0.0));
        if (max_x - min_x <= kFrameWidth - 40.0 && max_y - min_y <= kFrameHeight - 40.0) {
            break;
        }
        distance *= 1.06;
    }
    const double slack_x = std::max(0.0, (kFrameWidth - 40.0) - (max_x - min_x));
    const double slack_y = std::max(0.0, (kFrameHeight - 40.0) - (max_y - min_y));
    const double shift_x = 20.0 - min_x + rng.range(0.15, 0.85) * slack_x;
    const double shift_y = 20.0 - min_y + rng.range(0.15, 0.85) * slack_y;
    const Homography to_image = make(distance, shift_x, shift_y);
    bounds(to_image);
    const auto to_plane = inverse(to_image);
    if (!to_plane) {
        throw std::runtime_error("a view that cannot be inverted");
    }
    out.corners = {to_image.apply({-half, -half}), to_image.apply({half, -half}),
                   to_image.apply({half, half}), to_image.apply({-half, half})};

    // The side of a die that a tilted camera sees: the die's outline, shifted
    // away from the camera, drawn under its face.
    const double thickness = rng.range(0.35, 0.60);
    const Point side_shift{rotation.m[6] * thickness, rotation.m[7] * thickness};
    // Where the dice cast a shadow on the tray.
    const double lamp = rng.range(0.0, 360.0) * kDegrees;
    const Point shade_shift{std::cos(lamp) * 0.09, std::sin(lamp) * 0.09};

    // --- the table ---------------------------------------------------------------
    const double table = rng.range(60.0, 185.0);
    const double grain = rng.range(2.0, 14.0);
    const double grain_period = rng.range(14.0, 55.0);
    const double grain_angle = rng.range(0.0, std::numbers::pi);
    const bool checked = look.busy && rng.chance(0.5);
    const double check_period = rng.range(40.0, 90.0);
    const double check_depth = rng.range(25.0, 60.0);
    std::vector<Patch> things;
    const int wanted =
        look.busy ? 4 + static_cast<int>(rng.below(4)) : static_cast<int>(rng.below(3));
    for (int k = 0; k < wanted; ++k) {
        for (int attempt = 0; attempt < 30; ++attempt) {
            Patch thing;
            thing.half_w = rng.range(0.04, 0.14) * kFrameHeight;
            thing.half_h = rng.range(0.04, 0.16) * kFrameHeight;
            thing.centre = {rng.range(0.0, kFrameWidth), rng.range(0.0, kFrameHeight)};
            const double a = rng.range(0.0, std::numbers::pi);
            thing.cos_a = std::cos(a);
            thing.sin_a = std::sin(a);
            thing.value = rng.chance(0.6) ? rng.range(200.0, 245.0) : rng.range(15.0, 70.0);
            const double reach = std::hypot(thing.half_w, thing.half_h) + (look.busy ? 8.0 : 35.0);
            if (thing.centre.x + reach < min_x || thing.centre.x - reach > max_x ||
                thing.centre.y + reach < min_y || thing.centre.y - reach > max_y) {
                things.push_back(thing);
                break;
            }
        }
    }

    // --- light ---------------------------------------------------------------------
    const double light_x = rng.range(-look.light, look.light);
    const double light_y = rng.range(-look.light, look.light);
    const double vignette = rng.range(0.0, 0.22);
    const double exposure = rng.range(look.exposure_low, look.exposure_high);
    const Point middle = to_image.apply({0.0, 0.0});
    const double board_pixels = sns::scan::distance(out.corners[0], out.corners[1]);
    const bool shadowed = rng.chance(look.shadow_chance);
    const double shadow_angle = rng.range(0.0, 2.0 * std::numbers::pi);
    const double shadow_offset = rng.range(-0.30, 0.30) * board_pixels;
    const double shadow_softness = rng.range(10.0, 60.0);
    const double shadow_depth = rng.range(0.30, 0.55);
    struct Glare {
        Point centre;
        double ax;
        double ay;
        double angle;
        double amplitude;
    };
    std::vector<Glare> glares;
    if (look.glare_max > 0) {
        const int patches =
            1 + static_cast<int>(rng.below(static_cast<std::uint32_t>(look.glare_max)));
        for (int k = 0; k < patches; ++k) {
            const double s = rng.range(0.1, 0.9);
            const double t = rng.range(0.1, 0.9);
            const Point top = out.corners[0] * (1.0 - s) + out.corners[1] * s;
            const Point bottom = out.corners[3] * (1.0 - s) + out.corners[2] * s;
            glares.push_back({top * (1.0 - t) + bottom * t, rng.range(0.05, 0.18) * board_pixels,
                              rng.range(0.05, 0.18) * board_pixels, rng.range(0.0, 3.14),
                              rng.range(70.0, 160.0)});
        }
        // A thin streak.
        if (rng.chance(0.5)) {
            glares.push_back({middle, 0.6 * board_pixels, rng.range(2.5, 5.0), rng.range(0.0, 3.14),
                              rng.range(50.0, 110.0)});
        }
    }

    // --- the picture ------------------------------------------------------------
    const auto table_value = [&](double u, double v) {
        double value =
            table + grain * std::sin(2.0 * std::numbers::pi *
                                     (u * std::cos(grain_angle) + v * std::sin(grain_angle) +
                                      6.0 * std::sin(v / 71.0)) /
                                     grain_period);
        if (checked) {
            const bool a = std::fmod(u + 1000.0 * check_period, 2.0 * check_period) < check_period;
            const bool b = std::fmod(v + 1000.0 * check_period, 2.0 * check_period) < check_period;
            value += (a != b) ? check_depth : -check_depth * 0.4;
        }
        for (const Patch& thing : things) {
            const double dx = u - thing.centre.x;
            const double dy = v - thing.centre.y;
            const double x = dx * thing.cos_a + dy * thing.sin_a;
            const double y = -dx * thing.sin_a + dy * thing.cos_a;
            const double inside = std::min(thing.half_w - std::abs(x), thing.half_h - std::abs(y));
            const double t = smoothstep(-0.7, 0.7, inside);
            value = value * (1.0 - t) + thing.value * t;
        }
        return value;
    };

    const auto die_at = [&](Point p) -> const Die* {
        const int column = static_cast<int>(std::floor((p.x + half + gap / 2.0) / pitch));
        const int row = static_cast<int>(std::floor((p.y + half + gap / 2.0) / pitch));
        if (column < 0 || row < 0 || column >= static_cast<int>(size) ||
            row >= static_cast<int>(size)) {
            return nullptr;
        }
        return &dice[static_cast<std::size_t>(row) * size + static_cast<std::size_t>(column)];
    };
    const auto die_centre = [&](const Die& die) {
        const auto i = static_cast<std::size_t>(&die - dice.data());
        return Point{static_cast<double>(i % size) * pitch + 0.5 - half + die.offset_x,
                     static_cast<double>(i / size) * pitch + 0.5 - half + die.offset_y};
    };
    // The signed distance to the nearest die's outline, shifted.
    const auto outline = [&](Point p, Point shift) {
        const Point q{p.x - shift.x, p.y - shift.y};
        const Die* die = die_at(q);
        if (die == nullptr) {
            return 1.0;
        }
        const Point c = die_centre(*die);
        const double x = q.x - c.x;
        const double y = q.y - c.y;
        const double cs = std::cos(die->body_turn);
        const double sn = std::sin(die->body_turn);
        return rounded_square(x * cs + y * sn, -x * sn + y * cs, 0.5, corner);
    };

    const auto plane_value = [&](Point p, double footprint) {
        // The tray, with a lighter rim.
        const double edge = std::max(std::abs(p.x), std::abs(p.y));
        double value = tray_value;
        if (edge > tray_half - 0.12) {
            value += 22.0;
        }
        const auto cover = [&](double sd) { return std::clamp(0.5 - sd / footprint, 0.0, 1.0); };
        value *= 1.0 - 0.45 * cover(outline(p, shade_shift));
        const double side = cover(outline(p, side_shift));
        value = value * (1.0 - side) + die_value * 0.62 * side;

        const Die* die = die_at(p);
        if (die == nullptr) {
            return value;
        }
        const Point c = die_centre(*die);
        const double x = p.x - c.x;
        const double y = p.y - c.y;
        const double cs = std::cos(die->body_turn);
        const double sn = std::sin(die->body_turn);
        const double sd = rounded_square(x * cs + y * sn, -x * sn + y * cs, 0.5, corner);
        const double top = cover(sd);
        if (top <= 0.0) {
            return value;
        }
        // The face: darker at its rounded edge, lit more on one side, and on
        // some sets a shallow dish round the letter.
        double surface = die->brightness - 30.0 * (1.0 - smoothstep(0.0, 0.09, -sd)) +
                         7.0 * (x * std::cos(lamp) + y * std::sin(lamp)) * 2.0;
        if (dished) {
            const double r = std::hypot(x, y);
            surface -= dish * std::exp(-0.5 * (r - 0.43) * (r - 0.43) / (0.025 * 0.025));
        }
        // The letter, turned with the die.
        const double lx = x - die->letter_x;
        const double ly = y - die->letter_y;
        const double lc = std::cos(die->letter_turn);
        const double ls = std::sin(die->letter_turn);
        const double gx = (lx * lc + ly * ls) / cap * kMaskCap + kMaskSide / 2.0 - 0.5;
        const double gy = (-lx * ls + ly * lc) / cap * kMaskCap + kMaskSide / 2.0 - 0.5;
        if (gx >= 0.0 && gy >= 0.0 && gx < kMaskSide - 1 && gy < kMaskSide - 1) {
            const std::vector<float>& mask = masks.at({die->glyph, die->underline});
            const auto x0 = static_cast<int>(gx);
            const auto y0 = static_cast<int>(gy);
            const double tx = gx - x0;
            const double ty = gy - y0;
            const auto at = [&](int mx, int my) {
                return static_cast<double>(
                    mask[static_cast<std::size_t>(my) * kMaskSide + static_cast<std::size_t>(mx)]);
            };
            const double ink = (at(x0, y0) * (1 - tx) + at(x0 + 1, y0) * tx) * (1 - ty) +
                               (at(x0, y0 + 1) * (1 - tx) + at(x0 + 1, y0 + 1) * tx) * ty;
            surface = surface * (1.0 - ink) + ink_value * ink;
        }
        return value * (1.0 - top) + surface * top;
    };

    const std::size_t pixels = static_cast<std::size_t>(kFrameWidth) * kFrameHeight;
    std::vector<float> field(pixels);
    for (int v = 0; v < kFrameHeight; ++v) {
        for (int u = 0; u < kFrameWidth; ++u) {
            const double pu = u + 0.5;
            const double pv = v + 0.5;
            double value = 0.0;
            const Point p = to_plane->apply({pu, pv});
            if (std::abs(p.x) <= tray_half + 0.1 && std::abs(p.y) <= tray_half + 0.1) {
                const Point px = to_plane->apply({pu + 1.0, pv});
                const double footprint = std::hypot(px.x - p.x, px.y - p.y) / 2.0;
                for (int s = 0; s < 4; ++s) {
                    const Point q = to_plane->apply(
                        {pu + (s % 2 == 0 ? -0.25 : 0.25), pv + (s < 2 ? -0.25 : 0.25)});
                    value += std::abs(q.x) <= tray_half && std::abs(q.y) <= tray_half
                                 ? plane_value(q, footprint)
                                 : table_value(pu, pv);
                }
                value /= 4.0;
            } else {
                value = table_value(pu, pv);
            }

            value *= exposure * (1.0 + light_x * (2.0 * pu / kFrameWidth - 1.0) +
                                 light_y * (2.0 * pv / kFrameHeight - 1.0));
            const double rx = (pu / kFrameWidth - 0.5) * 2.0;
            const double ry = (pv / kFrameHeight - 0.5) * 2.0;
            value *= 1.0 - vignette * (rx * rx + ry * ry) / 2.0;
            if (shadowed) {
                const double across = (pu - middle.x) * std::cos(shadow_angle) +
                                      (pv - middle.y) * std::sin(shadow_angle) - shadow_offset;
                value *= 1.0 - shadow_depth * smoothstep(-shadow_softness, shadow_softness, across);
            }
            for (const Glare& g : glares) {
                const double dx = pu - g.centre.x;
                const double dy = pv - g.centre.y;
                const double x = dx * std::cos(g.angle) + dy * std::sin(g.angle);
                const double y = -dx * std::sin(g.angle) + dy * std::cos(g.angle);
                value +=
                    g.amplitude * std::exp(-((x * x) / (g.ax * g.ax) + (y * y) / (g.ay * g.ay)));
            }
            field[static_cast<std::size_t>(v) * kFrameWidth + static_cast<std::size_t>(u)] =
                static_cast<float>(std::min(value, 300.0));
        }
    }

    if (rng.chance(look.motion_chance)) {
        motion_blur(field, kFrameWidth, kFrameHeight, rng.range(4.0, 8.0),
                    rng.range(0.0, std::numbers::pi));
        gaussian_blur(field, kFrameWidth, kFrameHeight, 0.6);
    } else {
        gaussian_blur(field, kFrameWidth, kFrameHeight, rng.range(look.blur_low, look.blur_high));
    }
    const double noise = rng.range(look.noise_low, look.noise_high);
    out.image = GrayImage(kFrameWidth, kFrameHeight);
    for (std::size_t i = 0; i < pixels; ++i) {
        const double value = static_cast<double>(field[i]) + noise * rng.normal();
        out.image.pixels[i] = static_cast<std::uint8_t>(std::clamp(value + 0.5, 0.0, 255.0));
    }
    return out;
}

std::unique_ptr<LoadedFace> load_face(const std::filesystem::path& path) {
    std::ifstream file(path);
    auto face = std::make_unique<LoadedFace>();
    std::string line;
    std::size_t glyph = 0;
    bool any = false;
    while (std::getline(file, line)) {
        std::istringstream words(line);
        std::string key;
        words >> key;
        if (key == "face") {
            words >> face->name;
        } else if (key == "glyph") {
            std::string letters;
            words >> letters;
            const auto index = glyph_index(letters);
            if (!index) {
                return nullptr;
            }
            glyph = *index;
            face->outlines.glyphs[glyph] = {static_cast<std::uint16_t>(face->contours.size()), 0};
            any = true;
        } else if (key == "contour" && any) {
            const std::size_t first = face->points.size();
            int x = 0;
            int y = 0;
            while (words >> x >> y) {
                if (x < -3000 || x > 3000 || y < -3000 || y > 3000) {
                    return nullptr;
                }
                face->points.push_back(
                    {static_cast<std::int16_t>(x), static_cast<std::int16_t>(y)});
            }
            const std::size_t count = face->points.size() - first;
            if (count < 3 || face->points.size() > 65535 || face->contours.size() >= 65535) {
                return nullptr;
            }
            face->contours.push_back(
                {static_cast<std::uint16_t>(first), static_cast<std::uint16_t>(count)});
            ++face->outlines.glyphs[glyph].count;
        }
    }
    for (const OutlineGlyph& g : face->outlines.glyphs) {
        if (g.count == 0) {
            return nullptr;
        }
    }
    face->outlines.name = face->name;
    face->outlines.points = face->points;
    face->outlines.contours = face->contours;
    return face;
}

}  // namespace sns::scan::synth

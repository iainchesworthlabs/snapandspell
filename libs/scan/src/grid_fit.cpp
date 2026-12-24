// SPDX-License-Identifier: GPL-3.0-or-later
#include "grid_fit.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <deque>
#include <map>
#include <span>
#include <utility>

namespace sns::scan::detail {

namespace {

// Neighbouring dice are about the same size...
constexpr double kSameSize = 1.35;
// ...and their middles this many sides apart.
constexpr double kNearest = 0.92;
constexpr double kFarthest = 1.75;
// A die is where the lattice says if it is within this share of a pitch.
constexpr double kOnLattice = 0.30;
// The fewest dice a grid is fitted to.
constexpr std::size_t kFewestDice = 6;
// A place is worth having on the board if it looks this much like a die.
constexpr double kWorth = 0.55;
// How many lattices are weighed against each other, and the share of a square's
// places that must look like dice for it to be one of them.
constexpr std::size_t kLatticesTried = 4;
constexpr double kFilledToCompete = 0.75;

struct Place {
    int i = 0;
    int j = 0;
    std::size_t spot = 0;
};

bool alike(const DieSpot& a, const DieSpot& b) {
    const double ratio = a.side / b.side;
    return ratio > 1.0 / kSameSize && ratio < kSameSize;
}

double length_of(Point p) {
    return std::hypot(p.x, p.y);
}

// The lattice grown from one die: its neighbour, theirs, and so on, the two
// steps of the lattice taken from the last pair seen so that perspective is
// followed.
std::vector<Place> grow(std::span<const DieSpot> spots, std::size_t seed) {
    const DieSpot& first = spots[seed];
    // The two steps from the seed: to its nearest neighbour, and to the nearest
    // one about at right angles to that.
    std::vector<std::pair<double, Point>> near;
    for (std::size_t k = 0; k < spots.size(); ++k) {
        if (k == seed || !alike(first, spots[k])) {
            continue;
        }
        const Point step = spots[k].centre - first.centre;
        const double d = length_of(step) / ((first.side + spots[k].side) / 2.0);
        if (d >= kNearest && d <= kFarthest) {
            near.emplace_back(d, step);
        }
    }
    std::ranges::sort(near, {}, [](const auto& n) { return n.first; });
    if (near.empty()) {
        return {};
    }
    const Point u = near.front().second;
    Point v{};
    bool have_v = false;
    for (const auto& [d, step] : near) {
        const double cosine = (u.x * step.x + u.y * step.y) / (length_of(u) * length_of(step));
        if (std::abs(cosine) < 0.42) {
            v = step;
            have_v = true;
            break;
        }
    }
    if (!have_v) {
        return {};
    }
    // (u, v) turn clockwise on the screen, as x and y do.
    if (u.x * v.y - u.y * v.x < 0.0) {
        v = v * -1.0;
    }

    struct Node {
        Place place;
        Point u;
        Point v;
    };
    std::vector<Place> places{{0, 0, seed}};
    std::map<std::pair<int, int>, bool> taken{{{0, 0}, true}};
    std::vector<bool> used(spots.size(), false);
    used[seed] = true;
    std::deque<Node> open{{places.front(), u, v}};
    while (!open.empty()) {
        const Node node = open.front();
        open.pop_front();
        const DieSpot& here = spots[node.place.spot];
        for (int direction = 0; direction < 4; ++direction) {
            const bool along_u = direction < 2;
            const int sign = direction % 2 == 0 ? 1 : -1;
            const Point step = (along_u ? node.u : node.v) * static_cast<double>(sign);
            // One place along, or two where a die between was not seen.
            for (int hops = 1; hops <= 2; ++hops) {
                const Point wanted = here.centre + step * static_cast<double>(hops);
                std::size_t best = spots.size();
                double nearest = kOnLattice * length_of(step);
                for (std::size_t k = 0; k < spots.size(); ++k) {
                    const double off = distance(spots[k].centre, wanted);
                    if (!used[k] && off < nearest && alike(here, spots[k])) {
                        nearest = off;
                        best = k;
                    }
                }
                if (best == spots.size()) {
                    continue;
                }
                Place place{node.place.i + (along_u ? sign * hops : 0),
                            node.place.j + (along_u ? 0 : sign * hops), best};
                if (std::abs(place.i) > 12 || std::abs(place.j) > 12 ||
                    taken.contains({place.i, place.j})) {
                    break;
                }
                taken[{place.i, place.j}] = true;
                used[best] = true;
                places.push_back(place);
                Node next{place, node.u, node.v};
                const Point seen =
                    (spots[best].centre - here.centre) * (static_cast<double>(sign) / hops);
                (along_u ? next.u : next.v) = seen;
                open.push_back(next);
                break;
            }
        }
    }
    return places;
}

// The perspective map from lattice places to picture points that fits them best
// by least squares, or nothing if they do not determine one.
std::optional<Homography> fit(std::span<const Place> places, std::span<const DieSpot> spots) {
    // Picture points are shifted and scaled to about the size of the lattice's
    // numbers, so that the equations are well conditioned.
    Point mean{0.0, 0.0};
    double side = 0.0;
    for (const Place& p : places) {
        mean = mean + spots[p.spot].centre;
        side += spots[p.spot].side;
    }
    const auto n = static_cast<double>(places.size());
    mean = mean * (1.0 / n);
    side /= n;
    if (!(side > 0.0)) {
        return std::nullopt;
    }

    std::array<std::array<double, 9>, 8> normal{};
    const auto add = [&](const std::array<double, 8>& row, double value, double weight) {
        for (std::size_t r = 0; r < 8; ++r) {
            for (std::size_t c = 0; c < 8; ++c) {
                normal[r][c] += weight * row[r] * row[c];
            }
            normal[r][8] += weight * row[r] * value;
        }
    };
    for (const Place& p : places) {
        const Point at = (spots[p.spot].centre - mean) * (1.0 / side);
        const double i = p.i;
        const double j = p.j;
        add({i, j, 1.0, 0.0, 0.0, 0.0, -at.x * i, -at.x * j}, at.x, 1.0);
        add({0.0, 0.0, 0.0, i, j, 1.0, -at.y * i, -at.y * j}, at.y, 1.0);
    }
    // A little weight against perspective, which a few dice in a line cannot
    // measure and would otherwise be free to invent.
    add({0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0}, 0.0, 0.5);
    add({0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0}, 0.0, 0.5);

    for (std::size_t column = 0; column < 8; ++column) {
        const auto size_in_column = [column](const std::array<double, 9>& row) {
            return std::abs(row[column]);
        };
        const auto pivot =
            std::ranges::max_element(std::span(normal).subspan(column), {}, size_in_column);
        if (size_in_column(*pivot) < 1e-9) {
            return std::nullopt;
        }
        std::swap(normal[column], *pivot);
        for (std::size_t r = 0; r < 8; ++r) {
            if (r == column) {
                continue;
            }
            const double factor = normal[r][column] / normal[column][column];
            for (std::size_t c = column; c < 9; ++c) {
                normal[r][c] -= factor * normal[column][c];
            }
        }
    }
    std::array<double, 8> h{};
    for (std::size_t r = 0; r < 8; ++r) {
        h[r] = normal[r][8] / normal[r][r];
    }
    // Back to the picture's pixels.
    Homography out;
    out.m = {side * h[0] + mean.x * h[6],
             side * h[1] + mean.x * h[7],
             side * h[2] + mean.x,
             side * h[3] + mean.y * h[6],
             side * h[4] + mean.y * h[7],
             side * h[5] + mean.y,
             h[6],
             h[7],
             1.0};
    return out;
}

// Every spot that lies on the fitted lattice, one to a place.
std::vector<Place> gather(const Homography& h, std::span<const DieSpot> spots, double side) {
    const std::optional<Homography> back = inverse(h);
    std::vector<Place> places;
    if (!back) {
        return places;
    }
    std::map<std::pair<int, int>, std::pair<double, std::size_t>> best;
    for (std::size_t k = 0; k < spots.size(); ++k) {
        const double ratio = spots[k].side / side;
        if (ratio < 0.65 || ratio > 1.5) {
            continue;
        }
        const Point at = back->apply(spots[k].centre);
        // Asked this way round, so that a place that is not a number is far off too.
        const bool near = std::abs(at.x) < 14.0 && std::abs(at.y) < 14.0;
        if (!near) {
            continue;
        }
        const int i = static_cast<int>(std::lround(at.x));
        const int j = static_cast<int>(std::lround(at.y));
        const double off = std::hypot(at.x - i, at.y - j);
        if (off > kOnLattice) {
            continue;
        }
        const auto found = best.find({i, j});
        if (found == best.end() || off < found->second.first) {
            best[{i, j}] = {off, k};
        }
    }
    for (const auto& [at, spot] : best) {
        places.push_back({at.first, at.second, spot.second});
    }
    return places;
}

// What is at a place of the lattice and round it.
struct Contrast {
    // The brightness inside where a die's face would be, clear of its letter.
    double face = 0.0;
    // How much darker than that the sides of the cell are, where the gaps would
    // be, taking the second weakest of the four: a die has darkness all round,
    // less a side that a highlight or its neighbour's edge brightens.
    double edge = 0.0;
    // How much darker than the face the darkest of the middle is: the letter.
    double mark = 0.0;
};

Contrast contrast_at(const GrayImage& image, const Homography& h, int i, int j) {
    const auto at = [&](double di, double dj) {
        const Point p = h.apply({i + di, j + dj});
        return sample(image, p.x, p.y);
    };
    std::array<double, 8> inside{at(-0.30, -0.30), at(0.30, -0.30), at(0.30, 0.30), at(-0.30, 0.30),
                                 at(0.0, -0.33),   at(0.33, 0.0),   at(0.0, 0.33),  at(-0.33, 0.0)};
    std::ranges::sort(inside);
    Contrast contrast;
    contrast.face = (inside[4] + inside[5]) / 2.0;

    std::array<double, 4> sides{};
    for (std::size_t side = 0; side < sides.size(); ++side) {
        std::array<double, 5> along{};
        for (std::size_t k = 0; k < along.size(); ++k) {
            const double t = -0.30 + 0.15 * static_cast<double>(k);
            const double out = side % 2 == 0 ? -0.5 : 0.5;
            along[k] = side < 2 ? at(out, t) : at(t, out);
        }
        std::ranges::sort(along);
        sides[side] = contrast.face - along[2];
    }
    std::ranges::sort(sides);
    contrast.edge = sides[1];

    std::array<double, 25> middle{};
    for (std::size_t k = 0; k < middle.size(); ++k) {
        const std::size_t down = k / 5;
        middle[k] =
            at(-0.18 + 0.09 * static_cast<double>(k % 5), -0.18 + 0.09 * static_cast<double>(down));
    }
    std::ranges::sort(middle);
    contrast.mark = contrast.face - middle[2];
    return contrast;
}

// Whether a die-shaped blob has something printed in the middle of it. A square
// of a checked cloth or a floor tile is a blob shaped like a die with nothing on
// it.
bool marked(const GrayImage& image, const DieSpot& spot) {
    std::array<double, 49> values{};
    const double reach = 0.30 * spot.side;
    for (std::size_t k = 0; k < values.size(); ++k) {
        const std::size_t down = k / 7;
        values[k] = sample(image, spot.centre.x + reach * (static_cast<double>(k % 7) / 3.0 - 1.0),
                           spot.centre.y + reach * (static_cast<double>(down) / 3.0 - 1.0));
    }
    std::ranges::sort(values);
    // A fifth of the way from the darkest and from the brightest.
    return values[42] - values[3] > 0.25 * values[42] && values[42] - values[3] > 22.0;
}

bool on_picture(const GrayImage& image, const Homography& h, int i, int j) {
    const Point p = h.apply({static_cast<double>(i), static_cast<double>(j)});
    return p.x >= 0.0 && p.y >= 0.0 && p.x < image.width && p.y < image.height;
}

// A grid and how much it is like a board of dice.
struct Candidate {
    Grid grid;
    // The score of its square of places, weighted by how sharply they stand out
    // and how dark what is printed on them is.
    double merit = 0.0;
};

// The board a lattice holds, if it holds one.
std::optional<Candidate> board_of(const GrayImage& image, std::span<const DieSpot> spots,
                                  std::vector<Place> lattice, std::size_t min_size,
                                  std::size_t max_size) {
    std::vector<double> sides;
    sides.reserve(lattice.size());
    for (const Place& p : lattice) {
        sides.push_back(spots[p.spot].side);
    }
    std::ranges::nth_element(sides, sides.begin() + static_cast<std::ptrdiff_t>(sides.size() / 2));
    const double side = sides[sides.size() / 2];

    // Fit, take in whatever else lies on the fit, and fit again.
    std::vector<Place> places = std::move(lattice);
    std::optional<Homography> h = fit(places, spots);
    for (int pass = 0; pass < 2 && h; ++pass) {
        std::vector<Place> more = gather(*h, spots, side);
        if (more.size() < kFewestDice) {
            break;
        }
        places = std::move(more);
        h = fit(places, spots);
    }
    if (!h) {
        return std::nullopt;
    }

    // What a die on this board looks like, from the dice that were seen.
    std::vector<double> steps;
    std::vector<double> faces;
    std::vector<double> marks;
    double pitch = 0.0;
    for (const Place& p : places) {
        const Contrast c = contrast_at(image, *h, p.i, p.j);
        steps.push_back(c.edge);
        faces.push_back(c.face);
        marks.push_back(c.mark);
        const Point a = h->apply({p.i - 0.5, static_cast<double>(p.j)});
        const Point b = h->apply({p.i + 0.5, static_cast<double>(p.j)});
        const Point d = h->apply({static_cast<double>(p.i), p.j - 0.5});
        const Point e = h->apply({static_cast<double>(p.i), p.j + 0.5});
        pitch += (distance(a, b) + distance(d, e)) / 2.0;
    }
    pitch /= static_cast<double>(places.size());
    std::ranges::nth_element(steps, steps.begin() + static_cast<std::ptrdiff_t>(steps.size() / 2));
    std::ranges::nth_element(faces, faces.begin() + static_cast<std::ptrdiff_t>(faces.size() / 2));
    const double step = steps[steps.size() / 2];
    const double face = faces[faces.size() / 2];
    std::ranges::nth_element(marks, marks.begin() + static_cast<std::ptrdiff_t>(marks.size() / 2));
    const double printed = marks[marks.size() / 2];
    if (!(step > 10.0) || !(pitch > 0.0)) {
        return std::nullopt;
    }

    int low_i = places.front().i;
    int high_i = low_i;
    int low_j = places.front().j;
    int high_j = low_j;
    std::map<std::pair<int, int>, bool> seen;
    for (const Place& p : places) {
        low_i = std::min(low_i, p.i);
        high_i = std::max(high_i, p.i);
        low_j = std::min(low_j, p.j);
        high_j = std::max(high_j, p.j);
        seen[{p.i, p.j}] = true;
    }
    // How like a die each place is, a little way beyond the dice seen: a die has
    // a face about as bright as the others and darkness round it.
    const int reach = 3;
    const int left = low_i - reach;
    const int top = low_j - reach;
    const int across = high_i - low_i + 1 + 2 * reach;
    const int down = high_j - low_j + 1 + 2 * reach;
    if (across > 32 || down > 32) {
        return std::nullopt;
    }
    std::vector<double> likeness(static_cast<std::size_t>(across) * static_cast<std::size_t>(down),
                                 0.0);
    for (int y = 0; y < down; ++y) {
        for (int x = 0; x < across; ++x) {
            const int i = left + x;
            const int j = top + y;
            double value = 0.0;
            if (seen.contains({i, j})) {
                value = 1.0;
            } else if (on_picture(image, *h, i, j)) {
                const Contrast c = contrast_at(image, *h, i, j);
                const double edge = std::clamp(c.edge / (0.6 * step), 0.0, 1.0);
                const double bright = std::clamp(1.8 - std::abs(c.face - face) / step, 0.0, 1.0);
                const double mark = std::clamp(c.mark / (0.5 * step), 0.0, 1.0);
                value = edge * bright * (0.55 + 0.45 * mark);
            }
            likeness[static_cast<std::size_t>(y) * static_cast<std::size_t>(across) +
                     static_cast<std::size_t>(x)] = value;
        }
    }

    // The square of places that is most dice and least anything else.
    double best_score = 0.0;
    int best_i = 0;
    int best_j = 0;
    int best_n = 0;
    std::size_t best_dice = 0;
    double best_filled = 0.0;
    for (int n = static_cast<int>(min_size); std::cmp_less_equal(n, max_size); ++n) {
        for (int y = 0; y + n <= down; ++y) {
            for (int x = 0; x + n <= across; ++x) {
                double score = 0.0;
                std::size_t dice = 0;
                std::size_t filled = 0;
                for (int b = 0; b < n; ++b) {
                    for (int a = 0; a < n; ++a) {
                        const double value = likeness[static_cast<std::size_t>(y + b) *
                                                          static_cast<std::size_t>(across) +
                                                      static_cast<std::size_t>(x + a)];
                        score += value - kWorth;
                        filled += value > kWorth ? 1U : 0U;
                        dice += seen.contains({left + x + a, top + y + b}) ? 1U : 0U;
                    }
                }
                if (dice < kFewestDice) {
                    continue;
                }
                if (score > best_score) {
                    best_score = score;
                    best_i = left + x;
                    best_j = top + y;
                    best_n = n;
                    best_dice = dice;
                    best_filled = static_cast<double>(filled) / static_cast<double>(n * n);
                }
            }
        }
    }
    if (best_n == 0) {
        return std::nullopt;
    }

    Grid grid;
    grid.cells = static_cast<std::size_t>(best_n);
    grid.dice = best_dice;
    grid.die_side = side;
    grid.die_share = std::clamp(side / pitch, 0.70, 0.95);
    grid.filled = best_filled;
    const double half = grid.die_share / 2.0;
    const double i0 = best_i - half;
    const double j0 = best_j - half;
    const double i1 = best_i + best_n - 1 + half;
    const double j1 = best_j + best_n - 1 + half;
    Quad corners{h->apply({i0, j0}), h->apply({i1, j0}), h->apply({i1, j1}), h->apply({i0, j1})};
    for (const Point& p : corners) {
        if (!std::isfinite(p.x) || !std::isfinite(p.y) || std::abs(p.x) > 4.0 * image.width ||
            std::abs(p.y) > 4.0 * image.height) {
            return std::nullopt;
        }
    }
    if (signed_area(corners) <= 0.0) {
        return std::nullopt;
    }
    grid.corners = rotate_to_upright(corners);
    return Candidate{grid, best_score * step * std::max(printed, 1.0)};
}

}  // namespace

std::optional<Grid> fit_grid(const GrayImage& image, std::span<const DieSpot> candidates,
                             std::size_t min_size, std::size_t max_size) {
    std::vector<DieSpot> spots;
    for (const DieSpot& candidate : candidates) {
        if (marked(image, candidate)) {
            spots.push_back(candidate);
        }
    }
    if (spots.size() < kFewestDice || min_size < 2 || max_size < min_size) {
        return std::nullopt;
    }
    // The lattices grown from the dice. A die already in a big one would grow the
    // same again.
    std::vector<std::vector<Place>> lattices;
    std::vector<bool> covered(spots.size(), false);
    int tries = 0;
    for (std::size_t seed = 0; seed < spots.size() && tries < 60; ++seed) {
        if (covered[seed]) {
            continue;
        }
        ++tries;
        std::vector<Place> places = grow(spots, seed);
        if (places.size() >= kFewestDice) {
            for (const Place& p : places) {
                covered[p.spot] = true;
            }
            lattices.push_back(std::move(places));
        }
    }
    // The biggest few are looked at, and the one most like dice is taken: the
    // squares of a checked cloth make a bigger lattice than a small board, and a
    // fainter one.
    std::ranges::stable_sort(lattices, std::ranges::greater{},
                             [](const std::vector<Place>& l) { return l.size(); });
    std::optional<Candidate> best;
    for (std::size_t k = 0; k < lattices.size() && k < kLatticesTried; ++k) {
        std::optional<Candidate> found =
            board_of(image, spots, std::move(lattices[k]), min_size, max_size);
        if (found && found->grid.filled >= kFilledToCompete &&
            (!best || found->merit > best->merit)) {
            best = found;
        }
    }
    if (!best) {
        return std::nullopt;
    }
    return best->grid;
}

}  // namespace sns::scan::detail

// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/app/sound_backend.hpp"

#include <QFile>
#include <QString>
#include <cstddef>
#include <span>

#include "sns/platform/audio_output.hpp"

// Compiled when Qt Multimedia is not in the kit. The cue goes to the platform's own output
// (sns/platform/audio_output.hpp: Web Audio in the browser), and where the platform has none
// nothing is played: the engine still counts the cue as a request, so the wiring is the same and a
// build without sound is still a working game.

namespace sns::app {
namespace {

// The resource the Multimedia variant plays, by the same stem; empty if there is none.
[[nodiscard]] QByteArray read_asset(std::string_view asset) {
    const QString stem = QString::fromUtf8(asset.data(), static_cast<qsizetype>(asset.size()));
    QFile file(QStringLiteral(":/sounds/") + stem + QStringLiteral(".wav"));
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }
    return file.readAll();
}

[[nodiscard]] std::span<const std::byte> as_span(const QByteArray& bytes) {
    return {reinterpret_cast<const std::byte*>(bytes.constData()),
            static_cast<std::size_t>(bytes.size())};
}

}  // namespace

SoundBackend::SoundBackend() = default;

SoundBackend::~SoundBackend() = default;

bool SoundBackend::available() const {
    return sns::platform::audio_output_available();
}

void SoundBackend::play(std::string_view asset, double volume) {
    if (!available()) {
        return;
    }
    const QByteArray bytes = read_asset(asset);
    if (!bytes.isEmpty()) {
        sns::platform::play_wav(asset, as_span(bytes), volume);
    }
}

void SoundBackend::loop(std::string_view asset, double volume) {
    if (!available()) {
        return;
    }
    if (loop_asset_ != asset) {
        loop_asset_ = asset;
        loop_bytes_ = read_asset(asset);
    }
    if (!loop_bytes_.isEmpty()) {
        sns::platform::loop_wav(asset, as_span(loop_bytes_), volume);
    }
}

void SoundBackend::stop_loop() {
    sns::platform::stop_loop();
}

}  // namespace sns::app

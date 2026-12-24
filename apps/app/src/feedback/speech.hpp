// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QString>
#include <QTimer>
#include <functional>
#include <memory>

#include "speech_queue.hpp"

namespace sns::app {

// The device's own voice, over Qt TextToSpeech when the application was built
// with it and silently nothing when it was not. Whole words and sentences only:
// the isolated phonemes of the sound-it-out sequence are recordings the reviewer
// owns (docs/design/phonics.md), which SoundSequencePlayer plays; the voice
// never stands in for one, because letter names are not the sounds a child is
// learning. It never captures audio: speech is output only.
//
// There are two voices. The words of the board are said by an English one; Pip's
// sentences by one of the interface's language (setLanguage), and by none where the
// device has no voice for it: a sentence read by the rules of another language helps
// nobody, and it is on the screen. SpeechQueue says whose turn it is.
//
// A build or a device with no voice engine answers available() false and every
// say() is a harmless request. The application's policy decides whether a word
// is said at all (Sound it out, and the master Sound switch); this class does
// not read the settings.
class Speech : public QObject {
    Q_OBJECT

    // Whether the platform has a text-to-speech engine at all.
    Q_PROPERTY(bool available READ available CONSTANT)
    // The name of the voice that says the words, as the platform gives it, or empty
    // where there is none. Chosen when first asked for or when the first word is said
    // (voice_choice.hpp), and not changed after, so it is constant. Shown in the
    // parent area so that a voice that sounds wrong can be named.
    Q_PROPERTY(QString voiceName READ voiceName CONSTANT)
    // How many utterances have been asked for. A request, not a voice heard.
    Q_PROPERTY(int utterances READ utterances NOTIFY spoken)

public:
    explicit Speech(QObject* parent = nullptr);
    ~Speech() override;

    [[nodiscard]] bool available() const;
    [[nodiscard]] int utterances() const;
    [[nodiscard]] QString voiceName() const;
    // The name of the voice of Pip's sentences, or empty where the device has none for
    // the language.
    [[nodiscard]] QString lineVoiceName() const;

    // The interface's language, one of the codes of sns::languages ("en" at first).
    void setLanguage(const QString& language);

    // The whole word, through the platform's voice. `volume` is 0 to 1. False,
    // and nothing said, for an empty word.
    bool say_word(const QString& word, double volume = 1.0);

    // Where the voice goes instead of the platform's engine: a test that must not
    // speak, or a tool. The utterance is still counted and reported. An empty
    // function puts the engine back.
    using Output = std::function<void(const QString& text, double volume)>;
    void setOutput(Output output);

    // A sentence or a picture's name, through the platform's voice. False, and
    // nothing said, for an empty text.
    bool say_text(const QString& text, double volume = 1.0);

    // A sentence of Pip's, through the voice of the interface's language. It waits for
    // what is being said to end, and takes the place of a sentence already waiting;
    // `now` says it at once instead. False, and nothing said, for an empty text.
    bool say_line(const QString& text, double volume = 1.0, bool now = false);

    // Stops whatever is being said, and forgets what waits. Safe when nothing is.
    void stop();

signals:
    void spoken(const QString& text);

private:
    bool say(Utterance utterance, bool now);
    void start(const Utterance& utterance);
    [[nodiscard]] bool speaking() const;
    void sayWaiting();

    class Impl;
    std::unique_ptr<Impl> impl_;
};

}  // namespace sns::app

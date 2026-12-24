// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QtQml/qqmlregistration.h>
#include <QAbstractListModel>
#include <QString>
#include <vector>

namespace sns::app {

// The slot row: one row for each goal word of the board, shortest first and
// then alphabetically, in an order that does not change while the board is
// played. Empty on an Open board.
class GoalSlotModel : public QAbstractListModel {
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("A GoalModel owns its slots")

    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    // The roles, by their names in QML.
    enum Role {
        lettersRole = Qt::UserRole + 1,  // letters: int, the word's length
        familyRole,     // family: "animals", ... "transport", or "" for a word in no family
        foundRole,      // found: bool
        wordRole,       // word: lower-case; "" until found
        justFoundRole,  // justFound: true for the slot filled last
        hintedRole,     // hinted: true for the slot the help showing is about
        rescuedRole,    // rescued: found, but by Pip and not by the child
    };

    struct Slot {
        QString word;  // lower-case, whether found or not
        QString family;
        bool found = false;
        bool rescued = false;
    };

    using QAbstractListModel::QAbstractListModel;

    [[nodiscard]] int rowCount(const QModelIndex& parent = {}) const override;
    [[nodiscard]] QVariant data(const QModelIndex& index, int role) const override;
    [[nodiscard]] QHash<int, QByteArray> roleNames() const override;
    [[nodiscard]] int count() const { return static_cast<int>(slots_.size()); }

    // A new board's slots.
    void reset(std::vector<Slot> slots);
    void fill(int row);
    // Filled by Pip at the end of a board: found, and not the child's find.
    void fillRescued(int row);
    // The slot the help is about, or -1.
    void setHinted(int row);

signals:
    void countChanged();

private:
    void changed(int row);

    // Not `slots`: Qt makes that word a macro.
    std::vector<Slot> slots_;
    int just_found_ = -1;
    int hinted_ = -1;
};

}  // namespace sns::app

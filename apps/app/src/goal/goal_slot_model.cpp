// SPDX-License-Identifier: GPL-3.0-or-later
#include "goal_slot_model.hpp"

#include <utility>

namespace sns::app {

int GoalSlotModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : count();
}

QVariant GoalSlotModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= count()) {
        return {};
    }
    const Slot& slot = slots_[static_cast<std::size_t>(index.row())];
    switch (role) {
        case lettersRole:
            return static_cast<int>(slot.word.size());
        case familyRole:
            return slot.family;
        case foundRole:
            return slot.found;
        case wordRole:
            return slot.found ? slot.word : QString{};
        case justFoundRole:
            return index.row() == just_found_;
        case hintedRole:
            return index.row() == hinted_;
        case rescuedRole:
            return slot.rescued;
        default:
            return {};
    }
}

QHash<int, QByteArray> GoalSlotModel::roleNames() const {
    return {{lettersRole, "letters"}, {familyRole, "family"},       {foundRole, "found"},
            {wordRole, "word"},       {justFoundRole, "justFound"}, {hintedRole, "hinted"},
            {rescuedRole, "rescued"}};
}

void GoalSlotModel::reset(std::vector<Slot> slots_in) {
    const int before = count();
    beginResetModel();
    slots_ = std::move(slots_in);
    just_found_ = -1;
    hinted_ = -1;
    endResetModel();
    if (count() != before) {
        emit countChanged();
    }
}

void GoalSlotModel::changed(int row) {
    if (row >= 0 && row < count()) {
        const QModelIndex at = index(row);
        emit dataChanged(at, at);
    }
}

void GoalSlotModel::fill(int row) {
    if (row < 0 || row >= count()) {
        return;
    }
    const int before = std::exchange(just_found_, row);
    slots_[static_cast<std::size_t>(row)].found = true;
    changed(before);
    changed(row);
}

void GoalSlotModel::fillRescued(int row) {
    if (row < 0 || row >= count()) {
        return;
    }
    slots_[static_cast<std::size_t>(row)].rescued = true;
    fill(row);
}

void GoalSlotModel::setHinted(int row) {
    if (row == hinted_) {
        return;
    }
    const int before = std::exchange(hinted_, row);
    changed(before);
    changed(row);
}

}  // namespace sns::app

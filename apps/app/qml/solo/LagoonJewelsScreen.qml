// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell

// My jewels, as the window shows it: CollectionView over a goal model of its own, which reads the same
// progress the play screen writes. It takes what JewelsScreen takes (`controller`, `closed`,
// `playRequested`). Apart from CollectionView so that a test can give that one its own data.
CollectionView {
    goals: GoalModel {}
}

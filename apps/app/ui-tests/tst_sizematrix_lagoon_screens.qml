// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.Parent

// The size matrix over Lagoon's Home, My jewels and the parent area (the gate, and the area with its gate
// open on the dashboard): 900x620, 900x1200, 1024x768, 2400x1200 and 150% text, with the phones and
// tablets after them. Every control that takes Tab focus is at least 48 dp each way, wholly inside the
// window and the Flickable that holds it, carries no truncated label and sits on no other control. The
// screens read the demo data of the suites' own fixture.
SizeMatrixCase {
    name: "SizeMatrixLagoonScreens"
    subjects: [homeComponent, jewelsComponent, gateComponent, areaOpenComponent]

    Component { id: homeComponent; LagoonHome { controller: parentController; showBackground: false } }
    Component { id: jewelsComponent; CollectionView { controller: parentController; showBackground: false } }
    Component { id: gateComponent; LagoonParentArea { controller: parentController; showBackground: false } }
    // The parent area with its gate open: its bar carries the four tabs.
    Component {
        id: areaOpenComponent
        LagoonParentArea {
            controller: parentController
            showBackground: false
            Component.onCompleted: parentController.unlockForAssistiveTechnology()
        }
    }
}

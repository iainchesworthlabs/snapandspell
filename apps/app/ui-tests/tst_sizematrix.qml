// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.LagoonGallery

// The size matrix over the Lagoon kit's own components (the gallery's buttons and goals pages):
// 900x620, 900x1200, 1024x768, 2400x1200 and 150% text. Every interactive item is at least 48 dp each
// way, wholly inside the window, and carries no truncated label. A screen stream adds its own suite
// beside this one - copy it, name its screen as the subject - or adds the screen here.
SizeMatrixCase {
    name: "SizeMatrixKit"
    subjects: [buttonsComponent, goalsComponent]
    // The gallery is a developer's page, and its two captions run past a phone at big text.
    knownIssues: ["A slot: empty, filled, just filled", "Jewels: a shape for each family"]

    Component { id: buttonsComponent; LagoonGallery { page: "buttons" } }
    Component { id: goalsComponent; LagoonGallery { page: "goals" } }
}

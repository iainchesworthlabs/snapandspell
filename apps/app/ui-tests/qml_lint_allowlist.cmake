# SPDX-License-Identifier: GPL-3.0-or-later
# The offences the QML lint (check_qml_literals.cmake) still allows, per rule and
# per file: "path under apps/app/qml=count". It is a ceiling that only goes down.
# A screen stream that fixes its file lowers (or deletes) its own lines here; a
# count above its line, or a file with no line, fails quick.lint. Rules are
# described at the top of check_qml_literals.cmake. The Lagoon kit (qml/lagoon) and the
# wording files have no lines and never get one.
#
# Regenerate the current counts (to see what is left) with
#   cmake -DREPO_ROOT=<root> -DALLOWLIST=<a file holding set(SNS_ALLOW_PIXEL_SIZE)> \
#         -DREPORT=<out.txt> -P apps/app/ui-tests/check_qml_literals.cmake

set(SNS_ALLOW_PIXEL_SIZE
)

set(SNS_ALLOW_LETTER_SPACING
)

set(SNS_ALLOW_HEX_COLOUR
    # The treasure box is a drawing: its wood and gold are its own, not roles of the design.
    "solo/LagoonChest.qml=12"
)

set(SNS_ALLOW_BARE_TEXT
)

set(SNS_ALLOW_DISABLED_OPACITY
)

#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` keyword is possible in script
# ------------------------------------------------------------

# Enable first boot service
rc-update add first-boot default
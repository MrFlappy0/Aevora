#!/bin/sh
set -eu

sips -s format jpeg -s formatOptions 86 -Z 1311 \
  "Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png" \
  --out website/assets/visual-renaissance-focus-iphone.jpg

sips -s format jpeg -s formatOptions 86 -Z 1000 \
  "Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png" \
  --out website/assets/visual-renaissance-focus-ipad.jpg

sips -s format jpeg -s formatOptions 86 -Z 1500 \
  "Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/tasks-overview.png" \
  --out website/assets/tasks-ipad.jpg

sips -s format jpeg -s formatOptions 86 -Z 1500 \
  "Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Runtime Visual Kit 2026-12-10 v7/history-overview.png" \
  --out website/assets/history-ipad.jpg

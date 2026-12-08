#!/bin/zsh
#
#  MacDesktopInfo_Uninstall.sh
#  MacDesktopInfo
#
#  Created by Hüseyin Usta
#  Copyright © 2026 GetInfo. Licensed under MIT License.
#
#  Removes Mac Desktop Info (run as root, e.g. as a Jamf Pro policy script)
#

LABEL="com.GetInfo.MacDesktopInfo"
PLIST="/Library/LaunchAgents/${LABEL}.plist"
APP_DIR="/Library/Application Support/MacDesktopInfo"

# Stop the agent in every user session where it is loaded
for uid in $(ps -axo uid=,comm= | awk '/MacDesktopInfo$/ {print $1}' | sort -u); do
    launchctl bootout "gui/$uid/$LABEL" 2>/dev/null
done
pkill -x MacDesktopInfo 2>/dev/null

rm -f "$PLIST"
rm -rf "$APP_DIR"
pkgutil --forget "$LABEL" >/dev/null 2>&1

echo "Mac Desktop Info removed"
exit 0

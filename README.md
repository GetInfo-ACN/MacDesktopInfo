## **Mac Desktop Info**

![Release](https://img.shields.io/badge/Release-v1.0-green)  ![macOS](https://img.shields.io/badge/macOS-14%2B-red)  ![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-only-lightgrey)  ![Xcode](https://img.shields.io/badge/Xcode-27.0-blue)  ![Swift](https://img.shields.io/badge/Swift-5-orange)  ![License](https://img.shields.io/badge/License-MIT-yellow)

![App Banner](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/App_Banner.png)

A BGInfo-style desktop information overlay for managed Macs.

Mac Desktop Info shows user, computer and network details on the desktop, so help desk staff and users can read them at a glance. What is shown and how it looks is controlled entirely by a managed configuration profile. There are no user-facing settings.

![Demo](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/demo.gif)

## **Flexible Configuration 🎛️**

No scripts to write and no files to edit. Decide what is shown, where and how from a ready-made form (Custom Schema) in Jamf Pro, in a few clicks:

| What | Options |
| --- | --- |
| **Position** | Any of the 4 screen corners: upper left, upper right, lower left, lower right |
| **Categories** | User, Computer and Network information; each category can be turned on or off as a whole |
| **Category titles** | Each category title can be shown or hidden individually |
| **Category content** | Each row can be selected individually; for example, only the serial number from the Computer category |
| **Custom message** | Above or below the information, regular or bold; a help desk number, a company notice and so on |
| **Appearance** | Auto (follows the system), Light or Dark; glass background or BGInfo-style text directly on the wallpaper |

Example setups:

- **Minimal:** Titles hidden, only Computer Name, Serial Number and Private IP, in the lower right corner without a background.
- **Help desk:** A "For support: 1234 / helpdesk@company.com" message on top, all categories on, glass background in the upper left corner.
- **Remote workers:** Private IP, VPN IP and Public IP in the Network category; the VPN IP row appears only while a VPN is connected.

When you change the profile, the window updates within about 2 seconds; users don't need to do anything.

![Appearance](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/Appearance.png)

## **Features ✨**

- **User information:** current user, computer name, host name
- **Computer information:** chip, memory, macOS version (including Rapid Security Response), serial number, time since last reboot, available and used storage
- **Network information:** private IP of the physical interface (Wi-Fi / Ethernet / USB and Thunderbolt adapters), VPN IP (shown only while a VPN tunnel is active), public IP, subnet mask, router, DNS server, hardware MAC address
- **Custom message** above or below the information, in regular or bold style
- **Appearance:** frosted glass background that follows the system Light/Dark appearance (Liquid Glass on macOS 26 and later), or plain text directly on the wallpaper
- **Live updates:** network and VPN changes, wake from sleep, display changes and profile changes are reflected within about 2 seconds; uptime and storage refresh every minute
- **Lightweight:** no Dock icon, no menu bar item, a click-through window on the desktop level, no extra privacy permissions (TCC/PPPC) required

## **Requirements 📋**

- macOS 14 Sonoma or later
- Apple silicon Mac
- A configuration profile for the `com.GetInfo.MacDesktopInfo` preference domain, deployed at computer level (see the Configuration Reference section below). Without it, the agent keeps running but the window stays hidden.
- Outbound HTTPS to `api.ipify.org` for the public IP. If it is blocked, the public IP shows `Unknown` and everything else keeps working.

## **Installation 📦**

Install `MacDesktopInfo-<version>.pkg`. The package is signed with a Developer ID Installer certificate and notarized by Apple, so it can be deployed with Jamf Pro or installed manually.

The package installs:

| Path | Purpose |
| --- | --- |
| `/Library/Application Support/MacDesktopInfo/Mac Desktop Info.app` | The agent (hidden helper app; not shown in Applications, Launchpad or the Dock) |
| `/Library/LaunchAgents/com.GetInfo.MacDesktopInfo.plist` | LaunchAgent that starts the agent in every user session |

A postinstall script embedded in the package loads the agent into the current user session, so no logout or restart is needed. Users who are not logged in get the agent at their next login. Installing a newer package over an existing one upgrades it in place.

> [!NOTE]
> On macOS 13 and later, installing the LaunchAgent shows a "Background Items Added" notification, and the agent appears as **Mac Desktop Info.app** in System Settings › General › Login Items & Extensions. Deploy the Managed Login Items profile before the package to suppress the notification and prevent users from turning the agent off (see Deploying with Jamf Pro › 4).

## **Configuration Reference ⚙️**

Preference domain: `com.GetInfo.MacDesktopInfo`

The agent reads `/Library/Managed Preferences/com.GetInfo.MacDesktopInfo.plist`, written by a computer-level configuration profile. Changes are applied within about 2 seconds when the profile is installed, changed or removed.

### Window

| Key | Type | Default | Values / description |
| --- | --- | --- | --- |
| `windowPosition` | String | `LowerLeft` | `UpperLeft`, `UpperRight`, `LowerLeft`, `LowerRight` |
| `windowBackground` | Boolean | `true` | `true`: glass background. `false`: text only, directly on the wallpaper |
| `windowAppearance` | String | `Auto` | `Auto` follows the system appearance. `Light`: light glass, black text. `Dark`: dark glass, white text. With `windowBackground` set to `false`, it only sets the text color |

### Custom message — `customText` (dictionary)

| Key | Type | Default | Values / description |
| --- | --- | --- | --- |
| `showCustomText` | Boolean | `false` | Show the custom message |
| `text` | String | empty | Message text; line breaks are preserved |
| `position` | String | `Top` | `Top`, `Bottom` |
| `style` | String | `Regular` | `Regular`, `Bold` |

### User information — `userInformation` (dictionary)

| Key | Type | Default |
| --- | --- | --- |
| `showUserSectionTitle` | Boolean | `true` |
| `showCurrentUser` | Boolean | `true` |
| `showComputerName` | Boolean | `true` |
| `showHostName` | Boolean | `true` |

### Computer information — `computerInformation` (dictionary)

| Key | Type | Default |
| --- | --- | --- |
| `showComputerSectionTitle` | Boolean | `true` |
| `showChip` | Boolean | `true` |
| `showMemory` | Boolean | `true` |
| `showMacOS` | Boolean | `true` |
| `showSerialNumber` | Boolean | `true` |
| `showLastReboot` | Boolean | `true` |
| `showStorageAvailable` | Boolean | `true` |
| `showStorageUsed` | Boolean | `true` |

### Network information — `networkInformation` (dictionary)

| Key | Type | Default | Notes |
| --- | --- | --- | --- |
| `showNetworkSectionTitle` | Boolean | `true` | |
| `showPrivateIP` | Boolean | `true` | Physical interface; the first active one in network service order |
| `showVPNIP` | Boolean | `true` | Shown only while a VPN tunnel (utun/ipsec/ppp) is active |
| `showPublicIP` | Boolean | `true` | Fetched from `api.ipify.org` |
| `showSubnetMask` | Boolean | `true` | Physical interface |
| `showRouter` | Boolean | `true` | Physical interface |
| `showDNSServer` | Boolean | `true` | Physical interface |
| `showMACAddress` | Boolean | `true` | Hardware (burned-in) address, not the Wi-Fi private address |

A section is hidden when all of its items are turned off. When all section titles are hidden, the sections are shown without blank lines between them.

A complete example: [`Resources/MacDesktopInfo_Config_Example.plist`](Resources/MacDesktopInfo_Config_Example.plist).

## **Deploying with Jamf Pro 🚀**

You will need:

- `MacDesktopInfo-<version>.pkg` (signed and notarized; no repackaging needed)
- [`Resources/com.GetInfo.MacDesktopInfo.json`](Resources/com.GetInfo.MacDesktopInfo.json) (Custom Schema)
- [`Resources/MacDesktopInfo_ManagedLoginItems.mobileconfig`](Resources/MacDesktopInfo_ManagedLoginItems.mobileconfig) (optional; Jamf Pro's built-in payload works too)

Recommended order: the configuration profile and the Managed Login Items profile first, then the package. Scope them all to the same Smart or Static Group.

> [!IMPORTANT]
> The package is signed with a Developer ID and notarized by Apple. Do not repackage it with Composer; that breaks the signature and the notarization. No extra command to remove the quarantine attribute is needed either.

### 1. Upload the package to Jamf Pro ⬆️

1. Go to **Settings › Computer Management › Packages**.
2. Click **New**.
3. Enter a **Display Name** (for example `Mac Desktop Info 1.0`) and upload the `.pkg` file.
4. Click **Save**.

### 2. Configuration profile: Custom Schema ⚒️

1. Go to **Computers › Configuration Profiles** and click **New**.
2. In **General**:
   - **Name:** `Mac Desktop Info - Settings`
   - **Level:** `Computer Level`
   - **Distribution Method:** `Install Automatically`
3. In **Application & Custom Settings › External Applications**, click **Add**.
4. Set **Source** to **Custom Schema**.
5. Enter `com.GetInfo.MacDesktopInfo` as the **Preference Domain**.
6. Click **Add schema**, choose **Upload file** and upload `com.GetInfo.MacDesktopInfo.json` (or paste its contents).
7. Under **Preference Domain Properties**, set the position, appearance, custom message and categories in the form.
8. On the **Scope** tab, select the target computers or group and click **Save**.

> [!TIP]
> When you update the schema on an existing profile, Jamf Pro keeps values for keys that are no longer in the schema and lists them at the bottom of the form. Remove them, or recreate the payload, to keep the profile clean.

![Application & Custom Settings](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/Application_Custom_Settings.png)

### 3. Configuration profile: plist (alternative) 📝

If you prefer a plist over the form:

1. **Computers › Configuration Profiles › New**; **Level:** `Computer Level`.
2. In **Application & Custom Settings › Upload**, click **Add**.
3. Enter `com.GetInfo.MacDesktopInfo` as the **Preference Domain**.
4. Paste the contents of [`Resources/MacDesktopInfo_Config_Example.plist`](Resources/MacDesktopInfo_Config_Example.plist) into the **Property List** field and adjust the values.
5. Set the **Scope** and click **Save**.

All available keys are listed in the **Configuration Reference** section above.

### 4. Managed Login Items profile 🔐

Approves the agent's background item, suppresses the "Background Items Added" notification and prevents users from turning the agent off in Login Items & Extensions.

![Managed Login Items](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/Managed_Login_Items.png)

**With the Jamf Pro payload:**

1. **Computers › Configuration Profiles › New**; **Name:** `Mac Desktop Info - Managed Login Items`, **Level:** `Computer Level`.
2. Select the **Managed Login Items** payload and add a rule:
   - **Rule type:** `Label`
   - **Rule value:** `com.GetInfo.MacDesktopInfo`
   - **Team identifier:** `DY593NUUF2` (limits the rule to the item signed by GetInfo; another item using the same label is not approved)
   - **Rule comment:** `Mac Desktop Info agent`
3. Set the **Scope** and click **Save**.

**Or with the ready-made profile:** upload [`Resources/MacDesktopInfo_ManagedLoginItems.mobileconfig`](Resources/MacDesktopInfo_ManagedLoginItems.mobileconfig) with **Computers › Configuration Profiles › Upload**, then scope and save it.

Managed Login Items profiles are meant to be delivered by MDM. On Macs that are not managed, users see the notification and can turn the agent off.

### 5. Deploy the package with a policy ⚙️

1. Go to **Computers › Policies** and click **New**.
2. In **General**:
   - **Display Name:** `Mac Desktop Info - Install`
   - **Trigger:** `Recurring Check-in` (plus `Enrollment Complete` for newly enrolled Macs)
   - **Execution Frequency:** `Once per computer`
3. In **Packages**, click **Configure**, **Add** the uploaded package and set **Action** to `Install`.
4. On the **Scope** tab, select the target computers or group and click **Save**.

No extra script or command is needed. The embedded postinstall script starts the agent in the current user session right away; the window appears as soon as the configuration profile reaches the Mac.

![Policies Package Installer](https://github.com/GetInfo-ACN/MacDesktopInfo/blob/main/Screenshots/Policies_Package_Installer.png)

## **Uninstall 🗑️**

The [`Resources/MacDesktopInfo_Uninstall.sh`](Resources/MacDesktopInfo_Uninstall.sh) script:

1. Stops the agent in all user sessions
2. Removes the app bundle and the LaunchAgent
3. Forgets the package receipt (`com.GetInfo.MacDesktopInfo`)

**With Jamf Pro:**

1. Go to **Settings › Computer Management › Scripts** and click **New**.
2. Enter a **Display Name** (for example `Mac Desktop Info - Uninstall`), paste the file contents on the **Script** tab and click **Save**.
3. Create a new policy with **Computers › Policies › New**:
   - **Trigger:** `Recurring Check-in` (or Self Service)
   - **Execution Frequency:** `Once per computer`
   - Add the script in **Scripts**; **Priority:** `After`
4. Scope it to the computers to remove it from and click **Save**.
5. Also remove those computers from the scope of the configuration and Managed Login Items profiles.

**Manually:**

```zsh
sudo zsh MacDesktopInfo_Uninstall.sh
```

## **Troubleshooting 🩺**

**The window does not appear**

Check that the managed preferences file exists:

```zsh
ls -l "/Library/Managed Preferences/com.GetInfo.MacDesktopInfo.plist"
```

If it is missing, the profile is not installed at computer level or the Mac is not in its scope. The window stays hidden until the profile arrives.

**Is the agent running?**

```zsh
launchctl print gui/$(id -u)/com.GetInfo.MacDesktopInfo | grep -E "state|runs|program ="
```

Expected: `state = running`, and the `runs` value stays the same over time (the agent does not restart itself).

**Public IP shows `Unknown`**

The Mac could not reach `api.ipify.org` within 3 seconds (offline, captive portal, proxy or firewall). The agent retries every minute and on every network change.

**Host name changes between networks**

The value shown is the system's current host name, which macOS may take from the network (for example DHCP or VPN). This is expected.

## **Privacy Policy 🔒**

We value your privacy. Mac Desktop Info does not collect, store or share any personal data with third parties. All information shown is read on the device and only displayed on screen; it is never saved or sent anywhere.

The only exception is the public IP: to find the Mac's public IP address, an HTTPS request is sent to `api.ipify.org`. No personal data is sent with this request, but as with any internet request, the server sees the IP address the request comes from. If you don't want this, set `showPublicIP` to `false`; the app then makes no outbound connections at all.


## **Support - Disclaimer 🛠️**

**GetInfo** created this application as a side project to provide additional value to our clients. The application is freely available and provided on an "as is" basis, without any warranties or guarantees.

While we welcome users to modify and enhance the application to suit their needs, please note that we are unable to provide support or address inquiries at this time.


## **License 🏷️**

This project is licensed under the MIT License. Please refer to the [LICENSE](LICENSE) file for more details.


## **Contributor 👨‍💻**

This project was developed by [**Hüseyin Usta**](https://github.com/huseyinusta) as part of an initiative by **GetInfo**. Although the project was not created by a professional developer, it is built with care and aims to provide useful tools for macOS users and administrators.

Code review, bug fixes, packaging and documentation were done with the help of **Claude**, Anthropic's AI assistant.

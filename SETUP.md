# TestRay Setup - Overview

This document aims to describe the full setup procedure for TestRay, in three sections:

1. Installing prerequisites for TestRay
2. Installing TestRay
3. Installing optional prerequisites for specific test platforms

(This is because TestRay is partially modular - you do not need to install software for platforms that you do not need to automate.)
Installations are provided either as a link, or as a command that should be run in the terminal (or PowerShell on Windows).
Also note that some steps differ depending on the computer on which you want to install TestRay (Windows or Mac). In order to distinguish these, icons will be used:

    ⊞ - this indicates a step that is specific to installations on Windows
    ⌘ - this indicates a step that is specific to installations on Mac

## Prerequisites: TestRay

First you need to install some common prerequisites, regardless of the platform you want to test.

### Core

* ⌘ Homebrew: https://brew.sh/
    * After installation: open a new terminal window and run `echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile`
    * Check that brew is installed by running `brew -v`
* ⌘ Optional but suggested for convenience
    * wget: `brew install wget`
    * oh-my-zsh: `sh -c "$(wget https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh -O -)"`
    * iTerm2: `brew install --cask iterm2`
        * You can now use iTerm2 as a substitute for the terminal.
    * Visual Studio Code: https://code.visualstudio.com/
* Java (JDK 11 or newer; recent Android SDK tools need JDK 17), e.g. Eclipse Temurin: https://adoptium.net/
    * After installation you need to add the path for the JAVA_HOME environmental variable:
        * ⌘ `nano ~/.zshrc` -> scroll to the bottom and paste the following 3 lines:
            * `export JAVA_HOME=$(/usr/libexec/java_home)`
            * `export PATH=$PATH:$JAVA_HOME`
            * `export PATH=$PATH:$JAVA_HOME/bin`
            * Save and exit nano with `Ctrl+X` -> Y
        * ⊞ Start menu -> type '`path`' -> Edit the system environment variables -> Environment Variables… -> section System variables -> New
            * Variable name: `JAVA_HOME`
            * Variable value: your JDK folder, e.g. `C:\Program Files\Eclipse Adoptium\jdk-<version>-hotspot`
            * Save with OK -> OK -> OK
    * Check that Java is installed by opening a new terminal/PowerShell window and running `java -version`
* Node.js: https://nodejs.org/en/ (current LTS; Appium 4 needs Node 22.22.2+ or 24.15+)
    * Download and follow the installation instructions
    * Check that Node.js (specifically, `npm`) is installed by opening a new terminal/Powershell window and running `npm -v`
* Appium: `npm install -g appium`
    * ⌘ If you receive an error about permission denied:
        * In Finder, open `/usr/local/lib`, and find the `node_modules` folder
        * Right-click it and select `Get Info`
        * At the bottom of the new window there should be a `Sharing & Permissions` menu, open it
        * Grant ‘everyone’ permission to `Read & Write`. You may need to open the lock in the bottom right corner to do this
        * Repeat the above steps for the bin folder inside `/usr/local`
        * After the permissions are granted, run the install command again
    * Check that Appium is installed by opening a new terminal/Powershell window and running `appium -v`
        * ⊞ PowerShell may complain that running scripts is disabled - fix it like so:
            * `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` -> Y
    * Appium 2 and newer ship without drivers. Install the ones for the platforms you test:
        * Android: `appium driver install uiautomator2`
        * iOS: `appium driver install xcuitest`
        * Windows: `appium driver install wincore` (Appium 4), `appium driver install windows` (Appium 2/3), see [Running Windows Tests](#running-windows-tests)
        * Mac: `appium driver install mac2`, see [Running Mac Tests](#running-mac-tests)
    * To update Appium later: `npm install -g appium@latest`, then reinstall your drivers (`appium driver uninstall <driver>`, `appium driver install <driver>`). Updating drivers one by one can fail when a new Appium major version comes out.
    * TestRay starts its own local Appium server for each Appium role (`appium --base-path=/wd/hub -p <port>`, logs in `appium_logs/`). If you run your own server instead and set `appiumUrl`, give its full URL: Appium 2+ serves at `/` unless started with `--base-path`.
* Ruby: TestRay supports Ruby 2.7 and newer. It is tested with Ruby 4.0.10; Ruby 2.7 to 3.2 are end-of-life. The dependency versions you get depend on your Ruby version, see [Dependency versions](./README.md#upgrade_deps).
    * ⊞ RubyInstaller with Devkit: https://rubyinstaller.org/downloads/ - pick `Ruby+Devkit 4.0.10-1`
    * ⌘ Install Ruby with rbenv, which keeps the Ruby version fixed until you change it (macOS's own Ruby is too old):
        * `brew install rbenv ruby-build`
        * `nano ~/.zshrc` -> scroll to the bottom and paste `eval "$(rbenv init - zsh)"` -> Save and exit nano with `Ctrl+X` -> Y
        * Open a new terminal window and run `rbenv install 4.0.10`, then `rbenv global 4.0.10`
        * To use another Ruby in one test project only, run `rbenv local <version>` in its folder
        * To move to a newer Ruby later: `brew upgrade ruby-build`, `rbenv install <version>`, `rbenv global <version>`, then run `bundle install` again in your test project
    * Check that Ruby is installed by opening a new terminal/Powershell window and running `ruby -v`
    * ⊞ Only if `eventmachine` fails to install or load (older Ruby and dependency versions; Ruby 3.1+ no longer pulls it in):
        * `gem uninstall eventmachine`
        * `gem install eventmachine --platform ruby`

### Video Analysis

Skip this section if you do not need to do video analysis.
* ffmpeg
    * ⌘ `brew install ffmpeg`
    * ⊞ https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip
        * Make a folder in your directory of choice (user folder, Program Files, anywhere) called `ffmpeg`
        * Open the zip file and move all the contents (directories `bin/doc/presets`) to the new folder
        * Start menu -> type 'path' -> `Edit the system environment variables` -> `Environment Variables…` -> section `User variables` -> select `Path` -> `Edit` -> `New`
        * Paste [path to your ffmpeg folder]`\ffmpeg\bin`
        * Save with OK -> OK -> OK
    * Check that ffmpeg is installed by opening a new terminal/Powershell window and running `ffmpeg -version`
    * If you plan to use ffmpeg to record the computer screen and launch TestRay using a CI tool (like TeamCity or Jenkins), this action may get stuck. One solution is to additionally install Java 8 and temporarily delete the Java 11 folder when registering the computer with the CI tool.

### Audio Analysis

Skip this section if you do not need to do audio analysis.
* sox
    * ⌘ brew install sox
    * ⊞ https://sourceforge.net/projects/sox/files/sox/14.4.2/sox-14.4.2-win32.exe
        * Start menu -> type 'path' -> `Edit the system environment variables` -> `Environment Variables…` -> section `User variables` -> select `Path` -> `Edit` -> `New`
        * Paste `C:\Program Files (x86)\sox-14-4-2`
        * Save with OK -> OK -> OK
        * Unfortunately, unlike the Mac version, the Windows version of sox does not include handling for .mp3 files, which may be necessary for some tasks. This can be added with two files `libmad.dll` and `libmp3lame.dll`, which you can find on the internet. Paste them in the `sox` installation directory.
    * Check that sox is installed by opening a new terminal/Powershell window and running `sox --version`

### Network Analysis

Skip this section if you do not need to do network analysis.
* Wireshark
    * ⌘ `brew install --cask wireshark`
        * `nano ~/.zshrc` -> scroll to the bottom and paste the following:
            * `export PATH=$PATH:/Applications/Wireshark.app/Contents/MacOS/`
            * Save and exit `nano` with `Ctrl+X` -> Y
    * ⊞ https://www.wireshark.org/#download
        * Start menu -> type 'path' -> `Edit the system environment variables` -> `Environment Variables…` -> section `User variables` -> select `Path` -> `Edit` -> `New`
        * Paste `C:\Program Files\Wireshark`
        * Save with OK -> OK -> OK
        * Check that Wireshark (specifically, `tshark`) is installed by opening a new terminal/Powershell window and running `tshark -v`

## Installing TestRay

Install TestRay globally, so the `testray` command works in any folder:

* `git clone https://github.com/testdevlab/TestRay.git`
* `cd TestRay`
* `rake install`
* Check that TestRay is installed by opening a new terminal/PowerShell window and running `testray version`

To update later, run `git pull` and `rake install` again. After switching to another Ruby version, run `rake install` again too. See [Installation](./README.md#installation) for uninstalling and per-project installs.

## Prerequisites: Test Platforms

Now you can install optional prerequisites, depending on your tested target platform.

### Running Web Tests

* Chrome - https://www.google.com/chrome/
    * Other Chromium-based browsers are probably fine too, but have not been tested
* chromedriver
    * With selenium-webdriver 4.11 or newer (Ruby 3.0+, see [Dependency versions](./README.md#upgrade_deps)) this step is optional: if no driver is on the PATH, Selenium Manager downloads a matching one (needs network access).
    * ⌘ `brew install --cask chromedriver`
    * ⊞ https://googlechromelabs.github.io/chrome-for-testing/ - select the version matching your Chrome
        * Find or make a folder where you want to keep the chromedriver file
        * Open the downloaded zip file and move `chromedriver.exe` to the new folder
        * Start menu -> type 'path' -> `Edit the system environment variables` -> `Environment Variables…` -> section `User variables` -> select `Path` -> `Edit` -> `New`
        * Paste the path to where you placed the chromedriver executable
        * Save with OK -> OK -> OK
    * Check that chromedriver is installed by opening a new terminal/Powershell window and running `chromedriver -v`
        * ⌘ You may receive a warning that the developer cannot be verified, press Cancel:
            * Open `System Preferences` -> `Security & Privacy` -> `General` -> `Allow Anyway`
            * Rerun the previous command - a new warning should pop up. Press `Open` and the command should execute

* Edge driver (for the non-Chromium version)
    * ⊞ Open Powershell and write this command (Admin privileges may be needed):
        * `DISM.exe /Online /Add-Capability /CapabilityName:Microsoft.WebDriver~~~~0.0.1.0`
        * After installation there is no need to add the driver to the path

#### Running Android Tests

* Android Studio - https://developer.android.com/studio
    * ⌘ After installing and opening the app, it will open a Setup Wizard
        * Select `Custom` install type
        * In `JDK Location`, click the dropdown and select `JAVA_HOME` (the JDK you installed previously)
        * In `SDK Components`, ensure that `Android SDK` and the `API` are checked. `Intel HAXM` and `Android Virtual Device` can be unchecked
        * Proceed with the installation
        * After everything is done, close Android Studio and add the necessary paths:
            * `nano ~/.zshrc` -> scroll to the bottom and paste the following 2 lines:
                * `export ANDROID_HOME=~/Library/Android/sdk`
                * `export PATH=$PATH:$ANDROID_HOME/platform-tools`
            * Save and exit `nano` with `Ctrl+X` -> Y
    * ⊞ During the installation, you can uncheck `Android Virtual Device` to save space
        * After the installation, add the necessary paths
        * Start menu -> type 'path' -> `Edit the system environment variables` -> `Environment Variables…` -> section `User variables` -> select `Path` -> `Edit` -> `New`
            * Variable name: `ANDROID_HOME`
            * Variable value: `C:\Users\[your username]\AppData\Local\Android\Sdk`
            * Save with OK
        * Under section User variables -> select Path -> Edit -> New, paste `%ANDROID_HOME%\platform-tools`
        * Save with OK -> OK -> OK
    * Check that the platform tools (specifically, `adb`) are installed by opening a new terminal/Powershell window and running `adb --version`

* Setting up a real Android device is simple:
    * On the phone, enable USB debugging:
        * Check that developer options are available (should be somewhere in Advanced options, next to Accessibility) - if not, go into About phone and tap on the build number seven times
        * In Developer options, enable USB Debugging. It is also suggested to enable Prevent sleeping while charging or its equivalent
    * Physically connect the mobile device to the computer. The phone will ask you for permissions - allow them
    * Run `adb devices` - you should see the connected device and its UDID (identification number/string), for example, 1cd982880d027ece
    * If you require the phone to be connected over the network:
        * `adb -s <UDID> tcpip 5555`
        * `adb connect <phone IP>:5555`, for example, `adb connect 192.168.0.1:5555`
        * Unplug the phone from the computer
        * `adb devices` - the previous UDID should now be replaced with the IP of the phone

* Chrome on Android (`App: browser`): TestRay doesn't set a chromedriver, so the Appium server's settings apply. For a Chrome version newer than Appium's bundled driver, set `chromedriverExecutable` (full path to a driver from https://googlechromelabs.github.io/chrome-for-testing/) in the role's `capabilities`, or start Appium with `--allow-insecure=uiautomator2:chromedriver_autodownload` (older Appium 2 releases: `--allow-insecure=chromedriver_autodownload`).

#### Running iOS Tests

Note that iOS automation is only possible on macOS - TestRay will return an error if you try to run iOS commands on Windows.
* Xcode - download from the Mac App Store (requires Apple ID; can log out after installation)
    * Afterwards open Xcode->Settings (Preferences in older Xcode)->Locations, and under `Command Line Tools`, ensure that the Xcode instance is selected
    * Check that the command-line tools are working by running `xcrun xctrace version`

For setting up a real iOS device, see [this document](./SETUP_IOS.md)

#### Running Mac Tests

* Appium 2 and newer: `appium driver install mac2`. TestRay starts the app given in `MacAppName`: the app's bundle ID (e.g. `com.apple.calculator`), or an app name or path, which TestRay looks up on a local Mac. If TestRay can't read the server's `/status`, or the role sets its own `automationName`, set `automationName: Mac2` and `bundleId` in the role's `capabilities`
    * In Xcode -> Settings -> Locations, select the Xcode instance under `Command Line Tools`
    * Give Xcode Helper access as described below (on recent macOS the list is under Privacy & Security -> `Accessibility` or `Device Control and Data Access`)
    * If macOS asks for a password on each session: `automationmodetool enable-automationmode-without-authentication`
    * Check the setup with `appium driver doctor mac2`

With Appium 1.20+, no further installations are needed, but one additional configuration is required:
* Open System Preferences -> Security & Privacy -> Privacy -> Accessibility, open the lock icon to allow changes
* Open a terminal and run `open /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/Library/Xcode/Agents/`
* Drag and drop the Xcode Helper application to the app list in the System Preferences window

#### Running Windows Tests

* Appium 4: `appium driver install wincore`. TestRay uses it automatically on Appium 4; if it can't read the server's `/status` (e.g. behind a grid or proxy), set `automationName: Wincore` in the role's `capabilities`. A role that sets `automationName: Windows` itself must change it to `Wincore`, as the Windows driver doesn't work on Appium 4. WinAppDriver and Developer Mode are not needed.
* Appium 2/3: `appium driver install windows`. The driver needs WinAppDriver: https://github.com/microsoft/WinAppDriver/releases
    * In Windows Settings, open `Update & Security` -> `For developers` -> switch to `Developer Mode` -> `Yes`
* You may also need to first start PowerShell as an administrator before running your tests

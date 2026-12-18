![TestRay Logo](resources/testray_png.png)

# About
TestRay is a Ruby gem used to run YAML-based automation tests, using Selenium and Appium. While originally compatible only with Android, in its current iteration it can also automate iOS, web, Windows and Mac applications - and with multi-platform support!

## Index
1. [Installation](#installation)
2. [TestRay Examples](#examples)
3. [Configuration and Steps](#conf_steps)
4. [Usage](#usage)
5. [Writing Steps](#writing_steps)
6. [Creating Config File for Apps and Devices](#conf_file_app_dev)
7. [Create Test Case](#test_case)
8. [Vars](#vars)
9. [Roles](#roles)
10. [Action Types](#actions)
11. [Sets](#sets)
12. [Reports and Logs](#reports)
13. [Upgrading to TestRay 1.3.0](#upgrade) (read [Before you update](#before_update) first)
    * [Dependency versions](#upgrade_deps)
    * [What can change after `bundle update`](#upgrade_changes)
    * [Fixes you may notice](#upgrade_fixes)

## <a id="before_update"></a>Before you update to 1.3.0

Most tests run as before, but these fixes can change what an existing test does:

- **`$AND_CLI_MAINROLE$` in `ParallelCases` cases** is the main role of the case it runs in. Before, these cases shared one value, so it could be another running case's role. A value the test sets for `MAINROLE` itself (e.g. with `set_env_var`) is now only used outside `ParallelCases` cases.
- **`FailCase` runs for more errors.** Some steps that used to crash with a Ruby error (e.g. an element with `Index` not found, a missing `ScrollTarget`, a `contain` assert on a var that isn't set) now fail with a clear error. `FailCase` runs for these too, and with `ContinueOnFail` the case goes on.
- **`sync.txt`** is deleted when the `testray` command that wrote it ends, so a later run can't match a sync value left by an earlier one. If separate `testray` processes sync through it, the waiting process must read the value before the writing process ends.

See [Upgrading to TestRay 1.3.0](#upgrade) for dependency versions and the other fixes.

## <a id="installation"></a>Installation
TestRay has been tested to work on both Mac (Intel/M1) and Windows.

One way to install the framework is by creating a Gemfile with the following content and then running `bundle install`:

<pre>
gem "testray", :git => "https://github.com/testdevlab/TestRay.git"
</pre>

then you can use `bundle install --binstubs` to generate a bin folder with the testray exec and execute it like:

<pre>
./bin/testray -h
</pre>

Another way to install master is to download this project and use `rake install`

TestRay requires Ruby 2.7 or newer and is tested with Ruby 4.0.10. [See here for full installation instructions.](./SETUP.md)

## <a id="examples"></a>TestRay Examples

There is a folder `examples` that contains different use cases for TestRay. The basic one, with most of the possible roles and cases is under `examples/tests` folder. In order to execute these tests you can either download this folder into your project as a template, or directly clone TestRay Project and navigate to the folder:

<pre>
cd examples/tests
testray execute TestAssertsGreaterError
</pre>

In this previous example we are executing `TestAssertsGreaterError` case which is under `examples/tests/cases/case_asserts.yaml`. More about the folder structure, configuration and steps in the next section.

## <a id="conf_steps"></a>Configuration and Steps

For most actions, TestRay will require a config file. This should exist as `cases/config.yaml`, relative to your current working directory.

Executing tests further requires test files, which should also be placed in the aforementioned `cases` folder.

Run `testray` from your test project folder, laid out like `examples/tests`:

<pre>
my-tests/
  cases/
    config.yaml     # apps, devices, environments
    case_*.yaml     # test cases, subfolders allowed (cases/**/case*.yaml)
  sets/
    set_*.yaml      # optional, for execute_set (sets/**/set*.yaml)
</pre>

TestRay writes its output to `Reports/` and `appium_logs/` in the same folder (see [Reports and Logs](#reports)).

## <a id="usage"></a>Usage

Run `testray help` to see available commands. Help can also be called for each command to see available options.

Specifically for execution: To execute a test case called `MyTestCase`, run `testray execute MyTestCase`.

#### <a id="cli"></a>Commands

| Command | Description |
|---|---|
| `testray execute <case>` | Runs one case (by case name or `Step` name). |
| `testray execute_set <set>` | Runs the cases of a set, see [Sets](#sets). |
| `testray execute_file <file>` | Runs every case in one case file, in order, e.g. `testray execute_file cases/case_login.yaml`. Each case is run as a top-level case, so each needs `Roles`. Steps and cases it calls can be defined in other case files. |
| `testray android <action> [app]` | Runs an action on all connected Android devices, or only on `--udid <udid>`. Actions: `list_devices`, `version`, `latest`, `install`, `reinstall`, `uninstall`, `stop`, `screenshot`, `home_button`. `[app]` is an app from `Apps` in `config.yaml`; `latest`/`install`/`reinstall` use its `Download` page. |
| `testray ios <action> [app]` | Same for connected iOS devices (macOS only). Actions: `list_devices`, `version`, `uninstall`, `screenshot`. |
| `testray testui_grid <server>` | TestUI Grid: `--release_device <name>` releases a device, `--release_selenium` releases all Selenium nodes. |
| `testray execute_help --types` | Lists all action types. |
| `testray version` | Prints the TestRay version. |

Options of `execute`, `execute_set` and `execute_file`:

| Option | Default | Description |
|---|---|---|
| `--env <name>` | none | Loads an environment from `Environments` in `config.yaml`. |
| `--retries <n>` | `0` | Retries a failed case up to `n` times. |
| `--report <type>` | `cucumber` | `cucumber`, `testray` or `none`, see [Reports and Logs](#reports). |
| `--log_level <level>` | `info` | `debug`, `info`, `warn` or `error`. |
| `--log_file <name>` | `<case>_log.txt` | `execute` only. Log file name inside `Reports/logs`. |

`execute_set` and `execute_file` keep running the remaining cases when one fails, and exit with an error at the end if any case failed. Setup errors that abort (e.g. an unknown role or app) stop the whole run.

## <a id="writing_steps"></a>Writing Steps

Template for step file:

    <CaseName>:
        Actions:
        - Type: <type>          
          Role: <role>
          Strategy: <locator_strategy>
          Id: <element_id>
          FailCase:
            Value: <case>
            ContinueOnFail: <boolean>
        - Type: <type>
          # ...

**CaseName** is the name of the case, used to run or call it \
**type** can be click|press|get_attribute|set_attribute|remove_attribute|wait_for|swipe_up|swipe_coord|send_keys|clear_field (and many more, see [Action Types](#actions))\
**role** which role executes given step (roles are defined for each device in config) \
**strategy** is appium locator strategy like accessibility_id|id|xpath ... \
**id** is locator for the given strategy

**FailCase** can be specified for a step. This will be executed if *RuntimeError* was encountered while executing step \
*case* is the name of test case that will be executed \
*boolean* value can be true|false which will determine if test execution will continue after failcase execution

One step file includes all needed apps.

## <a id="conf_file_app_dev"></a>Creating Config File for Apps and Devices

Adding Apps configuration:
<pre>
Apps:
  SomeApp:
    Package: com.some.App
    Activity: com.some.App.auth.StartScreenActivity
    Download: https://apkpure.com/someApp-SomeApp/com.some.App
    iOSBundle: com.some.SomeApp
    WinPath: C:\Users\user\AppData\Local\Programs\SomeApp\SomeApp.exe
    UWPAppName: SOMEAPP.1234567890ABC_defghijklmnop!App
    MacAppName: com.someapp
</pre>  

This will add all the necessary capabilities to run on iOS, MacOS, Windows and Android

Adding Test Device Configuration:

Selenium Browser (Two roles defined with the same capabilities - desktop1 and desktop2)
<pre>
Devices:
  - role: desktop1,desktop2
    seleniumUrl: http://192.168.1.1:4444/wd/hub/
    capabilities:
      chromeOptions:
        prefs:
          profile.default_content_setting_values.notifications: 2
        args:
          - use-fake-ui-for-media-stream
          - use-fake-device-for-media-stream
          - no-sandbox
          - use-file-for-fake-audio-capture=/home/testdevlab/silence.wav
          - use-file-for-fake-video-capture=/home/testdevlab/video_720.y4m
          - --headless
    browser: chrome
</pre>

Android Browser
<pre>
Devices:
  - role: localMobileBrowser
    platform: Android
    capabilities:
      chromeOptions:
        args:
          - use-fake-ui-for-media-stream
          - use-fake-device-for-media-stream
          - use-file-for-fake-audio-capture=/home/testdevlab/silence.wav
          - no-sandbox
</pre>

Android App
<pre>
Devices:
  - role: androidTest
    platform: Android
</pre>

iOS App/Browser
<pre>
Devices:
  - role: mobileiOS
    platform: iOS
</pre>

MacOS/Windows
<pre>
Devices:
  - role: macLocal
    platform: Mac
  - role: localWindows
    platform: Windows
</pre>
> [!NOTE]
> For Windows apps, you can set `WinPath` under the app config to `Root` in order to control all Windows screen elements.
If `WinPath` is not provided and `appiumUrl` is either absent or set to `localhost`, the framework will automatically attempt to search for the application window handle on the local machine. You can skip this behavior by setting `appiumUrl` to `127.0.0.1`, which will allow you to manually set `app` or `appTopLevelWindow` (the window handle in hex) inside the role's `capabilities`.

#### <a id="config_keys"></a>Config keys

Top level of `cases/config.yaml`:

| Key | Description |
|---|---|
| `Apps` | Apps that cases can use as `App`. Keys: `Package`, `Activity` (Android), `Download` (apkpure page, for `testray android latest/install/reinstall`), `iOSBundle`, `WinPath`, `UWPAppName`, `MacAppName` (on Appium 2+ a bundle ID; an app name or path is looked up on a local Mac). |
| `Devices` | List of roles, see below. |
| `Timeout` | Default wait in seconds for element actions (default 10). |
| `Environments` | Named sets of `Vars` and `SetupCommands`, see below. |

Each `Devices` entry:

| Key | Description |
|---|---|
| `role` | Required. One or more role names, comma-separated. |
| `platform` | `Android`, `iOS`, `Mac` or `Windows` for Appium roles. Leave it out for desktop browsers and `command` roles. |
| `browser` | `chrome`, `firefox`, `safari`, `ie` or `edge`, for roles used with `App: desktop`. |
| `capabilities` | Appium roles: extra Appium capabilities, merged over TestRay's defaults (e.g. `udid` to pick a specific local device). Browser roles: `chromeOptions`, `firefoxOptions`, `edgeOptions`, `safariOptions` or `ieOptions`; other keys are ignored. |
| `appiumUrl` | Use an Appium server that is already running instead of starting one locally. With it, `udid` sets the device. |
| `seleniumUrl` | Remote Selenium Grid URL for browser roles. |
| `url` | TestUI Grid server: with `browser`, a grid browser, otherwise a grid Android device (optional `os`, `timeout`, `groupID`). |
| `serverPort` | Port of the local Appium server. Default 4727, then +2 for each further role; a busy port is skipped. |

Without `appiumUrl`, `seleniumUrl` or `url`, Appium roles start a local Appium server (`appium --base-path=/wd/hub -p <port>`), local Android/iOS roles get the connected devices in order, and browser roles start the browser locally.

A case's `Roles` entry can add `Capabilities`, merged over the config `capabilities` (for browsers, `args` and `prefs` are combined).

`Environments` are loaded with `--env <name>`, a case's or set's `Environment` (a name or a list of names). Loading one sets its `Vars` and runs its `SetupCommands` (shell commands); environments listed under `Inherit` are loaded first. See `Environments` in [examples/tests/cases/config.yaml](./examples/tests/cases/config.yaml).

## <a id="test_case"></a>Create Test Case

All the test cases need to be in YAML files called `case_*.yaml` (case_example.yaml), and placed in the `cases` folder in your working directory.

<pre>
MyTestDesktopAndroidApp:
  ParallelRoles: true
  Vars:
    SOME_VAR: value
  Roles:
  - Role: androidTest
    App: SomeApp
  - Role: desktop1
    Capabilities:
      chromeOptions:
        args:
          - use-file-for-fake-audio-capture=/home/testdevlab/audio.wav
          - use-file-for-fake-video-capture=/home/testdevlab/video.y4m
    App: desktop
  - Role: command1
    App: command
  Actions:
    - Type: case
      Value: MyTestDesktopChromeStart
    - Type: sync
    - Type: case
      Value: MyTestJoinAndroidAppDeepLink

MyTestDesktopChromeStart:
  ParallelRoles: true
  Roles:
    - Role: desktop1
      App: desktop
  Actions:
  - Type: navigate
    Value: https://www.SomeApp.com/login/
  - Type: maximize
  - Type: click
    Strategy: xpath
    Condition:
      - Value: 5
        Operation: visible
        Result: true
    Id: //button[text()="Accept Cookies"]
  - Type: send_keys
    Value: $AND_CLI_SOME_VAR$
    Strategy: id
    Id: email

MyTestJoinAndroidAppDeepLink:
  ParallelRoles: true
  Roles:
    - Role: androidTest
      App: SomeApp
  Actions:
  - Type: navigate
    Role: $AND_CLI_USER$
    Value: https://someapp.com/$AND_CLI_LINK$
  - Type: click
    Role: $AND_CLI_USER$
    Strategy: uiautomator
    Id: descriptionContains("JOIN CALL")
</pre>

Here we can see that `Roles` need to be defined for every case, with the roles that will be used for each of them. See [Roles](#roles) for when they can be left out.
You can call `cases` within `cases` like:

<pre>
    - Type: case
      Value: CaseName
</pre>

#### <a id="case_keys"></a>Case keys

| Key | Description |
|---|---|
| `Roles` | Roles and apps (`App`: an app from `Apps`, `desktop` for a Selenium browser, `browser` for Chrome on Android / Safari on iOS, `command` for no driver). See [Roles](#roles). |
| `Actions` | Required. The list of actions. |
| `Vars` | Vars set when the case starts. |
| `Environment` | Environment name, or list of names, loaded when the case starts. |
| `Step` | Another name for the case, used to call it as a Gherkin-style step (see below). |
| `Precases` | Case names run before `Actions`. Their errors are only logged. |
| `Aftercases` | Case names run after `Actions`, also when they failed. Their errors are only logged. |
| `NoRaise` | `true`: an error in this case is logged as a warning and the calling case continues. |
| `ParallelRoles` | `true`: actions for different roles run in parallel, up to the next control flow action (`case`, `if`, `loop`, `sync`, `timer`). |
| `ParallelCases` | A number: `case` actions start in the background instead of one after another. `- Type: sync` (without `Value`) waits for them, and the case waits for any still running at its end. |

Every action can also have `Role`, `Vars` (set before the action runs) and `FailCase` (see [Writing Steps](#writing_steps)).

A case with `Step` can be called from `Actions` with `Given`, `When`, `Then`, `And` or `But` instead of `Type: case`. These steps appear by name in the cucumber report:

<pre>
LoginStep:
  Step: I log in
  Actions: ...

LoginTest:
  Actions:
    - Given: I log in
</pre>

We can start now with the Basics of TestRay Cases:

## <a id="vars"></a>Vars

Vars are used to share information among cases or define some specific values that are repeated, so in case you need to change them, you can do it from a single point. Also, all the vars are ENV vars, which means they can be accessed from anywhere.

You can assign values for vars in two ways:

1) directly - at the start of a case/set, or under a specific action/case
<pre>
Vars:
  SOME_VAR: value
</pre>
2) grepping the returned value of some action:
<pre>
- Type: get_attribute
  Strategy: xpath
  Id: //input[contains(@value, "http")]
  Greps:
    - var: SOME_VAR
      attr: value
      condition: nempty
      remove: msngr.com/
      match: "msngr.com(.*)"
</pre>
You can then access the vars from anywhere by using the wrapper `$AND_CLI_SOME_VAR$`. An unset var gives an empty string.

Other wrappers:

| Wrapper | Value |
|---|---|
| `$AND_CMD_<command>$` | Output of the shell command, with newlines removed, e.g. `$AND_CMD_date +%s$`. The command can't contain `$`. An output without a trailing newline (e.g. from `printf`) currently gives an empty string. |
| `$AND_CLI_MAINROLE$` | The main role of the last case that started: the first role in its `Roles`, or the `Role` given by the calling action. After a sub-case it is still the sub-case's main role. In `ParallelCases` cases it is the main role of the case they run in. |
| `$AND_CLI_UDID$` | In a `command` `Value` only: the udid of the role's device. |

The order in which the vars and environments are loaded is shown in this image:

<img src="resources/variable_order.png" alt="Variable Order" width="300"/>

## <a id="roles"></a>Roles

Roles are defined at the beginning of the cases. You have to write the name of the role (which is defined first in config.yaml file) and the application that will run:

<pre>
  Roles:
    - Role: androidTest
      App: SomeApp
</pre>

- The case you run (with `execute`, in a set or with `execute_file`) must have `Roles`. Only these roles get a device or driver, so list every role that the cases it calls use too.
- A called case can leave `Roles` out if the calling action sets `Role` or each of its actions sets `Role`.
- An action without `Role` runs on the case's main role: the `Role` of the calling action if given, otherwise the first entry of the case's `Roles`. `Role` can list several roles, comma-separated.


## <a id="actions"></a>Action Types

## Appium/Selenium

1. [click](#click)
2. [send_keys](#send_keys)
3. [wait_for](#wait_for)
4. [navigate](#navigate)
5. [get_url](#get_url)
6. [get_text](#get_text)
7. [get_attribute](#get_attribute)
8. [context](#context)
9. [get_current_context](#get_current_context)
10. [get_contexts](#get_contexts)
11. [get_source](#get_source)
12. [set_network](#set_network)
13. [scroll_to](#scroll_to)
14. [screenshot](#screenshot)
15. [wait_for_attribute](#wait_for_attribute)
16. [visible_for](#visible_for)
17. [visible_for_not_raise](#visible_for_not_raise)
18. [wait_for_page_to_load](#wait_for_page_to_load)
19. [collection_visible_for](#collection_visible_for)
20. [wait_not_visible](#wait_not_visible)
21. [execute_script](#execute_script)
22. [visible](#visible)
23. [reload_driver](#reload_driver)
24. [driver_method](#driver_method)

## Only Browser

1. [clear_field](#clear_field)
2. [set_attribute](#set_attribute)
3. [remove_attribute](#remove_attribute)
4. [switch_window](#switch_window)
5. [switch_frame](#switch_frame)
6. [maximize](#maximize)
7. [minimize](#minimize)
8. [submit](#submit)
9. [click_js](#click_js)
10. [add_cookie](#add_cookie)


## Only Mobile

1. [set_orientation](#set_orientation)
2. [close_app](#close_app)
3. [launch_app](#launch_app)
4. [terminate_app](#terminate_app)
5. [start_record/end_record](#start_record/end_record)
6. [tap_by_coord](#tap_by_coord)
7. [press](#press)
8. [click_and_hold](#click_and_hold)
9. [swipe_up/swipe_down](#swipe_up/swipe_down)
10. [scroll_until_element_visible](#scroll_until_element_visible)
11. [swipe_on_element](#swipe_on_element)
12. [swipe_elements](#swipe_elements)
13. [swipe_coord](#swipe_coord)
14. [click_coord](#click_coord)
15. [clipboard](#clipboard)
16. [handle_ios_alert](#handle_ios_alert)
17. [notifications](#notifications)
18. [back](#back)
19. [update_settings](#update_settings)
20. [home_button](#home_button)

## Only Windows

1. [reload_driver_with_new_window_handle](#reload_driver_with_new_window_handle)

## API

1. [get_call](#get_call)
2. [post_call](#post_call)

## Not Selenium/Appium

1. [command](#command)
2. [write_file](#write_file)
3. [get_timestamp](#get_timestamp)
4. [set_env_var](#set_env_var)
5. [sleep](#sleep)
6. [assert](#assert)
7. [operation](#operation)

This is not a type but can be used in different Types as a Validation for the action to happen: `Condition`

8. [Conditions](#condition)

## Control Flow

These types run cases or wait, instead of acting on a device. In a `ParallelRoles` case, they first wait for all actions before them to finish.

1. [case](#case)
2. [if](#if)
3. [loop](#loop)
4. [sync](#sync)
5. [timer](#timer)

## Appium/Selenium

#### <a id="click"></a>click 

    - Type: click
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      NoRaise: false/true (Default - false -> will raise error on fail)

Strategy and Id can also be provided as lists, in which case the framework will click whichever element it finds first.
Both of these lists (Strategy/Id) must have the same size (number of elements):

    - Type: click
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: 
        - id/css/xpath/uiautomator/class_chain/... (First Strategy goes with the First Id)
        - id/css/xpath/uiautomator/class_chain/... (Second Strategy goes with the Second Id)
      Id: 
        - //some/path
        - //some/path2
      NoRaise: false/true (Default - false -> will raise error on fail)

By default, the click action will be executed on the element midpoint (width * 0.5, height * 0.5), but it is possible to add offsets. These can be either absolute (in pixels) or relative (in fractions of the element width/height). While the values are not bound by the element dimensions, if using relative offsets, the [-0.5..0.5] range will cover the entire element width/height.

    - Type: click
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      OffsetX: 50 (Translates to (0.5 * width) + 50)
      OffsetY: -25 (Translates to (0.5 * height) - 25)
      NoRaise: false/true (Default - false -> will raise error on fail)

    - Type: click
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      OffsetFractionX: 0.4 (Translates to 0.5 + 0.4 = 0.9 * width)
      OffsetFractionY: -0.2 (Translates to 0.5 - 0.2 = 0.3 * height)
      NoRaise: false/true (Default - false -> will raise error on fail)

If an offset is needed only on one axis, the parameter for the other axis can be omitted. Additionally, mixing absolute and relative offsets within the same action is allowed, but if both offset types are provided for the same axis, the absolute offset takes precedence.

You can also add conditions, in which case the click action will be executed depending on the condition to be fulfilled:

    - Type: click
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      Condition:
        - Value: 5 # Time in seconds
          Operation: visible
          Result: true
      NoRaise: false/true (Default - false -> will raise error on fail)

Check [Conditions](#condition) section for more information.

### <a id="send_keys"></a>send_keys

    - Type: send_keys
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      Value: text to send
      NoRaise: false/true (Default - false -> will raise error on fail)

You can also set different Strategies and Ids as in the `click`  Type, and also you can set [Conditions](#condition).

### <a id="wait_for"></a>wait_for

    - Type: wait_for
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      NoRaise: false/true (Default - false -> will raise error on fail)

You can also set different Strategies and Ids as in the `click`  Type, and also you can set [Conditions](#condition).

### <a id="navigate"></a>navigate

    - Type: navigate
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: https://google.com

### <a id="get_url"></a>get_url

    - Type: get_url
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Greps:
        - var: SOME_VAR
          condition: nempty (Optional)
          remove: google.com/ (Optional)
          match: "google.com(.*)"

Greps explained in `command` Type

### <a id="get_text"></a>get_text

    - Type: get_text
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Condition:
        - Value: 3
          Operation: visible
          Result: true
      Greps:
        - var: LINK
          condition: nempty
          remove: google.com/
          match: "google.com(.*)"
      NoRaise: false/true (Default - false -> will raise error on fail)

You can also set different Strategies and Ids as in the `click` Type. Greps explained in `command` Type and Condition explained in [Conditions](#condition) Section.

### <a id="get_attribute"></a>get_attribute

    - Type: get_attribute
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Condition:
          - Value: 3
            Operation: visible
            Result: true
      Greps:
      - var: SOME_VAR
        attr: value (Mandatory)
        condition: nempty (Optional)
        remove: google.com/ (Optional)
        match: "google.com(.*)"
      NoRaise: false/true (Default - false -> will raise error on fail)

You can also set different Strategies and Ids as in the `click` Type. Greps explained in `command` Type and Condition explained in [Conditions](#condition) Section.

### <a id="context"></a>context

    - Type: context
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: context

### <a id="get_current_context"></a>get_current_context

    - Type: get_current_context
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Greps:
      - var: SOME_VAR
        attr: value (Mandatory)
        condition: nempty (Optional)
        remove: "" # Optional
        match: "(.*)"

### <a id="get_contexts"></a>get_contexts

Prints all the available contexts

    - Type: get_contexts
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="get_source"></a>get_source

Gets the page source from the web or mobile app and writes it in `./page_source.xml`

    - Type: get_source
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="set_network"></a>set_network

    - Type: set_network
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Condition: {offline: false, latency: 5, download_throughput: 2000, upload_throughput: 2000}

### <a id="scroll_to"></a>scroll_to

It uses JavaScript to do the scroll within a webpage by using the injection of this method: `arguments[0].scrollIntoView(#{options});`. For it to work, you need to specify an element, and there is an optional `Options` value, which will default to `true`.

    - Type: scroll_to
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Options: true (optional)


### <a id="screenshot"></a>screenshot
Takes a screenshot of the Role device in use. You can specify to take screenshots in an interval, for a specific period of time (Optional). You can specify whether to use the same file name or use timestamps `Overwrite`.

    - Type: screenshot
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Interval:
        For: 10
        Every: 1
      Overwrite: False
      Name: home # Optional, file name is screenshot_<Name>...png
      Folder: /path/to/folder # Optional, default Reports/screenshots

### <a id="wait_for_attribute"></a>wait_for_attribute

    - Type: wait_for_attribute
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Attribute: Name
      Value: Some_Name


### <a id="visible_for"></a>visible_for

    - Type: visible_for
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Time: 10

### <a id="visible_for_not_raise"></a>visible_for_not_raise

Like `visible_for`, but never fails the step: it returns once the element is no longer visible, or after `Time` seconds (default: the config `Timeout`). It is mainly used by the `visible_for` [Condition](#condition).

    - Type: visible_for_not_raise
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Time: 10

### <a id="wait_for_page_to_load"></a>wait_for_page_to_load

    - Type: wait_for_page_to_load
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Time: 10

### <a id="collection_visible_for"></a>collection_visible_for

    - Type: collection_visible_for
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Elements:
        - Strategy: id/css/xpath/uiautomator/class_chain/predicate
          Id: //div[contains(text(), "http")]
          Time: 10
        - Strategy: id/css/xpath/uiautomator/class_chain/predicate
          Id: //div[contains(text(), "http")]
          Time: 10

### <a id="wait_not_visible"></a>wait_not_visible

Waits until the element specified is not visible.

    - Type: wait_not_visible
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Time: 10

### <a id="execute_script"></a>execute_script

Executes a specific script. For Selenium, the script value can be raw JavaScript, while for Appium, this can be the name of a defined driver script. Parameters can also be provided as an optional value.

Example for Selenium (set a console property):

    - Type: execute_script
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: window.localStorage.logLevel = '0'

Example for Appium (launch Chrome on Android)

    - Type: execute_script
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: "mobile: launchApp"
      Params: { appId: com.android.chrome }

### <a id="visible"></a>visible

Waits up to `Time` seconds (default 0.2) for the element to be present with `Value: true`, or absent otherwise (also when `Value` is left out). It never fails the step; it is mainly used by the `visible` [Condition](#condition). Use `wait_for` or `wait_not_visible` to fail the step.

    - Type: visible
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Time: 5
      Value: true

### <a id="reload_driver"></a>reload_driver

Quits the role's driver and starts a new session with the same capabilities.

    - Type: reload_driver
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="driver_method"></a>driver_method

Placeholder: it currently does nothing except log `TODO`.

## Only Browser

### <a id="clear_field"></a>clear_field

    - Type: clear_field
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="set_attribute"></a>set_attribute

    - Type: set_attribute
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/... 
      Id: //some/path 
      Attribute: value
      Value: something
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="remove_attribute"></a>remove_attribute

    - Type: remove_attribute
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/... 
      Id: //some/path 
      Attribute: value
      Value: something
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="switch_window"></a>switch_window

Switches to the provided window index.

    - Type: switch_window
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: 2 # (It is a number, and it will check if that window number exists)
      CheckTime: 10 # (For how long it will check that the windows exist)

### <a id="switch_frame"></a>switch_frame

    - Type: switch_frame
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: css (Only if Value isn't declared)
      Id: "[name='iFrameName']" # Only if Value isn't declared
      Value: Iframe_ID (Only if Strategy and Id aren't declared)

### <a id="maximize"></a>maximize

Maximizes the current window.

    - Type: maximize
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Width: 1000 (Optional)
      Height: 1000 (Optional)

### <a id="minimize"></a>minimize

Minimizes the current window.

    - Type: minimize
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="submit"></a>submit

It only works with forms on web pages, so make sure to point to the form element

    - Type: submit
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      Condition:
        - Value: 5 # Time in seconds
          Operation: visible
          Result: true
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="click_js"></a>click_js
It is a different way to click on an element, but it uses Javascript interface.

    - Type: click_js
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      Condition:
        - Value: 5 # Time in seconds
          Operation: visible
          Result: true
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="add_cookie"></a>add_cookie

It adds a cookie to the current browser.

    - Type: add_cookie
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Name: cookie_name
      Value: Value

## Only Mobile

### <a id="set_orientation"></a>set_orientation (Mobile)

    - Type: set_orientation
      Role: role1
      Value: landscape/portrait

### <a id="close_app"></a>close_app (Mobile)

Closes the app and leaves it running in the background.

    - Type: close_app
      Role: role1

### <a id="launch_app"></a>launch_app (Mobile)

    - Type: launch_app
      Role: role1
      Value: com.android.vending (Android app package / iOS bundle ID)

### <a id="terminate_app"></a>terminate_app

    - Type: terminate_app
      Role: role1
      Value: com.apple.Preferences (Android app package / iOS bundle ID)

### <a id="start_record/end_record"></a>start_record/end_record (Mobile)

    - Type: start_record
      Bitrate: 3000000 (Recording Bitrate - optional - Android)
      Resolution: 1200x900 (Optional - Android)
      FPS: 30 (Optional - iOS)
      Video_Type: h264 (Optional - iOS)
      Video_Quality: medium (Optional - iOS)
      Role: role1
      Time: "180" # Timeout - optional

You must use `end_record` after this previous method.

    - Type: end_record
      Value: video.mp4
      Height: $AND_CLI_SCREEN_HEIGHT$ (Optional - crops the height to the specified value)
      Width: $AND_CLI_SCREEN_WIDTH$ (Optional - crops the width to the specified value)
      Role: role1

### <a id="tap_by_coord"></a>tap_by_coord

Taps the element's top-left corner (its location), not its center. It takes `Strategy`, `Id`, `Condition` and `NoRaise` like `click`; click offsets are not supported.

    - Type: tap_by_coord
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="press"></a>press (Works similar to click)

It works similar to click, but it will use Appium Actions of the element internally. The labels and options that you can use are exactly the same. Refer to `click` for more information.

### <a id="click_and_hold"></a>click_and_hold

It works similar to click, but it holds the pressing. The labels and options that you can use are exactly the same. Refer to `click` for more information.

### <a id="swipe_up/swipe_down"></a>swipe_up/swipe_down

    - Type: swipe_up/swipe_down
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/... (Element from where to start the swipe)
      Id: //some/path (Element from where to start the swipe)
      NoRaise: false/true (Default - false -> will raise error on fail)

### <a id="scroll_until_element_visible"></a>scroll_until_element_visible

Scroll vertically (up or down) until the specified element is visible on the screen. This function accepts many optional parameters, but the simplest form is as follows:

    - Type: scroll_until_element_visible
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path

Set a specific background element to scroll on (the scroll target). If not specified, the scroll target is set to the entire visible window.

    - Type: scroll_until_element_visible
      Role: role1
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      ScrollTarget:
        Strategy: id/css/xpath/uiautomator/class_chain/...
        Id: //some/path
        RecheckAfterScrolls: 2 (Sometimes the scroll target dimensions may change, e.g. in mobile browsers, the URL bar may auto-hide. Setting this value recalculates the scroll target dimensions after the specified number of swipes)

Customize the swipe action:
- Adjust the position of the swipe action. By default, the action swipes downwards on the scroll target, at its width * 0.5, from its height * 0.7, to its height * 0.3 (meaning, the swipe distance is the scroll target height * 0.4). This can be changed using offsets relative to the scroll target midpoint (in fractions of its width/height). See the [click](#click) action description for the values that these offsets can take.
- Change the swipe speed by passing a value which will be multiplied by the default speed value
- Change the pause duration (time in seconds to wait after every swipe). Default 0.2s for iOS, otherwise 0.1s

Example of changing all 5 parameters:

    - Type: scroll_until_element_visible
      Role: role1
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      SwipeAction:
        OffsetFractionX: 0.3 (Translates to 0.5 + 0.3 = 0.8 * width)
        OffsetStartFractionY: -0.3 (Translates to 0.5 - 0.3 = 0.2 * height)
        OffsetEndFractionY: 0.3 (Translates to 0.5 + 0.3 = 0.8 * height)
        SwipeSpeedMultiplier: 1.2
        SwipePauseDuration: 0.5

Set the scrolling timeout:

    - Type: scroll_until_element_visible
      Role: role1
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      ScrollTimeout: 90 (In seconds - default is the global timeout)

Instruct the target element to be scrolled into full view. This means that once the element is visible, one additional swipe will be executed from the element location, to either the top or the bottom of the scroll target (depending on the scroll direction configured in the swipe action).

    - Type: scroll_until_element_visible
      Role: role1
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      FullView: true/false (Default false)
      FullViewOffsetY: 150 (Optional - offset in pixels added to either the top or bottom of the scroll target, only when executing the full view swipe action. This can be used to ensure that the element is not scrolled outside the scroll target dimensions. If this is set, FullView is assumed to be true and can be omitted)

### <a id="swipe_elements"></a>swipe_elements

    - Type: swipe_elements
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Element1: # From element
        Strategy: id/css/xpath/uiautomator/class_chain/... (Element from where to start the swipe)
        Id: //some/path (Element from where to start the swipe)
      Element2: # To element
        Strategy: id/css/xpath/uiautomator/class_chain/... (Element where the swipe ends)
        Id: //some/path (Element where the swipe ends)

### <a id="swipe_on_element"></a>swipe_on_element

Swipe in an arbitrary direction over a single element. By default, the swipe start and endpoints are at the element midpoint (width * 0.5, height * 0.5), which can be changed using offsets. These can be either absolute (in pixels) or relative (in fractions of the element width/height). See the [click](#click) action description for the values that these offsets can take. The swipe duration can also be configured (default is 1 second).

    - Type: swipe_on_element
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      OffsetStartX: 50 (Translates to (0.5 * width) + 50)
      OffsetStartY: -25 (Translates to (0.5 * height) - 25)
      OffsetEndX: -150
      OffsetEndY: -50
      SwipeTime: 5 (In seconds - default is 1)
      NoRaise: false/true (Default - false -> will raise error on fail)

    - Type: swipe_on_element
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/css/xpath/uiautomator/class_chain/...
      Id: //some/path
      OffsetStartFractionX: 0.4 (Translates to 0.5 + 0.4 = 0.9 * width)
      OffsetStartFractionY: -0.2 (Translates to 0.5 - 0.2 = 0.3 * height)
      OffsetEndFractionX: -0.4
      OffsetEndFractionY: -0.3
      NoRaise: false/true (Default - false -> will raise error on fail)

If only 1-3 offsets need to be changed, the other offsets can be omitted. Additionally, mixing absolute and relative offsets within the same action is allowed, but if both offset types are provided for the same element and axis, the absolute offset takes precedence.

### <a id="swipe_coord"></a>swipe_coord

    - Type: swipe_coord
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      StartX: 100
      StartY: 200
      EndX: 300
      EndY: 400
      Duration: 0.5 (Optional. if not specified will use 0.2 by default)

### <a id="click_coord"></a>click_coord

    - Type: click_coord
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      X: 100
      Y: 200

if `X` and `Y` are not provided then middle of the screen is clicked.

### <a id="clipboard"></a>clipboard

Gets the clipboard value from the device and assigns it to some Var using Greps.

    - Type: clipboard
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Greps:
        - var: SOME_VAR
          condition: nempty (Optional)
          remove: google.com/ (Optional)
          match: "google.com(.*)"

### <a id="handle_ios_alert"></a>handle_ios_alert

iOS only. Checks for the presence of a native iOS alert. Does nothing if an alert is not found, otherwise clicks the alert button specified by Strategy/Id.

Please note that [XCUITest Driver >=6.0.0 requires changing the active application in order to see such alerts in the app hierarchy](https://appium.github.io/appium-xcuitest-driver/latest/guides/troubleshooting/#interact-with-dialogs-managed-by-comapplespringboard). The `handle_ios_alert` function already does this implicitly.

    - Type: handle_ios_alert
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Strategy: id/xpath/class_chain/...
      Id: //path/to/button/in/alert
      AlertTime: 5 (Optional. How long to search for the alert itself - default is 1 second)

### <a id="notifications"></a>notifications

Opens the notifications bar (Only Android)

    - Type: notifications
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="back"></a>back

Works as pressing the button `back` on the phone to go to the previous screen.

    - Type: back
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

### <a id="update_settings"></a>update_settings

Updates Appium driver settings. The value must be provided as a JSON object. JSON keys can be optionally placed in quotes.

    - Type: update_settings
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: { waitForIdleTimeout: 10, 'allowInvisibleElements': true, "elementResponseAttributes": "name" }

### <a id="home_button"></a>home_button

Android only. Presses the home button on the role's device (through adb).

    - Type: home_button
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)

## Only Windows

### <a id="reload_driver_with_new_window_handle"></a>reload_driver_with_new_window_handle

Restarts the role's driver attached to another window (e.g. a window the app opened). The window is searched with PowerShell on the machine running TestRay, by `WindowTitle` (a PowerShell `-like` pattern, so `*` wildcards work) or by `Application` (process name). On other platforms it only logs a warning.

    - Type: reload_driver_with_new_window_handle
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      WindowTitle: "*Settings*" # or Application: notepad
      WindowNumber: -1 # Optional. Which of the matching windows, default -1 (the last one)
      Time: 30 # Optional. Seconds to search for the window, default 30

## API

### <a id="get_call"></a>get_call

    - Type: get_call
      Role: role1
      Url: http://url.com
      Greps:
        - match: access_token
          var: TOKEN
      Asserts: # Optional
        - Type: code
          Value: 200

Without `File_Response`, the response must be JSON. Each grep `match` is a top-level key of the response, and `var` gets its value (non-string values as JSON text).

### <a id="post_call"></a>post_call

    - Type: post_call
      Role: role1
      Url: http://url.com
      Body: { "data": "data" }
      Greps:
        - match: access_token
          var: TOKEN
      Asserts: # Optional
        - Type: code
          Value: 200

Here a grep `match` is looked up as plain text in the response body, and `var` gets that text when found.

You can also get files with post_call:

    - Type: post_call
      Role: role1
      Url: http://url.com
      Body: { "file": "./file.wav" }
      File_Response: $AND_CLI_folderPath$/file.wav

You can also send files. A list `Body` sends one request per item:

    - Type: post_call
      Role: command1
      Url: http://url.com
      Body:
        - Multipart: true
          File: $AND_CLI_folderPath$/$AND_CLI_FILE_NAME$
        - Multipart: true
          File: $AND_CLI_folderPath$/file2.txt

<a id="headers_cookies"></a>Both calls accept `Headers` and `Cookies` maps. TestRay sends `User-Agent: PA-API-Automation` unless you set one. Vars are expanded in `post_call` header values only; `get_call` headers and all cookies are sent as written.

## Not Selenium/Appium

### <a id="command"></a>command

    - Type: command
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: echo Hello
      Raise: true/false (Raises an error if the command fails - Default false)
      Detach: true/false (Detaches the command line from main thread. Can't be used with Raise. Default false)

You can use Greps using regex to get specific values from the input command or output:

    - Type: command
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: echo Hello
      Greps:
        - var: SOME_VAR
          condition: nempty (Optional)
          remove: google.com/ (Optional)
          match: "google.com(.*)"

You can access any var throughout the code by using the wrapper `$AND_CLI_*$`, in this case -> `$AND_CLI_SOME_VAR$`


### <a id="write_file"></a>write_file

This type is meant for writing files:

    - Type: write_file
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: Specific Value Text
      Name: name_of_the_file.txt # default is name.txt
      Folder: /Path/To/Folder # created, but currently not used: the file is written to Name, relative to the working directory


### <a id="get_timestamp"></a>get_timestamp

This type retrieves the UTC timestamp when it is executed, and you can write it in a specific file or to specific variable:

    - Type: get_timestamp
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Format: Date_Format -> DDMMYY -> check https://www.ibm.com/docs/en/zos/2.4.0?topic=functions-strftime-convert-formatted-time
      LocalTime: false/true (Default - false; if true, it will retrieve local time instead of UTC)
      File: name_of_the_file.txt # relative or full path to the file to write the date (Use when Var is not used)
      Var: Variable_Name -> Variable to set with the current timestamp (Use when File is not used)

### <a id="set_env_var"></a>set_env_var

This type sets a Variable to a specific value.

    - Type: set_env_var
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Value: Value
      Var: Variable_Name

### <a id="sleep"></a>sleep

This type stops the execution for the amount of time specified for the role that is written.

    - Type: sleep
      Role: role1 (Optional. if not specified will use the first one defined in the case Roles)
      Time: 10

### <a id="assert"></a>assert

There are different types of asserts that you can perform with testray and the variables.

    - Type: assert
      Role: command1
      Asserts:
        - Type: contain/n_contain/eq/ne/lt/le/gt/ge
          Var: TEST_VAR_NUMBERS
          Value: 8  

<pre>
contain: "Var" value contains the value within "Value"
n_contain: "Var" value does NOT contain the value within "Value"
eq: "Var" value is equal to the value within "Value"
ne: "Var" value is NOT equal to the value within "Value"
lt: "Var" value is lower than the value within "Value"
le: "Var" value is lower or equal to the value within "Value"
gt: "Var" value is greater than the value within "Value"
ge: "Var" value is greater or equal to the value within "Value"
</pre>

### <a id="operation"></a>operation

There are a lot of operations, look at https://github.com/project-eutopia/keisan

    - Type: operation
      Operation: 3+5*3+(3+5)**2+4/2
      ExpectedResult: 84 # (Optional)
      ResultVar: Result # (Optional) You can later use the var like $AND_CLI_Result$ since Result becomes an Environment Variable

Operation examples:

      Operation: "'textlength'.size"
      Operation: "[1,3,5].max"
      Operation: "[1,3,5].min"
      Operation: "1 > 0"
      Operation: "1 < 0"
      Operation: "'Concatenate' + ' text'"

### <a id="condition"></a>Conditions

    - Type: wait_for/click/send_keys/press/... Anything that calls an element by `Strategy:Id` labels
      Strategy: id/css/xpath/uiautomator/class_chain/predicate
      Id: //div[contains(text(), "http")]
      Condition:
        - Value: 5 # Time in seconds for the condition to fulfil (or not)
          Result: true/false # If you expect the condition to be true or false
          Operation: visible/visible_for/eq/ne/att/natt
          Raise: true/false # If you want the condition to raise an error

<pre>
visible: the element is (Result: true) or is not (Result: false) visible within "Value" seconds
visible_for: the element stays visible (Result: true) or not (Result: false) for "Value" seconds
eq: "Value" is equal to "Result" (both can use vars)
ne: "Value" is NOT equal to "Result"
att: the element attribute named in "Value" is equal to "Result"
natt: the element attribute named in "Value" is NOT equal to "Result"
</pre>

## Control Flow

### <a id="case"></a>case

Runs another case (by case name or `Step` name). `Role` sets the main role of the called case, and `Vars` override its own `Vars`.

    - Type: case
      Value: CaseName
      Role: role1 # Optional
      Vars: # Optional
        SOME_VAR: value

### <a id="if"></a>if

Runs each `If_Case` in order until one passes, then runs its `Do_Case` (if given) and stops. A failing `If_Case` doesn't fail the step, but a failing `Do_Case` does. If no `If_Case` passes, `Else_Case` runs (if given). `Role` and `Vars` are passed to all of these cases.

    - Type: if
      If_Cases:
        - If_Case: IsLoggedIn
          Do_Case: Logout # Optional
        - If_Case: IsOnLoginPage
      Else_Case: OpenLoginPage # Optional

### <a id="loop"></a>loop

Runs a case `Times` times. `Role` and `Vars` are passed to it.

    - Type: loop
      Case: CaseName
      Times: 3

### <a id="sync"></a>sync

Without `Value`, waits for the cases started in the background by `ParallelCases`:

    - Type: sync

With `Value`, it synchronizes parallel steps through a `sync.txt` file in the working directory. Without `Time` it writes `Value` to the file; with `Time` it waits up to `Time` seconds for a line equal to `Value`. A timeout only logs a warning. The file is deleted when the `testray` command that wrote it ends.

    - Type: sync
      Value: user1_ready
      Time: 30 # Leave out to write Value instead of waiting for it

### <a id="timer"></a>timer

Measures the time between two points of a case. Here `Role` is `start` or `end`, not a device role. `end` logs the seconds since `start`, and with `File` also appends them to that file (`Rewrite: true` overwrites it).

    - Type: timer
      Role: end # start or end
      File: timings.txt # Optional

## <a id="sets"></a>Sets

A set runs several cases one after another, with `testray execute_set <set>`. Sets are defined in `sets/set*.yaml` files (subfolders allowed):

<pre>
SmokeSet:
  Cases:
    - Case: LoginTest
      Vars: # Optional, override the case's own Vars
        USER: admin
</pre>

The set and each `Cases` entry can also have `Environment`, `Vars` and `SetupCommands` (shell commands run before the cases). See [examples/tests/sets/set_test.yaml](./examples/tests/sets/set_test.yaml).

`--env` is loaded after the set's own `Environment` and `Vars`. Vars are environment variables, so they stay set for the following cases unless overwritten.

## <a id="reports"></a>Reports and Logs

Everything is written relative to the folder you run `testray` from:

| Path | Content |
|---|---|
| `Reports/logs/<case>_log.txt` | Log of each case (name set with `--log_file` for `execute`). New runs append to an existing log. |
| `Reports/logs/cucumber_<name>.json` | Cucumber JSON report (`--report cucumber`, the default). |
| `Reports/logs/<name>.json` | TestRay JSON report (`--report testray`). |
| `Reports/screenshots/screenshot_<role>.png` | Screenshot taken when an action fails. Saved under the `folderPath` or `LOCAL_PATH` var instead, if set. |
| `Reports/screenshots/` | `screenshot` action output, unless `Folder` is given. |
| `appium_logs/<udid>.log` | Logs of the Appium servers that TestRay starts. |

`<name>` is the case name for `execute`, the set name for `execute_set` and the file name without extension for `execute_file`. Set and file runs also write the report when a case aborts the run.

## <a id="upgrade"></a>Upgrading to TestRay 1.3.0

Apart from what [Before you update](#before_update) lists, existing cases, sets and `config.yaml` files keep working without changes. What can change comes mostly from newer dependency versions.

#### <a id="upgrade_deps"></a>Dependency versions

1.3.0 relaxes the dependency ranges (`selenium-webdriver` was pinned to 4.4.0, `screen-recorder` to 1.4.0). After `bundle update`, Bundler picks the newest versions your Ruby supports:

| Ruby | appium_lib | selenium-webdriver |
|---|---|---|
| 2.7 | 12.2 | 4.9 |
| 3.0 | 15.2 | 4.26 |
| 3.1 | 17 | 4.32 |
| 3.2 | 17 | 4.44 |
| 3.3+ | 17 | 4.55 |

`bundle update testray` also updates TestRay's dependencies to these versions. To update only TestRay, run `bundle update testray --conservative`. To stay on the old versions for good, pin them in your Gemfile:

```ruby
gem "selenium-webdriver", "4.4.0"
gem "screen-recorder", "1.4.0"
```

`base64`, `csv` and `os` are now declared dependencies; nothing to do.

#### <a id="upgrade_changes"></a>What can change after `bundle update`

- **Appium 2+ needed for some actions (Ruby 3.1+).** appium_lib_core 11 and newer sends `clipboard` and `notifications` as `mobile:` commands, which Appium 1 doesn't support. Appium 1 is end-of-life; see [SETUP.md](./SETUP.md) to install Appium and its drivers.
- **Firefox accepts insecure certificates (selenium-webdriver 4.5+).** Selenium sends `acceptInsecureCerts: true` and `moz:debuggerAddress` by default (newer versions also the `remote.active-protocols` pref). TestRay puts `firefoxOptions` inside `moz:firefoxOptions`, so this can't be switched off from YAML. If your tests rely on certificate errors, pin `selenium-webdriver` to 4.4.0.
- **Automatic driver downloads (selenium-webdriver 4.6+; Chrome 115+ drivers from 4.11).** If no chromedriver/geckodriver is on the PATH, Selenium Manager downloads one. This needs network access; behind a proxy or offline, put the driver on the PATH.
- **Appium 4.** Appium 4 replaces the Windows driver with WinCore: run `appium driver install wincore`; TestRay uses it automatically on Appium 4 (if it can't read the server's `/status`, e.g. behind a grid or proxy, set `automationName: Wincore` in the role's `capabilities`). The Windows driver doesn't work on Appium 4, so a role that sets `automationName: Windows` itself must change it to `Wincore` (TestRay never overrides a role's own `automationName`); on Appium 2/3 it keeps working. When upgrading from Appium 3, reinstall the drivers you use (`appium driver uninstall uiautomator2`, then `appium driver install uiautomator2`; same for `xcuitest`), as updating them one by one can fail on their Appium version requirements. See [SETUP.md](./SETUP.md).
- **Browser options** (`args`, `prefs`, `mobileEmulation`, ...) keep working as before: TestRay maps the YAML keys for newer Selenium.

#### <a id="upgrade_fixes"></a>Fixes you may notice

- `execute_file` also finds steps and cases defined in other case files, instead of failing with "Could not find case".
- The local Appium server start fails after 120 s with an error instead of hanging, and the port check no longer mistakes e.g. port 47270 for 4727.
- `execute_set` and `execute_file` write their report even when a case aborts the run.
- Actions repeated by `loop`, retries or several roles get their original YAML values each time (e.g. a `Condition` no longer changes `send_keys` text on the next run).
- `Condition` operations `att`/`natt` work instead of crashing; an unknown operation logs a warning.
- `get_text` without `Greps` passes instead of failing after the timeout.
- `command` no longer hangs on large output.
- `FailCase` also accepts the list form.
- `get_call` greps of numbers or objects store JSON text instead of crashing. Var values in REST bodies are never run as Ruby code.
- `loop` `Times`, `switch_window` `Value`/`CheckTime` and the `reload_driver_with_new_window_handle` `Time` accept `$AND_CLI_*$` vars; a non-numeric value fails with a clear error.
- YAML anchors and aliases in case and config files load on Ruby 3.1+.
- `testray android latest/install/reinstall` no longer fail when the apkpure version has no spaces.
- Mac roles work on Appium 2+ with the `mac2` driver. Appium 1, and roles that set their own `automationName`, keep the old capabilities.
- An Android role whose `systemPort` is busy (e.g. held by an iOS simulator's WebDriverAgent from an earlier run) uses the next free port instead of failing.

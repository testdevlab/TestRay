require "json"
require "net/http"
require "open3"

# Class describing Appium driver initialisation-related methods,
# including capability assembly and driver creation.
class AppiumDriver
  def initialize(device, driver_port, udid, app_details, url)
    @device_name = device
    @driver_port = driver_port
    @udid = udid
    @app_details = app_details
    @app = app_details["Application"]
    @url = url
  end

  # assemble basic capabilities for Android
  def build_android_caps
    caps = ({
      "platformName" => "Android",
      "automationName" => "UiAutomator2",
      "deviceName" => @device_name,
      "udid" => @udid,
      "systemPort" => @driver_port,
      "adbExecTimeout" => 120000,
      "noReset" => true,
      "newCommandTimeout" => 2000 * 60,
    })
    if @app.downcase == "browser"
      caps.merge!({ "browserName" => "chrome" })
    elsif @app_details.key?("Package")
      caps.merge!({
        "appActivity" => @app_details["Activity"],
        "appPackage" => @app_details["Package"]
      })
    end
    return caps
  end

    # assemble basic capabilities for iOS
  def build_ios_caps
    caps = {
      "platformName" => "iOS",
      "automationName" => "XCUITest",
      "deviceName" => @device_name,
      "udid" => @udid,
      "wdaLocalPort" => @driver_port,
      "noReset" => true,
      "newCommandTimeout" => 2000 * 60,
    }
    if @app.downcase == "browser"
      caps.merge!({ "browserName" => "Safari" })
    elsif @app_details.key?("iOSBundle")
      caps.merge!({ "bundleId" => @app_details["iOSBundle"] })
    end
    return caps
  end

    # assemble basic capabilities for Mac
  def build_mac_caps(user_caps = {})
    app = @app_details.key?("MacAppName") ? @app_details["MacAppName"] : @app
    user_cap = ->(name) { user_caps[name] || user_caps["appium:#{name}"] }
    # a role that picks its own driver keeps the old capabilities
    if user_cap.("automationName").to_s.empty? && appium_major_version.to_i >= 2
      caps = { "platformName" => "Mac", "automationName" => "Mac2" }
      caps["bundleId"] = mac_bundle_id(app) unless user_cap.("bundleId") || user_cap.("appPath")
      return caps
    end
    return {
      "platformName" => "Mac",
      "app" => app,
      "forceMjsonwp" => true,
    }
  end

  # The mac2 driver needs a bundle ID; MacAppName can also be an app path or name.
  # A value the lookup can't resolve is used as the bundle ID
  def mac_bundle_id(app)
    if @url.include?("localhost") && OS.mac?
      command = if File.directory?(app)
        ["plutil", "-extract", "CFBundleIdentifier", "raw", File.join(app, "Contents", "Info.plist")]
      else
        ["osascript", "-e", "id of app \"#{app.gsub('"', '\\"')}\""]
      end
      out, status = Open3.capture2e(*command)
      return out.strip if status.success? && !out.strip.empty?
    end
    log_warn("Using MacAppName '#{app}' as the bundle ID") unless app.match?(/\A[\w-]+(\.[\w-]+)+\z/)
    app
  end

  # Major version of the Appium server, or nil if its /status can't be read
  def appium_major_version
    uri = URI("#{@url.chomp("/")}/status")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                               open_timeout: 5, read_timeout: 10) { |http| http.get(uri.request_uri) }
    version = JSON.parse(response.body).dig("value", "build", "version")
    version && version.split(".").first.to_i
  rescue StandardError
    nil
  end

  # assemble basic capabilities for Windows
  def build_windows_caps
    caps = {
      "platformName" => "Windows",
      # Appium 4 replaced the windows driver with wincore
      "automationName" => appium_major_version.to_i >= 4 ? "Wincore" : "Windows",
      "newCommandTimeout" => 2000 * 60,
    }
    if @app_details.key?("WinPath")
      caps.merge!({ "app" => @app_details["WinPath"] })
      return caps # No matter if localhost or remote, because Appium will determine window handle automatically
    end

    unless @url.include? "localhost"
      # Either remote or no need to check for windows handle (127.0.0.1)
      return caps
    end

    # Running on "localhost" with automatic path to app detection in home directory
    if !OS.windows?
      log_abort("Cannot run a local windows role on a non-windows operating system!")
    end
    process_check = execute_powershell("Get-Process \"#{@app}\"")
    if process_check.include? "Exception"
      if @app_details.key?("UWPAppName") # launch UWP app
        spawn("start shell:AppsFolder\\#{@app_details["UWPAppName"]}")
      else # launch Win32 app
        app_path = execute_powershell("where.exe /r $HOME \"#{@app}.exe\"").strip
        log_debug("Found app path: #{app_path}")
        # Array syntax allows to handle any spaces in the filepath.
        pid = spawn([app_path, app_path])
        Process.detach(pid)
      end
      sleep(5)
    end
    
    # Note: Capabilities app and appTopLevelWindow cannot work together)
    processWindowHandles = execute_powershell("(Get-Process \"#{@app}\").MainWindowHandle").split("\n")
    appMainWindowHandleList = (processWindowHandles.select { |wh| wh.to_i != 0 })
    hexMainWindowHandle = appMainWindowHandleList[-1].to_i.to_s(16)
    caps.merge!({ "appTopLevelWindow" => "#{hexMainWindowHandle}" })

    return caps
  end

  # merge basic capabilities with those given in case and/or config
  def merge_full_caps(base_caps, config_caps, case_caps)
    full_caps = Marshal.load(Marshal.dump(base_caps))
    full_caps = full_caps.merge(config_caps) unless config_caps.nil?
    full_caps = full_caps.merge(case_caps) unless case_caps.nil?
    log_info("Appium capabilities: #{full_caps.to_json}")
    return full_caps
  end

  # build the Appium driver, given a set of capabilities
  def build_appium_driver(caps, local_url)
    @url = local_url if @url.nil?
    log_debug("Appium Server URL: #{@url}")
    return Appium::Driver.new(
      {
        caps: caps,
        appium_lib: { server_url: @url },
      },
      false
    )
  end
end

# Class describing Selenium driver initialisation-related methods,
# including capability assembly and driver creation.
class SeleniumDriver
  # unlike Appium, Selenium (Chrome) does not require setting any 'default'
  # capabilities, so can directly merge case and config parameters
  def initialize(url)
    @url = url
  end

  # merge case and/or config capabilities/options
  def merge_ops(browser, config_caps, case_caps)
    config_caps = {} unless config_caps
    case_caps = {} unless case_caps
    config_ops = (config_caps[browser] ? config_caps[browser] : {})
    case_ops = (case_caps[browser] ? case_caps[browser] : {})
    if case_ops.empty?
      log_info("#{browser}: #{config_ops}")
      return config_ops 
    end
    config_args, case_args = config_ops["args"], case_ops["args"]
    config_prefs, case_prefs = config_ops["prefs"], case_ops["prefs"]
  
    # start with simple merge to handle top-level keys only present in one hash
    final_ops = config_ops.merge(case_ops)
  
    # check args
    if config_args && case_args
      config_args.each do |config_arg|
        next if case_args.include?(config_arg)
        found_arg = false
        if config_arg.include? "="
          root_arg = config_arg.split("=")[0]
          case_args.each do |case_arg|
            if (case_arg.include? "=") && (case_arg.split("=")[0] == root_arg)
              found_arg = true
              break
            end
          end
        end
        case_args.append(config_arg) unless found_arg
      end
      final_ops["args"] = case_args
    end
  
    # check prefs
    if config_prefs && case_prefs
      final_ops["prefs"] = config_prefs.merge(case_prefs)
    end
  
    log_info("#{browser}: #{final_ops}")
    return final_ops
  end

  # merge case and/or config capabilities/options for Chrome
  def merge_chrome_ops(config_caps, case_caps)
    return merge_ops("chromeOptions", config_caps, case_caps)
  end

  # build the Chrome driver, given a set of options
  def build_chrome_driver(chrome_ops)
    # local selenium instance
    ops = build_options(Selenium::WebDriver::Chrome::Options, chrome_ops)
    if @url.nil?
      driver = Selenium::WebDriver.for(
        :chrome, options: ops
      )
    else
      driver = build_remote_driver(ops)
    end
    return driver
  end

  # merge case and/or config capabilities/options for Firefox
  def merge_firefox_ops(config_caps, case_caps)
    return merge_ops("firefoxOptions", config_caps, case_caps)
  end

  # build the Firefox driver, given a set of options
  def build_firefox_driver(firefox_ops)
    firefoxOptions = build_options(Selenium::WebDriver::Firefox::Options, firefox_ops)
    if @url.nil?
      driver = Selenium::WebDriver.for(
        :firefox, options: firefoxOptions
      )
    else
      driver = build_remote_driver(firefoxOptions)
    end
    return driver
  end

  def merge_safari_ops(config_caps, case_caps)
    return merge_ops("safariOptions", config_caps, case_caps)
  end

  def build_safari_driver(safari_ops)
    # TODO: Check how to add safari options, this code does not work
    # But it does not break the creation of safari webdriver
    safariOptions = build_options(Selenium::WebDriver::Safari::Options, safari_ops)
    if @url.nil?
      driver = Selenium::WebDriver.for(
        :safari, options: safariOptions
      )
    else
      driver = build_remote_driver(safariOptions)
    end
    return driver
  end

  def merge_ie_ops(config_caps, case_caps)
    return merge_ops("ieOptions", config_caps, case_caps)
  end

  def build_ie_driver(ie_ops)
    iEOptions = build_options(Selenium::WebDriver::IE::Options, ie_ops)
    if @url.nil?
      driver = Selenium::WebDriver.for(
        :ie, options: iEOptions
      )
    else
      driver = build_remote_driver(iEOptions)
    end
    return driver
  end
  
  def merge_edge_ops(config_caps, case_caps)
    return merge_ops("edgeOptions", config_caps, case_caps)
  end

  def build_edge_driver(edge_ops)
    edgeOptions = build_options(Selenium::WebDriver::Edge::Options, edge_ops)
    if @url.nil?
      driver = Selenium::WebDriver.for(
        :edge, options: edgeOptions
      )
    else
      driver = build_remote_driver(edgeOptions)
    end
    return driver
  end

  # Option names that Selenium 4.4 put into the browser's own section
  # (e.g. goog:chromeOptions) but Selenium >= 4.11 rejects as unknown.
  module ExtraBrowserOptions
    attr_accessor :extra_browser_options

    private

    def process_browser_options(browser_options)
      section = defined?(self.class::KEY) ? browser_options[self.class::KEY] : browser_options
      section.merge!(extra_browser_options)
      super
    end
  end

  # Maps YAML option names ("args", "mobileEmulation") to Selenium's symbols,
  # so the browser gets the same capabilities on every Selenium 4 version
  def build_options(options_class, yaml_ops)
    known, extra = {}, {}
    Marshal.load(Marshal.dump(yaml_ops)).each do |key, value|
      name = selenium_option_name(options_class, key, value)
      if name
        known[name] = value
      elsif key.is_a?(String) && !key.include?(":")
        extra[key] = value
      else
        known[key] = value
      end
    end
    options = options_class.new(**known)
    unless extra.empty?
      options.singleton_class.prepend(ExtraBrowserOptions)
      options.extra_browser_options = extra
    end
    return options
  end

  # nil values keep their key: Selenium drops a nil symbol option, while 4.4 sent the string key
  def selenium_option_name(options_class, key, value)
    return nil unless key.is_a?(String) && !value.nil?
    # base64 strings, which is what the "extensions" key always carried
    if key == "extensions" && value.is_a?(Array) && options_class.method_defined?(:add_encoded_extension)
      return :encoded_extensions
    end
    return options_class::CAPABILITIES.key(key)
  end

  def build_remote_driver(options)
    # remote selenium grid
    log_debug("Selenium Server URL: #{@url}")
    return Selenium::WebDriver.for(
      :remote, url: @url, options: options,
    )
  end
end
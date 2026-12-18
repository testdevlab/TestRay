require "spec_helper"

RSpec.describe SeleniumDriver do
  let(:driver) { described_class.new(nil) }

  it "sends YAML Chrome options in goog:chromeOptions" do
    yaml_ops = {
      "args" => ["no-sandbox"],
      "prefs" => {"download.default_directory" => "/tmp"},
      "mobileEmulation" => {"deviceName" => "Pixel 7"},
      "goog:loggingPrefs" => {"browser" => "ALL"},
    }
    json = driver.build_options(Selenium::WebDriver::Chrome::Options, yaml_ops).as_json

    expect(json["goog:chromeOptions"]).to include(
      "args" => ["no-sandbox"],
      "prefs" => {"download.default_directory" => "/tmp"},
      "mobileEmulation" => {"deviceName" => "Pixel 7"},
    )
    expect(json["goog:loggingPrefs"]).to eq("browser" => "ALL")
  end

  it "keeps option names Selenium does not know in the browser section" do
    json = driver.build_options(Selenium::WebDriver::Firefox::Options, {"acceptInsecureCerts" => true}).as_json

    expect(json["moz:firefoxOptions"]).to include("acceptInsecureCerts" => true)
  end

  it "does not modify the given options" do
    yaml_ops = {"prefs" => {"a" => 1}}
    driver.build_options(Selenium::WebDriver::Firefox::Options, yaml_ops).as_json

    expect(yaml_ops).to eq("prefs" => {"a" => 1})
  end
end

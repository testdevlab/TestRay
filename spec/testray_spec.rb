require "spec_helper"

RSpec.describe TestRay do
  it "has a version number" do
    expect(TestRay::VERSION).to match(/\A\d+\.\d+\.\d+/)
  end
end

RSpec.describe "convert_value" do
  around do |example|
    ENV["TESTRAY_SPEC_VAR"] = "abc"
    example.run
  ensure
    ENV.delete("TESTRAY_SPEC_VAR")
  end

  it "returns an empty string for nil" do
    expect(convert_value(nil)).to eq("")
  end

  it "expands $AND_CLI_ vars from the environment" do
    expect(convert_value("x-$AND_CLI_TESTRAY_SPEC_VAR$-$AND_CLI_TESTRAY_SPEC_VAR$")).to eq("x-abc-abc")
  end

  it "expands an unset $AND_CLI_ var to an empty string" do
    expect(convert_value("x-$AND_CLI_TESTRAY_SPEC_UNSET$")).to eq("x-")
  end

  it "expands $AND_CMD_ vars to the command output" do
    expect(convert_value("v=$AND_CMD_echo hi$")).to eq("v=hi")
  end
end

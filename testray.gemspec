lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require "version"

Gem::Specification.new do |spec|
  spec.name          = "testray"
  spec.version       = TestRay::VERSION
  spec.authors       = ["Alvaro Laserna","Arnis Gustins"]
  spec.email         = ["alvaro.lasernalopez@testdevlab.com","arnis.gustins@testdevlab.com"]

  spec.summary       = "Ruby CLI gem containing appium/selenium scripts."
  spec.homepage      = "https://github.com/testdevlab/TestRay"
  spec.license       = "Apache-2.0"
  spec.required_ruby_version = ">= 2.7"

  spec.metadata["allowed_push_host"] = "http://dont-push-this-gem-anywhere.com"

  spec.files         = Dir['lib/**/*.rb'] + ['LICENSE']
  spec.bindir        = "bin"
  spec.executables   = ["testray"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "bundler", ">= 2.0"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"

  spec.add_runtime_dependency "thor", ">= 1.0", "< 2"
  spec.add_runtime_dependency "nokogiri", ">= 1.10", "< 2"
  spec.add_runtime_dependency "appium_lib", ">= 12.0", "< 18"
  spec.add_runtime_dependency "httparty", ">= 0.18", "< 1"
  spec.add_runtime_dependency "json", ">= 2.3"
  spec.add_runtime_dependency "rest-client", "~> 2.1"
  spec.add_runtime_dependency "selenium-webdriver", ">= 4.4", "< 5"
  spec.add_runtime_dependency "screen-recorder", ">= 1.4", "< 2"
  spec.add_runtime_dependency "colorize", ">= 0.8", "< 2"
  spec.add_runtime_dependency "keisan", ">= 0.8", "< 1"
  spec.add_runtime_dependency "os", "~> 1.0"
  # no longer default gems since Ruby 3.4
  spec.add_runtime_dependency "base64"
  spec.add_runtime_dependency "csv"
end

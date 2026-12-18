require "fileutils"
require "os"
require "socket"

# Class describing handling of the Appium server for a given device and port.
class AppiumServer
  START_TIMEOUT = 120
  STOP_TIMEOUT = 30

  def initialize(role, udid, port)
    @role = role
    @udid = udid
    @port = port
  end

  # start the Appium server
  def start
    folder = File.join(Dir.pwd, "appium_logs")
    FileUtils.mkdir_p(folder) unless Dir.exist? folder
    while self.class.port_listening?(@port)
      log_warn("Role '#{@role}': Port #{@port} is busy! Trying port #{@port+2}\n", no_date=false, _print=true)
      @port = @port + 2
    end
    log_debug("Executing: appium --base-path=/wd/hub -p #{@port} >> \"#{folder}/#{@udid}.log\" 2>&1")

    spawn("appium --base-path=/wd/hub -p #{@port} >> \"#{folder}/#{@udid}.log\" 2>&1")

    log_info("Role '#{@role}': Starting Appium server on port #{@port} ", no_date=false, _print=true)
    start_time = Time.now
    until self.class.port_listening?(@port)
      if Time.now - start_time > START_TIMEOUT
        stop
        raise "Role '#{@role}': Appium server did not start on port #{@port} within " +
              "#{START_TIMEOUT} seconds! Check #{folder}/#{@udid}.log"
      end
      print "." if  ["INFO","DEBUG"].include? ENV["LOG_LEVEL"].upcase
      sleep(0.1)
    end
    log_info(" Done!\n", no_date=true, _print=true)

    return @port
  end

  # stop the Appium server
  def stop
    log_info("Role '#{@role}': Stopping Appium server on port #{@port}... ", no_date=false, _print=true)
    if OS.windows?
      `for /f "tokens=5" %a in ('netstat -aon ^| find ":#{@port} " ^| find "LISTENING"') do taskkill /f /pid %a`
    else
      deadline = Time.now + STOP_TIMEOUT
      while true
        # "args" shows the command line on Linux too, where "ps -A" shows only program names
        processes = `ps -Ao pid,args | grep "appium --base-path=/wd/hub -p #{@port}"`.scrub.split("\n").select do |process|
          !process.include?("grep") && process.match?(/-p #{@port}(\s|$)/)
        end
        break unless processes.any? { |process| process.include?("node") }
        if Time.now > deadline
          log_warn("Role '#{@role}': Appium server on port #{@port} is still running after #{STOP_TIMEOUT} seconds")
          break
        end
        processes.each do |process|
          `kill #{process.split(" ")[0]}`
        end
        sleep(0.1)
      end
    end
    log_info("Done!\n", no_date=true, _print=true)
  end

  def self.port_listening?(port)
    netstat_listening?(port) || (!OS.windows? && accepts_connections?(port))
  end

  # Exact match on the local address, so port 4727 doesn't match 47270
  private_class_method def self.netstat_listening?(port)
    `netstat -anp tcp`.scrub.each_line.any? do |line|
      line.include?("LISTEN") && line.match?(/[.:]#{port}\s/)
    end
  rescue Errno::ENOENT # no netstat, e.g. in minimal Linux images
    false
  end

  # Fallback for macOS, where netstat lists no sockets when run from some Ruby builds.
  # Skipped on Windows, where a refused local connection takes seconds
  private_class_method def self.accepts_connections?(port)
    TCPSocket.new("localhost", port).close
    true
  rescue SystemCallError, SocketError, IOError
    false
  end
end

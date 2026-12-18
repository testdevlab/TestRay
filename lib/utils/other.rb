require "base64"
require "yaml"

# Utility methods not related to loading or finding data,
# primarily used for data conversion

def convert_yaml(yaml)
  converted_str = convert_value(yaml)
  return YAML.load(converted_str.gsub('=>', ':'))
end

def convert_value(value, cmd_cache = nil)
  return "" if value.nil?
  value_s = expand_testray_vars(value.to_s.dup, cmd_cache)
  while value_s.start_with?(",") ||
        value_s.end_with?(",") ||
        value_s.include?(",,")
    value_s = value_s.gsub(",,", ",").gsub(/^,|,$/, "")
  end
  return value_s
end

# Expands $AND_CLI_*$ and $AND_CMD_*$ without convert_value's comma cleanup.
# cmd_cache reuses command output across the caller's strings (e.g. one request body)
def expand_testray_vars(value_s, cmd_cache = nil)
  if value_s.include?("$AND_CLI_")
    if !value_s.split("$AND_CLI_")[1] ||
       !value_s.split("$AND_CLI_")[1].include?("$")
      raise "Variable: #{value_s} contains a malformed testray variable!"
    end
    cli_var = "$AND_CLI_" + value_s.split("$AND_CLI_")[1].split("$")[0] + "$"
    var_name = value_s.split("$AND_CLI_")[1].split("$")[0]
    # ParallelCases threads use their own case's main role, as they share ENV
    env_value = var_name == "MAINROLE" && Thread.current != Thread.main && Thread.current[:testray_mainrole] || ENV[var_name]
    begin
      value_s.gsub!(cli_var, env_value)
    rescue => e
      value_s.gsub!(cli_var, "")
    end
  elsif value_s.include?("$AND_CMD_")
    command = value_s.split("$AND_CMD_")[1].split("$")[0]
    cli_var = "$AND_CMD_" + command + "$"
    cmd_value = cmd_cache && cmd_cache.key?(command) ? cmd_cache[command] : `#{command}`.gsub!("\n", "")
    cmd_cache[command] = cmd_value if cmd_cache
    begin
      value_s.gsub!(cli_var, cmd_value)
    rescue => e
      value_s.gsub!(cli_var, "")
    end
  end
  if value_s.include?("$AND_CLI_") || value_s.include?("$AND_CMD_")
    value_s = expand_testray_vars(value_s, cmd_cache)
  end
  return value_s
end

# Expands vars in every string of a YAML structure, keeping its shape
def convert_structure(value, cmd_cache = {})
  case value
  when Hash
    value.each_with_object({}) do |(key, val), converted|
      converted[convert_structure(key, cmd_cache)] = convert_structure(val, cmd_cache)
    end
  when Array
    value.map { |val| convert_structure(val, cmd_cache) }
  when String
    decode_string_literal(convert_value(value.inspect, cmd_cache))
  else
    value
  end
end

# Decodes a double-quoted string literal. Unescaped quotes and # are escaped first,
# so var values can't close the literal or run code
def decode_string_literal(literal)
  content = literal[1...-1].gsub(/(?<!\\)((?:\\\\)*)(["#])/) { "#{$1}\\#{$2}" }
  eval("\"#{content}\"")
end

def convert_udid(value, udid)
  return "" if value == nil
  if value.include?("$AND_CLI_UDID$")
    cli_var = "$AND_CLI_UDID$"
    value = value.gsub!(cli_var, udid)
  end
  if value.include?("$AND_CLI_UDID$")
    value = convert_value(value)
  end
  return value
end

def execute_powershell(command)
  cmd = %{#{command}}
  encoded_cmd = Base64.strict_encode64(cmd.encode('utf-16le'))
  return `powershell.exe -encodedCommand #{encoded_cmd}`
end

def execute_setupcommands(structure)
  return unless structure.key?("SetupCommands") && structure["SetupCommands"]
  for command in structure["SetupCommands"] do 
    if ENV["LOG_LEVEL"] == "error"
      system(command, out: File::NULL, err: $stderr)
    else
      system(command, out: $stdout, err: $stderr)
    end
  end
end

def prettyprint_devices(device_list)
  device_list.map { |device| "\n\t#{device[0]} (#{device[1]})" }.join
end

# Parse powershell output and return only positive window handles
def sanitize_powershell_window_handles(powershell_output)
  window_handle_list = powershell_output.split("\n")
  return window_handle_list.select { |wh| wh.to_i.positive? }
end